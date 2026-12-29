require "ZBayKnoxWindows"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
require "ZBayMarket"
require "ZBayBank"
ZBayMarketPanel=ISPanel:derive("ZBayMarketPanel")
local P=ZBayMarketPanel
local active={}
local function tr(k) return getText("UI_ZBay_"..k) end
local function numeric(field)
    local s=field:getText()
    if string.match(s,"^%d+$") then return tonumber(s) end
end
function P:close()
    self.qty:unfocus()
    self.price:unfocus()
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    active[self.session.player]=nil
    self.session.market=nil
    if self.session.window then self.session.window:setVisible(true) end
end
function P:button(x,y,w,label,callback)
    local b=ISButton:new(x,y,w,30,label,self,callback)
    b:initialise()
    self:addChild(b)
    return b
end
function P:field(x,y,w,initial)
    local e=ISTextEntryBox:new(initial,x,y,w,30)
    e:initialise()
    self:addChild(e)
    e:setOnlyNumbers(true)
    e:setMaxTextLength(8)
    return e
end
function P:choose(i)
    self.confirm=nil
    self.current=self.data.rows[i]
    local r=self.current
    local sell=self.tab=="sell" and r~=nil
    local mine=self.tab=="mine" and r~=nil
    self.qty:setVisible(sell)
    self.price:setVisible(sell or (mine and not r.expired))
    self.qty:setText("1")
    self.price:setText(mine and tostring(r.price) or "")
    self.list:setVisible(sell)
    self.instant:setVisible(sell and self.data.instant==true)
    self.buy:setVisible(self.tab=="browse" and r~=nil)
    self.cancel:setVisible(mine)
    self.accept:setVisible(mine and r.offer~=nil)
    self.counter:setVisible(mine and not r.expired)
    for j,b in ipairs(self.lines) do
        b:setVisible(self.data.rows[j]~=nil)
        b:setTitle(j==i and ">" or "+")
    end
end
function P:receive(data)
    self.busy=false
    self.data=data
    self.note=data.msg and tr(data.msg) or nil
    self.prev:setEnable(data.page>1)
    self.nextPage:setEnable(data.page<data.pages)
    self:choose(1)
end
function P:send(op,tab,page)
    if self.busy or not self.session.canUse() then return end
    local s=self.session.sq
    local a={op=op,tab=tab or self.tab,page=page or self.data.page,seq=self.data.seq,
        x=s:getX(),y=s:getY(),z=s:getZ()}
    local r=self.current
    if op~="view" then
        if r then
            a.key=r.key
            a.id=r.id
            a.n=numeric(self.qty)
            a.price=numeric(self.price)
            if op=="instant" and a.n and a.n>=1 and a.n<=math.min(r.n,100) then
                a.quote=ZBayMarket.quote(r,a.n,self.data.fee)
                a.price=a.quote
            end
            if op=="buy" then a.price=r.price elseif op=="accept" then a.price=r.offer end
        end
        local signature=op.."/"..tostring(a.n).."/"..tostring(a.price)
        if self.confirm~=signature then
            self.confirm=signature
            self.note=tr("Double")..(r and (op=="buy" or op=="list" or op=="counter" or op=="accept") and a.price and "   $"..a.price or "")
            return
        end
    end
    self.confirm=nil
    self.tab=a.tab
    self.busy=true
    self.note=tr("Loading")
    if isClient() then sendClientCommand(self.session.player,"ZBayMarket","request",a)
    else self:receive(ZBayMarket.request(self.session.player,a)) end
