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
local theme={ink={0.035,0.23,0.20},paper={1,0.985,0.91},action={0.02,0.39,0.29},tint={1,0.81,0.39}}
local sage={0.86,0.91,0.82}
local rust={0.66,0.19,0.08}
local function condition(r)
    if r.kind then return tr(r.kind) end
    return math.floor(100*r.hp/math.max(1,r.max)).."%"
end
local function describe(r)
    r.title=getItemNameFromFullType(r.item) or r.item
    local script=getScriptManager():getItem(r.item)
    if not script then return end
    r.weight=script:getActualWeight()
    if script.getIcon then
        local icons=script:getIconsForTexture()
        local key=icons and not icons:isEmpty() and icons:get(0) or script:getIcon()
        r.icon=key and tryGetTexture("Item_"..key)
    end
end
local function paintLot(b)
    local r=b.lot
    if not r then return end
    local U=ZBayKnoxUI
    local bg=b.latched and theme.ink or b.mouseOver and theme.tint or theme.paper
    local fg=b.latched and theme.paper or theme.ink
    U.fill(b,0,0,b.width,b.height,bg)
    U.fill(b,0,0,4,b.height,b.latched and theme.tint or sage)
    local y=math.floor((b.height-40)/2)
    if r.icon then b:drawTextureScaledAspect2(r.icon,10,y+2,36,36,1,1,1,1) end
    U.clipped(b,r.n.." x "..r.title,52,y,b.width-64,fg)
    local info=condition(r)
    if r.hours then info=info.."    /    "..(r.expired and tr("Expired") or r.hours.." h") end
    if r.offer then info=info.."    /    "..tr("Offer").." $"..r.offer end
    U.clipped(b,info,52,y+21,b.width-151,b.latched and theme.tint or fg)
    if r.price then U.text(b,"$"..r.price,b.width-92,y+21,fg) end
end
function P:button(x,y,w,label,callback,primary)
    return ZBayKnoxUI.appButton(self,x,y,w,30,label,callback,theme,primary)
end
function P:field(x,y,w,initial)
    local e=ISTextEntryBox:new(initial,x,y,w,30)
    e:initialise()
    self:addChild(e)
    e.backgroundColor={r=0.035,g=0.19,b=0.17,a=1}
    e:setOnlyNumbers(true)
    e:setMaxTextLength(8)
    return e
end
function P:choose(i)
    self.qty:unfocus()
    self.price:unfocus()
    self.confirm=nil
    self.current=self.data.rows[i]
    for key,b in pairs(self.tabs) do b.latched=key==self.tab end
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
        b.lot=self.data.rows[j]
        b.latched=j==i
    end
end
function P:receive(data)
    self.busy=false
    -- Solo history rows may reference saved ModData. Keep textures on UI copies only.
    for i,source in ipairs(data.rows) do
        local r={}
        for key,value in pairs(source) do r[key]=value end
        describe(r)
        data.rows[i]=r
    end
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
    self.qty:unfocus()
    self.price:unfocus()
    self.tab=a.tab
    self.busy=true
    self.note=tr("Loading")
    if isClient() then sendClientCommand(self.session.player,"ZBayMarket","request",a)
    else self:receive(ZBayMarket.request(self.session.player,a)) end
end
function P:knoxResize(w,h)
    self:setWidth(w)
    self:setHeight(h)
    local split=math.floor(w*0.55)
    self.split=split
    local place=ZBayKnoxUI.place
    local col=math.floor((w-22)/4)
    for i,key in ipairs({"browse","sell","mine","history"}) do
        place(self.tabs[key],12+(i-1)*col,52,col-4,31)
    end
    local step=math.floor((h-226)/5)
    for i,b in ipairs(self.lines) do place(b,12,93+(i-1)*step,split-22,step-3) end
    place(self.back,w-112,8,100,30)
    place(self.prev,12,h-130,37,29)
    place(self.nextPage,138,h-130,37,29)
    place(self.reload,182,h-130,116,29)
    if self.fund then
        place(self.fund,w-330,h-130,181,29)
        place(self.cashout,w-143,h-130,131,29)
    end
    for _,b in ipairs(self.actions) do b:setY(h-68) end
    self.cancel:setX(w-157)
    self.qty:setY(h-68)
    self.price:setY(h-68)
end

function P:onMouseWheel(delta)
    local page=self.data.page+(delta>0 and 1 or -1)
    if page>=1 and page<=self.data.pages then self:send("view",nil,page) end
    return true
end

