require "ZBayKnoxWindows"
require "ZBayOrders"
require "ISUI/ISPanel"
require "ISUI/ISButton"

ZBayDiagnostics={}
local R,O,D=ZBayDiagnostics,ZBayOrders,ZBayDelivery
local function tab(t) return type(t)=="table" end
local function integer(n)
    return type(n)=="number" and n-n==0 and n==math.floor(n)
end
local function valid(n) return integer(n) and n>=0 end
local function ledger(a)
    if not tab(a) or not valid(a.balance) or not tab(a.entries) then return false end
    local expected=a.balance
    for _,entry in ipairs(a.entries) do
        if not tab(entry) or not integer(entry.delta) or entry.balance~=expected then return false end
        expected=expected-entry.delta
        if expected<0 then return false end
    end
    -- The oldest retained entry may be newer than the opening deposit.
    return #a.entries>0 or a.balance==0
end

-- Never call account(), book() or getOrCreate() while inspecting a save.
function R.scan(p)
    local data=p:getModData()
    local solo=O.localGame()
    local rows={}
    local function add(code,label,target,action,detail)
        rows[#rows+1]={code=code,label=tostring(label),target=target,
            action=solo and action or nil,detail=detail or ""}
    end
    local book=data.ZBayOrders
    local function address(parent,key,label,saved)
        local a=parent[key]
        local dest=D.destination(a)
        if not dest then
            if tab(a) and a.office then add("Office",label)
            else add("Address",label,a,(saved or key=="address" and parent==book) and "Archive" or nil) end
            return false
        end
        if dest.office and (a.x~=dest.x or a.y~=dest.y or a.z~=dest.z) then
            add("Door",label,a,"Restore",O.location(dest))
            return false
        end
        return true
    end
    if book~=nil then
        if not tab(book) or not tab(book.list) then add("Format","ZBAY")
        else
            if book.address~=nil then address(book,"address","ZBAY") end
            if book.addresses~=nil and not tab(book.addresses) then add("Format","ZBAY")
            else
                for i,_ in ipairs(book.addresses or {}) do address(book.addresses,i,"@"..i,true) end
            end
            local now=getGameTime():getWorldAgeHours()
            for i,o in ipairs(book.list) do
                local label="#"..tostring(tab(o) and o.id or i)
                if not tab(o) or not valid(o.id) or (solo and o.id~=i) then add("Format",label)
                elseif o.received and (D.pending(o) or o.state=="AwaitPickup") then add("Format",label)
                elseif o.state=="Failed" then add("Failed",label)
                elseif D.pending(o) or o.state=="AwaitPickup" then
                    local ok=address(o,"address",label)
                    if solo then
                        local count=0
                        if tab(o.items) then
                            for id,n in pairs(o.items) do
                                if type(id)~="string" or not valid(n) or n<1 or n>999 then ok=false add("Format",label)
                                elseif not getScriptManager():getItem(id) then
                                    ok=false
                                    add("Missing",label.." / "..id)
                                else count=count+n end
                            end
                        end
                        if ok and (count==0 or count~=o.qty or not valid(o.total) or type(o.due)~="number"
                            or o.due<0 or o.due~=o.due or not valid(o.owed or 0) or (o.owed or 0)>0) then
                            ok=false
                            add("Format",label)
                        end
                        if ok and not o.received and not o.lost and D.pending(o) and now>=o.due then
                            local a=o.address
                            local s=getCell():getGridSquare(a.x,a.y,a.z)
                            if not a.office and not s then add("Away",label)
                            elseif not a.office and not D.valid(s) then add("Blocked",label)
                            elseif o.state=="Waiting" or o.state=="Blocked" or now-o.due>=1 then
                                add("Late",label,o,"Retry",O.location(a))
                            end
                        end
                    end
                end
            end
        end
    end
    if solo then
        if data.ZBayBank~=nil and not ledger(data.ZBayBank) then add("Ledger","Knox Bank") end
        local db=ModData.get("ZBayEconomy42")
        if db and db.stock~=nil then
            if not tab(db.stock) or not valid(db.stockRev or 0) then add("Format","ZBAY / Stock")
            else
                for id,row in pairs(db.stock) do
                    if type(id)~="string" or not tab(row) then add("Format",id)
                    elseif not getScriptManager():getItem(id) then add("Missing",id)
                    elseif not integer(row.left) or not integer(row.sold) or not valid(row.period)
                        or (row.cap~=nil and (not valid(row.cap) or row.cap<1)) then add("Format",id)
                    elseif row.left<0 or row.sold<0 or (row.cap and row.left>row.cap) then
                        local left=math.max(0,math.min(row.left,row.cap or row.left))
                        add("Stock",id,row,"Clamp",row.left.." / "..row.sold.."  ->  "..left.." / "..math.max(0,row.sold))
                    end
                end
            end
        end
    end
    return rows