end
function P:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.backgroundColor={r=0.065,g=0.10,b=0.13,a=1}
    self.data={rows={},page=1,pages=1}
    self.tab="browse"
    local w=self.width
    self:button(w-116,8,102,tr("Back"),P.close)
    for i,k in ipairs({"browse","sell","mine","history"}) do
        local key=k
        self:button(14+(i-1)*((w-24)/4),54,(w-24)/4-5,tr(key),function(p) p:send("view",key,1) end)
    end
    self.lines={}
    for i=1,5 do
        local idx=i
        self.lines[i]=self:button(16,107+(i-1)*43,36,"+",function(p)
            if not p.busy then p.note=nil p:choose(idx) end
        end)
    end
    self.prev=self:button(14,325,44,"<",function(p) p:send("view",nil,p.data.page-1) end)
    self.nextPage=self:button(167,325,44,">",function(p) p:send("view",nil,p.data.page+1) end)
    self:button(221,325,110,tr("Refresh"),function(p) p:send("view") end)
    if isClient() then
        self:button(w-353,325,180,tr("Fund"),function(p) p:send("fund") end)
        self:button(w-165,325,150,tr("Cashout"),function(p) p:send("cashout") end)
    end
    self.qty=self:field(14,402,76,"1")
    self.price=self:field(104,402,116,"")
    local function action(x,width,label,op)
        return self:button(x,402,width,tr(label),function(p) p:send(op) end)
    end
    self.list=action(232,140,"Publish","list")
    self.instant=action(383,194,"Instant","instant")
    self.buy=action(14,180,"BuyLot","buy")
    self.counter=action(232,150,"Counter","counter")
    self.accept=action(392,162,"Accept","accept")
    self.cancel=action(w-179,165,"Recover","cancel")
    self:choose(1)
end
function P:prerender()
    ISPanel.prerender(self)
    local d,w=self.data,self.width
    local function line(x,y,t) self:drawText(t,x,y,0.90,0.97,1,1,UIFont.Small) end
    self:drawRect(1,1,w-2,44,1,0.06,0.19,0.32)
    self:drawText("ZBAY   /   "..tr("Market"),14,11,1,1,1,1,UIFont.Medium)
    self:drawTextRight((isClient() and tr("Wallet") or "Knox Bank").." $"..(d.balance or 0),w-130,13,0.56,1,0.78,1,UIFont.Small)
    if self.busy then line(16,460,tr("Loading")) return end
    if #d.rows==0 then line(16,160,tr(self.tab=="sell" and "NoStock" or "None")) end
    for i,r in ipairs(d.rows) do
        local y=101+(i-1)*43
        self:drawRect(56,y,w-70,40,1,0.10,r==self.current and 0.30 or 0.16,0.20)
        self:setStencilRect(58,y,w-340,40)
        line(66,y+9,r.n.." x "..(getItemNameFromFullType(r.item) or r.item))
        self:clearStencilRect()
        local info=r.kind and tr(r.kind) or math.floor(100*r.hp/r.max).."%"
        if r.price then info=info.."   $"..r.price end
        if r.hours then info=info.."   "..(r.expired and tr("Expired") or r.hours.." h") end
        if r.kind then info=info.."   #"..r.id end
        self:drawTextRight(info,w-26,y+9,0.65,1,0.84,1,UIFont.Small)
    end
    line(80,331,d.page.." / "..d.pages)
    local r=self.current
    if r and self.tab=="sell" then
        line(14,375,tr("Qty"))
        line(104,375,tr("LotPrice"))
        local n=numeric(self.qty)
        local hint=tr("Commission").." "..d.fee.."%"
        if d.instant and n and n>=1 and n<=math.min(100,r.n) then
            hint=hint.."    "..tr("InstantNet").." $"..ZBayMarket.quote(r,n,d.fee)
        end
        line(235,375,hint)
    elseif r and self.tab=="mine" and not r.expired then
        line(104,375,tr("LotPrice"))
        line(232,375,r.offer and tr("Offer").." $"..r.offer or tr("Commission").." "..r.fee.."%")
    elseif r and self.tab=="browse" then
        line(14,375,tr("Package"))
    end
    local hint=tr(isClient() and "MPHint" or "SoloHint")
    if self.tab=="sell" and d.cap then hint=tr("MarketLimit").."   /   100   /   20 kg   /   $"..d.cap end
    line(14,457,self.note or hint)
end
function P.open(session)
    if session.market then session.market:bringToTop() return end
    local n=session.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=math.min(800,sw),500
    local p=P:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    p.session=session
    p:initialise()
    ZBayKnoxWindows.mount(p,session,"Market")
    session.market=p
    active[session.player]=p

    p:send("view")
end
Events.OnServerCommand.Add(function(module,command,data)
    if module~="ZBayMarket" or command~="result" then return end
    for player,p in pairs(active) do
        if player:getOnlineID()==data.player and p.busy then p:receive(data) end
    end
end)