function P:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.restWidth,self.restHeight=self.width,self.height
    self.data={rows={},page=1,pages=1}
    self.tab="browse"
    self.back=self:button(0,0,100,tr("Back"),P.close)
    self.tabs,self.lines,self.actions={},{},{}
    for _,k in ipairs({"browse","sell","mine","history"}) do
        local key=k
        self.tabs[key]=self:button(0,0,120,tr(key),function(p) p:send("view",key,1) end)
    end
    for i=1,5 do
        local idx=i
        self.lines[i]=ZBayKnoxUI.button(self,0,0,200,48,"FleaLot",function(p)
            if not p.busy then p.note=nil p:choose(idx) end
        end,paintLot)
    end
    self.prev=self:button(0,0,40,"<",function(p) p:onMouseWheel(-1) end)
    self.nextPage=self:button(0,0,40,">",function(p) p:onMouseWheel(1) end)
    self.reload=self:button(0,0,110,tr("Refresh"),function(p) p:send("view") end)
    if isClient() then
        self.fund=self:button(0,0,180,tr("Fund"),function(p) p:send("fund") end)
        self.cashout=self:button(0,0,150,tr("Cashout"),function(p) p:send("cashout") end)
    end
    self.qty=self:field(12,0,72,"1")
    self.price=self:field(92,0,115,"")
    local function action(x,width,label,op,primary)
        local b=self:button(x,0,width,tr(label),function(p) p:send(op) end,primary)
        self.actions[#self.actions+1]=b
        return b
    end
    self.list=action(220,138,"Publish","list",true)
    self.instant=action(366,190,"Instant","instant")
    self.buy=action(12,185,"BuyLot","buy",true)
    self.counter=action(220,143,"Counter","counter")
    self.accept=action(371,156,"Accept","accept",true)
    self.cancel=action(0,145,"Recover","cancel")
    self:knoxResize(self.width,self.height)
    self:choose(1)
end

function P:prerender()
    ISPanel.prerender(self)
    local U,d,w,h=ZBayKnoxUI,self.data,self.width,self.height
    local ink,cream,gold=theme.ink,theme.paper,theme.tint
    local x=self.split+8
    local function line(y,t,c,font) U.clipped(self,t,x,y,w-x-20,c or ink,font) end
    U.fill(self,0,0,w,h,sage)
    U.fill(self,0,0,w,45,ink)
    U.image(self,"Market",13,4,36,36)
    U.text(self,"FleaNet",58,10,cream,UIFont.Medium)
    U.text(self,tr("FleaTag"),153,14,gold)
    U.clipped(self,(isClient() and tr("Wallet") or "Knox Bank").." $"..(d.balance or 0),w-345,13,225,cream)
    U.fill(self,0,45,w,3,gold)
    U.text(self,d.page.." / "..d.pages,93,h-126,ink,nil,true)
    U.fill(self,0,h-95,w,62,cream)
    U.fill(self,0,h-32,w,32,ink)
    local r=self.current
    if self.busy then U.text(self,tr("Loading"),14,h-25,cream) return end
    if not r then
        U.clipped(self,tr(self.tab=="sell" and "NoStock" or "None"),16,120,w-32,ink)
    else
        U.fill(self,x-8,93,w-x-4,h-229,cream)
        U.fill(self,x-8,93,w-x-4,4,theme.action)
        if r.icon then self:drawTextureScaledAspect2(r.icon,x,110,48,48,1,1,1,1) end
        U.clipped(self,r.title,x+56,106,w-x-75,ink,UIFont.Medium)
        local amount=r.n.." "..tr("FleaUnits")
        if r.weight then amount=amount.."   /   "..math.floor(r.n*r.weight*100+0.5)/100 .." kg" end
        U.clipped(self,amount,x+56,136,w-x-76,ink)
        U.fill(self,x,166,w-x-24,1,sage)
        if r.kind then
            line(178,tr(r.kind).."   #"..r.id,ink,UIFont.Medium)
        else
            line(178,tr("FleaCondition").."   "..condition(r))
            U.fill(self,x,204,w-x-26,6,sage)
            U.fill(self,x,204,math.floor((w-x-26)*math.min(1,r.hp/math.max(1,r.max))),6,theme.action)
        end
        if r.price then
            line(222,tr("Total").."  $"..r.price,theme.action,UIFont.Medium)
            line(252,tr("FleaUnit").."  $"..math.floor(r.price*100/r.n+0.5)/100)
            if r.hours then line(278,"#"..r.id.."   /   "..(r.expired and tr("Expired") or tr("FleaTime").." "..r.hours.." h"),r.expired and rust or ink) end
            if r.offer then line(306,tr("Offer").."  $"..r.offer,rust,UIFont.Medium) end
        end
        if self.tab=="sell" or (self.tab=="mine" and not r.expired) then
            local sell=self.tab=="sell"
            local fee=(sell and d.fee or r.fee) or d.fee or 0
            local price=numeric(self.price)
            local n=numeric(self.qty)
            local y=h-91
            if sell then U.text(self,tr("Qty"),12,y,ink) end
            U.text(self,tr("LotPrice"),92,y,ink)
            U.text(self,tr("Commission").." "..fee.."%",220,y,ink)
            if price and price>0 then
                U.clipped(self,tr("FleaNetPay").." $"..(price-math.floor(price*fee/100)),390,y,w-404,theme.action)
            end
            if sell and d.instant and n and n>=1 and n<=math.min(100,r.n) then
                line(224,tr("InstantNet"))
                line(250,"$"..ZBayMarket.quote(r,n,fee),theme.action,UIFont.Medium)
            end
            if sell and r.weight and n then line(298,tr("FleaWeight").." "..math.floor(n*r.weight*100+0.5)/100 .." / 20 kg",n*r.weight>20.0001 and rust or ink) end
        elseif self.tab=="browse" then
            U.clipped(self,tr("Package"),208,h-63,w-220,ink)
        end
    end
    local hint=tr(isClient() and "MPHint" or "SoloHint")
    if self.tab=="sell" and d.cap then hint=tr("MarketLimit").."   /   100   /   20 kg   /   $"..d.cap end
    U.clipped(self,self.note or hint,13,h-25,w-26,self.note and gold or cream)
end
function P.open(session)
    if session.market then session.market:bringToTop() return end
    local n=session.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=ZBayKnoxWindows.bounds(session,math.min(720,sw),math.min(490,sh))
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
