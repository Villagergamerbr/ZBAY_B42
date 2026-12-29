require "ZBayKnoxWindows"
require "ZBayStock"
require "ZBayEconomy"
require "ZBayCatalog"
require "ZBayMotors"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
ZBayEconomyPanel=ISPanel:derive("ZBayEconomyPanel")
local P,E=ZBayEconomyPanel,ZBayEconomy
local active={}
local function tr(k) return getText("UI_ZBay_"..k) end
local function send(s,a)
    a.x,a.y,a.z=s.sq:getX(),s.sq:getY(),s.sq:getZ()
    sendClientCommand(s.player,"ZBayEconomy","request",a)
end
function P.sync(s) send(s,{op="view",revision=E.data().revision,stockRev=E.data().stockRev,saleDay=E.data().saleDay}) end
Events.OnServerCommand.Add(function(module,cmd,a)
    if module~="ZBayEconomy" then return end
    E.receive(cmd,a)
    if cmd=="saved" and active[a.player] then
        active[a.player]:result(a.ok)
    end
end)
function P:close()
    if isClient() then active[self.session.player:getOnlineID()]=nil end
    self.search:unfocus()
    self.price:unfocus()
    self.stock:unfocus()
    ZBayKnoxWindows.remove(self)
    self.session.economy=nil
    if self.session.window then self.session.window:setVisible(true) end
end
function P:select(i)
    self.note=nil
    if i<1 then i=#self.rows elseif i>#self.rows then i=1 end
    self.index=i
    self.row=self.rows[i]
    local db=E.data()
    ZBayStock.prepare(db)
    self.revision=db.revision
    self.stockRev=db.stockRev or 0
    self.period=ZBayStock.period(db)
    self.stock:setVisible(self.group=="items")
    self.stock:setText("")
    local r=self.row and db[self.group][self.row.id] or {}
    self.price:setText(tostring(r.price or 0))
    self.blocked=r.blocked or false
    self.noSale=r.noSale or false
    self.sale:setVisible(self.group=="items")
    self:labels()
end
function P:labels()
    self.buy:setTitle(tr(self.blocked and "BuyOff" or "BuyOn"))
    self.sale:setTitle(tr(self.noSale and "SellOff" or "SellOn"))
end
function P:filter()
    self.rows={}
    local source=self.group=="items" and ZBayCatalog.load().items or ZBayMotors.catalog().rows
    local q=string.lower(self.search:getText())
    for _,r in ipairs(source) do
        if string.find(r.search or string.lower(r.id.." "..r.name),q,1,true) then
            table.insert(self.rows,r)
        end
    end
    self:select(1)
end
function P:result(ok)
    self.pending=false
    self:select(self.index)
    self.note=tr(ok and "SavedRule" or "RuleConflict")
end
function P:save(reset)
    if not self.row or self.pending or not self.session.canUse() then return end
    if self.revision~=E.data().revision or self.revision<0 then self:result(false) return end
    local n=tonumber(self.price:getText())
    if reset then n=0 end
    if not n or n<0 or n>1000000 or math.floor(n)~=n then self.note=tr("PriceHelp") return end
    local a={op="save",revision=self.revision,group=self.group,id=self.row.id,price=n,
        blocked=not reset and self.blocked,noSale=not reset and self.noSale}
    local entry=self.stock:getText()
    if self.group=="items" and (reset or entry~="") then
        local value=reset and -1 or tonumber(entry)
        if not value or value~=math.floor(value) or value>999 or (not reset and value<0) then
            self.note=tr("StockHelp")
            return
        end
        a.stock,a.stockRev,a.period=value,self.stockRev,self.period
    end
    if isClient() then
        self.pending=true
        self.note=tr("Loading")
        send(self.session,a)
    else self:result(E.save(self.session.player,a)) end
end
function P:initialise()
    ISPanel.initialise(self)
    self.backgroundColor={r=0.06,g=0.10,b=0.13,a=1}
    self.moveWithMouse=true
    self.group="items"
    local function button(x,y,w,title,fn)
        local b=ISButton:new(x,y,w,30,title,self,fn)
        b:initialise()
        self:addChild(b)
        return b
    end
    local function field(x,y,w)
        local f=ISTextEntryBox:new("",x,y,w,30)
        f:initialise()
        self:addChild(f)
        return f
    end
    button(492,10,112,tr("Desktop"),P.close)
    button(16,54,160,tr("SwapGroup"),function(p)
        p.group=p.group=="items" and "cars" or "items"
        p.search:setText("")
        p:filter()
    end)
    self.search=field(186,54,296)
    self.search.onCommandEntered=function() self:filter() end
    button(492,54,112,tr("Search"),P.filter)
    button(16,100,46,"<",function(p) p:select(p.index-1) end)
    button(558,100,46,">",function(p) p:select(p.index+1) end)
    self.stock=field(16,258,92)
    self.stock:setOnlyNumbers(true)
    self.stock:setMaxTextLength(3)
    self.price=field(16,186,135)
    self.price:setOnlyNumbers(true)
    self.buy=button(161,186,210,"",function(p) p.blocked=not p.blocked p:labels() end)
    self.sale=button(381,186,223,"",function(p) p.noSale=not p.noSale p:labels() end)
    button(16,306,180,tr("SaveRule"),function(p) p:save(false) end)
    button(206,306,180,tr("ResetRule"),function(p) p:save(true) end)
    self:filter()
end
function P:prerender()
    ISPanel.prerender(self)
    local function line(x,y,t) self:drawText(t,x,y,0.86,1,0.96,1,UIFont.Small) end
    line(16,17,tr("Economy").."   /   "..(self.group=="items" and "ZBAY" or "Muldraugh Motors"))
    local r=self.row
    if r then
        self:setStencilRect(70,95,480,65)
        line(76,106,self.index.." / "..#self.rows.."    "..r.name)
        line(76,132,r.id)
        self:clearStencilRect()
        local n
        if self.group=="items" then
            local left
            n,left=ZBayStock.quote(E.data(),r.id,r.category)
            line(120,264,tr("Stock").." "..(E.option("LimitedStock",true) and left or "--").."   "..tr("StockHelp"))
        else n=ZBayMotors.price(r,false) end
        line(404,314,tr("CurrentPrice").." $"..n)
    else line(76,106,tr("None")) end
    line(16,162,tr("PriceHelp"))
    line(16,229,tr("RuleHelp"))
    if self.note then line(16,349,self.note) end
end
function P.open(s)
    if not E.canEdit(s.player) or not s.canUse() then return end
    local n=s.player:getPlayerNum()
    local p=P:new(getPlayerScreenLeft(n)+(getPlayerScreenWidth(n)-620)/2,
        getPlayerScreenTop(n)+(getPlayerScreenHeight(n)-386)/2,620,386)
    p.session=s
    p:initialise()
    ZBayKnoxWindows.mount(p,s,"Economy")
    s.economy=p

    if isClient() then active[s.player:getOnlineID()]=p end
end