end

-- Revalidate the selected finding, even if the world advanced during confirmation.
function R.apply(p,selected)
    if not O.localGame() or p:isDead() or not selected or not selected.action then return false end
    for _,row in ipairs(R.scan(p)) do
        if row.target==selected.target and row.action==selected.action and row.label==selected.label
            and row.detail==selected.detail and row.code==selected.code then
            local t=row.target
            if row.action=="Retry" then return O.retryDelivery(p,t) end
            if row.action=="Restore" then
                local a=D.destination(t)
                t.x,t.y,t.z=a.x,a.y,a.z
                return true
            end
            if row.action=="Archive" then
                local b=p:getModData().ZBayOrders
                if b.invalidAddresses~=nil and not tab(b.invalidAddresses) then return false end
                local i=nil
                if row.label~="ZBAY" then i=tonumber(string.sub(row.label,2)) end
                if i and b.addresses[i]~=t then return false end
                b.invalidAddresses=b.invalidAddresses or {}
                table.insert(b.invalidAddresses,t)
                if i then table.remove(b.addresses,i) end
                if b.address==t then b.address=nil end
                return true
            end
            if row.action=="Clamp" then
                local db=ModData.get("ZBayEconomy42")
                t.left=math.max(0,math.min(t.left,t.cap or t.left))
                t.sold=math.max(0,t.sold)
                ZBayStock.commit(db,{[row.label]=t})
                return true
            end
        end
    end
    return false
end

local Panel=ISPanel:derive("ZBayDiagnosticsPanel")
local function tr(key) return getText("UI_ZBay_Diag"..key) end

function Panel:close()
    ZBayKnoxWindows.remove(self)
    self.session.settings=nil
    if self.session.window then self.session.window:setVisible(true) end
end

