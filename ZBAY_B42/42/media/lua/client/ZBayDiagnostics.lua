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
    self:removeFromUIManager()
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

function Panel:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    local function button(x,y,w,key,fn)
        local b=ISButton:new(x,y,w,30,tr(key),self,fn)
        b:initialise()
        self:addChild(b)
        return b
    end
    local w=self.width
    button(w-116,7,104,"Back",Panel.close)
    self.prev=button(16,266,42,"Prev",function(p) p:select(p.index-1) end)
    self.nextBtn=button(68,266,42,"Next",function(p) p:select(p.index+1) end)
    button(w-390,266,166,"Scan",Panel.refresh)
    self.fix=button(w-214,266,198,"Review",Panel.repair)
    local prefs=O.preferences(self.session.player)
    local half=math.floor((w-42)/2)
    local function toggle(x,y,key,field)
        local function label() return tr(key).."  /  "..tr(prefs[field] and "Off" or "On") end
        local b=button(x,y,half,key,function(panel,btn)
            prefs[field]=not prefs[field]
            btn:setTitle(label())
        end)
        b:setTitle(label())
    end
    toggle(16,390,"Notice","muteNotice")
    toggle(26+half,390,"Sound","muteSound")
    local function payment() return tr("Payment").."  /  "..getText(isClient() and "UI_ZBay_Wallet" or prefs.card and "UI_ZBay_Card" or "UI_ZBay_Cash") end
    local pay=button(16,430,half,"Payment",function(panel,btn)
        prefs.card=not prefs.card
        btn:setTitle(payment())
    end)
    pay:setEnable(not isClient())
    pay:setTitle(payment())
    local function shipping() return tr("Shipping").."  /  "..getText("UI_ZBay_"..D.mode(prefs.shipping)) end
    local ship=button(26+half,430,half,"Shipping",function(panel,btn)
        prefs.shipping=prefs.shipping=="Fast" and "EconomyShip" or prefs.shipping=="EconomyShip" and "Normal" or "Fast"
        btn:setTitle(shipping())
    end)
    ship:setTitle(shipping())
    self:refresh()
end

function Panel:prerender()
    ISPanel.prerender(self)
    local w=self.width
    self:drawRect(0,0,w,self.height,1,0.055,0.095,0.125)
    self:drawRect(0,0,w,44,1,0.06,0.18,0.31)
    self:drawText("ZBAY  /  "..tr("Title"),16,10,1,1,1,1,UIFont.Medium)
    self:drawRect(14,87,w-28,157,1,0.10,0.16,0.20)
    local function line(y,t) self:drawText(t,24,y,0.92,0.96,1,1,UIFont.Small) end
    self:setStencilRect(14,45,w-28,216)
    line(57,tr(O.localGame() and "Scope" or "MP"))
    local row=self.row
    if row then
        self:drawText(self.index.." / "..#self.rows.."     "..row.label,24,99,1,0.82,0.46,1,UIFont.Medium)
        line(137,tr(row.code))
        line(166,tr(row.action or "Manual"))
        line(199,row.detail)
    else
        self:drawText(tr("Clean"),24,116,0.45,1,0.8,1,UIFont.Medium)
        line(161,tr("Safe"))
    end
    self:clearStencilRect()
    line(316,self.note or tr("Hint"))
    self:drawRect(0,349,w,32,1,0.06,0.18,0.31)
    line(356,tr("Personal"))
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
    s.window:setVisible(false)
    p:addToUIManager()
end