function Panel:select(i)
    self.index=math.max(1,math.min(i,#self.rows))
    self.row=self.rows[self.index]
    self.confirm=false
    self.note=nil
    self.prev:setEnable(self.index>1)
    self.nextBtn:setEnable(self.index<#self.rows)
    self.fix:setTitle(tr("Review"))
    self.fix:setEnable(self.row~=nil and self.row.action~=nil)
end

function Panel:refresh()
    self.rows=R.scan(self.session.player)
    self:select(self.index or 1)
end

function Panel:repair()
    if not self.row or not self.row.action or not self.session.canUse() then return end
    if not self.confirm then
        self.confirm=true
        self.note=tr("Check")
        self.fix:setTitle(tr("Confirm"))
        return
    end
    local ok=R.apply(self.session.player,self.row)
    self:refresh()
    self.note=tr(ok and "Done" or "Changed")
end

local U=ZBayKnoxUI
local C=U.colors
local function desktopText(k) return getText("UI_ZBay_Knox"..k) end
local function prefText(k) return getText("UI_ZBay_Pref"..k) end

function Panel:tab(name)
    self.section=name
    for _,b in ipairs(self.options) do b:setVisible(b.section==name) end
    for id,b in pairs(self.tabs) do b.latched=id==name end
    self:refresh()
end

function Panel:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.options,self.tabs={},{}
    local prefs=O.preferences(self.session.player)
    local w=self.width
    local function button(section,x,y,width,label,fn)
        local b=U.button(self,x,y,width,32,label,fn)
        b.section=section
        self.options[#self.options+1]=b
        return b
    end
    local names={"Desktop","Shop","Report","About"}
    local tw=math.floor((w-32)/4)
    for i,key in ipairs(names) do
        local name=key
        self.tabs[name]=U.button(self,16+(i-1)*tw,16,tw-3,33,prefText(name),function(p) p:tab(name) end)
    end
    U.button(self,w-130,430,112,32,tr("Back"),Panel.close)
    self.prev=button("Report",24,303,42,tr("Prev"),function(p) p:select(p.index-1) end)
    self.nextBtn=button("Report",74,303,42,tr("Next"),function(p) p:select(p.index+1) end)
    button("Report",w-404,303,166,tr("Scan"),Panel.refresh)
    self.fix=button("Report",w-228,303,204,tr("Review"),Panel.repair)
    local col=math.floor((w-60)/2)
    local function option(section,i,key,field,title,cycle)
        local btn=button(section,24+(i%2)*(col+12),112+math.floor(i/2)*43,col,key,function(p)
            if cycle then prefs[field]=cycle(prefs[field]) else prefs[field]=not prefs[field] end
        end)
        btn.labelFn=function() return key.."  /  "..title(prefs[field]) end
        return btn
    end
    local function yes(v) return tr(v and "On" or "Off") end
    local function no(v) return yes(not v) end
    option("Desktop",0,desktopText("Wallpaper"),"plain",function(v) return desktopText(v and "Solid" or "Dusk") end)
    option("Desktop",1,prefText("Accent"),"accent",function(v)
        return prefText(v==2 and "Teal" or v==3 and "Plum" or "Blue")
    end,function(v) return (v or 1)%3+1 end)
    option("Desktop",2,desktopText("Click"),"singleClick",function(v) return desktopText(v and "Single" or "Double") end)
    option("Desktop",3,desktopText("Startup"),"skipBoot",no)
    option("Desktop",4,prefText("Remember"),"remember",yes)
    option("Desktop",5,prefText("Max"),"maxWindows",yes)
    option("Desktop",6,prefText("Icons"),"bigIcons",yes)
    option("Desktop",7,prefText("Text"),"largeText",yes)
    option("Desktop",8,prefText("Sounds"),"quiet",no)
    button("Desktop",36+col,284,col,prefText("Reset"),function(p)
        prefs.positions=nil
        prefs.iconSlots=nil
        if p.session.window.byApp then p.session.window:layout() end
    end)
    option("Desktop",10,prefText("Size"),"monitorSize",function(v)
        return prefText(v==2 and "Compact" or v==3 and "Large" or "Default")
    end,function(v) return (v or 1)%3+1 end)
    option("Shop",0,tr("Payment"),"card",function(v)
        return getText(isClient() and "UI_ZBay_Wallet" or v and "UI_ZBay_Card" or "UI_ZBay_Cash")
    end):setEnable(not isClient())
    option("Shop",1,tr("Shipping"),"shipping",function(v) return getText("UI_ZBay_"..D.mode(v)) end,
        function(v) return v=="Fast" and "EconomyShip" or v=="EconomyShip" and "Normal" or "Fast" end)
    option("Shop",2,tr("Notice"),"muteNotice",no)
    option("Shop",3,tr("Sound"),"muteSound",no)
    option("Shop",4,prefText("Deals"),"deals",yes)
    option("Shop",5,prefText("Available"),"inStock",yes)
    option("Shop",6,prefText("Sort"),"sort",function(v)
        return prefText(v==2 and "Low" or v==3 and "High" or "Name")
    end,function(v) return (v or 1)%3+1 end)
    option("Shop",7,prefText("Volume"),"deliveryLevel",function(v) return (v or 100).."%" end,
        function(v) return (v or 100)%100+25 end)
    self:tab("Desktop")
end

function Panel:prerender()
    local w=self.width
    U.bevel(self,0,0,w,self.height,false)
    U.bevel(self,14,58,w-28,354,true)
    local function line(y,t,font) U.text(self,t,25,y,C.ink,font) end
    for _,btn in ipairs(self.options) do
        if btn.labelFn and btn.section==self.section then btn.caption=btn.labelFn() end
    end
    if self.section=="Report" then
        line(74,tr(O.localGame() and "Scope" or "MP"))
        local row=self.row
        self:setStencilRect(22,101,w-44,185)
        if row then
            line(116,self.index.." / "..#self.rows.."     "..row.label,UIFont.Medium)
            line(157,tr(row.code))
            line(193,tr(row.action or "Manual"))
            line(230,row.detail)
        else
            line(132,tr("Clean"),UIFont.Medium)
            line(179,tr("Safe"))
        end
        self:clearStencilRect()
        line(359,self.note or tr("Hint"))
    elseif self.section=="About" then
        U.mark(self,30,89,18)
        U.text(self,"KnoxOS 93   /   ZBAY B42",105,95,C.navy,UIFont.Medium)
        line(167,prefText("Guide"))
        line(202,prefText("Guide2"))
        line(237,prefText("Guide3"))
        line(320,"KNOX SYSTEMS     /     1993")
    else
        line(73,prefText(self.section),UIFont.Medium)
        line(369,prefText(self.section=="Desktop" and "DesktopHint" or "ShopHint"))
    end
    line(436,prefText("Saved"))
end

function R.open(s)
    if not s.canUse() or s.settings then return end
    local n=s.player:getPlayerNum()
    local w=math.min(700,getPlayerScreenWidth(n))
    local p=Panel:new(getPlayerScreenLeft(n)+(getPlayerScreenWidth(n)-w)/2,
        getPlayerScreenTop(n)+(getPlayerScreenHeight(n)-478)/2,w,478)
    p.session=s
    p:initialise()
    s.settings=p

    ZBayKnoxWindows.mount(p,s,"Settings")
end
