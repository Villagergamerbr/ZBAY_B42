require "ZBayMarket"
require "ZBayBank"
-- Single-player orders. Only primitives and Lua tables go into player ModData.
require "ZBayCatalog"
ZBayOrders = {}
local O = ZBayOrders
local markers = {}
local function tr(k) return getText("UI_ZBay_" .. k) end
local function now() return getGameTime():getWorldAgeHours() end
function O.localGame() return not isClient() and not isServer() end
function O.book(p)
    local m = p:getModData()
    if not m.ZBayOrders then m.ZBayOrders = {list={}} end
    return m.ZBayOrders
end

function O.location(a)
    if not a then return tr("MarkHelp") end
    return a.x .. ", " .. a.y .. ", " .. a.z
end

local function valid(s)
    return s and s:getZ()==0 and s:isOutside() and s:isFree(false) and not s:getVehicleContainer()
end

local function square(a)
    if a then return getCell():getGridSquare(a.x,a.y,a.z) end
end

local function clearMarker(p)
    local m = markers[p]
    if m then
        getWorldMarkers():removeGridSquareMarker(m.handle)
        markers[p] = nil
    end
end

local function mark(p)
    local s = p:getSquare()
    if not valid(s) then return end
    clearMarker(p)
    markers[p] = {address={x=s:getX(), y=s:getY(), z=s:getZ()},
        handle=getWorldMarkers():addGridSquareMarker(s,0.2,1,0.65,true,0.65)}
    p:Say(tr("MarkAgain"))
end

local function confirm(p)
    local m = markers[p]
    if m and valid(square(m.address)) then
        O.book(p).address = m.address
        p:Say(tr("Marked") .. " " .. O.location(m.address))
    end
    clearMarker(p)
end

function O.context(index, context, test)
    if not O.localGame() then return end
    local p = getSpecificPlayer(index)
    if not p or p:getVehicle() then return end
    local m = markers[p]
    if not m and not valid(p:getSquare()) then return end
    if test then return ISWorldObjectContextMenu.setTest() end
    if m then
        context:addOption(tr("ConfirmMark") .. " " .. O.location(m.address),p,confirm)
        context:addOption(tr("Discard"),p,clearMarker)
    else
        context:addOption(tr("Mark"),p,mark)
    end
end

local function setting(key, fallback)
    local opts = SandboxVars and SandboxVars.ZBay42
    if opts and opts[key] ~= nil then return opts[key] end
    return fallback
end

function O.stoneChance()
    return setting("DeliveryStoneChance",0)
end

function O.terms(fast)
    if fast then return setting("ExpressHours",1),setting("ExpressFee",50) end
    return setting("NormalHours",24),0
end

local function dateAfter(hours)
    local t = getGameTime()
    local y,m,d = t:getYear(),t:getMonth()+1,t:getDay()+1
    local minutes = math.floor(t:getTimeOfDay()*60+0.01)+hours*60
    d = d + math.floor(minutes/1440)
    local days = {31,28,31,30,31,30,31,31,30,31,30,31}
    if y%4==0 and (y%100~=0 or y%400==0) then days[2]=29 end
    while d > days[m] do
        d = d-days[m]
        m = m+1
        if m>12 then m=1 y=y+1 end
    end
    local function pad(n) return n<10 and "0"..n or tostring(n) end
    return pad(d).."/"..pad(m).."/"..y.." "..pad(math.floor(minutes/60)%24)..":"..pad(minutes%60)
end

-- Build off-map first. Never publish a partial parcel.
local function pack(order)
    local box = instanceItem("Base.Parcel_ExtraLarge")
    if not box then return nil,"Unavailable" end
    box:setName("ZBAY #" .. order.id)
    local bag = box:getInventory()
    if order.stone then
        local stone=instanceItem("Base.Stone2")
        if not stone or not bag:AddItem(stone) then return nil,"Unavailable" end
        return box
    end
    local weight = 0
    for id,n in pairs(order.items) do
        for i=1,n do
            local item = instanceItem(id)
            if not item or item:getFullType()~=id then return nil,"Unavailable" end
            ZBayBank.markStoreCard(item)
            weight = weight + item:getActualWeight()
            if weight > 20.0001 then return nil,"Heavy" end
            if not bag:AddItem(item) then return nil,"Unavailable" end
        end
    end
    return box
end

function O.place(p,cart,fast,card)
    if not O.localGame() then return nil,"Solo" end
    local book = O.book(p)
    local a = book.address
    if not a then return nil,"MarkHelp" end
    local s = square(a)
    if s and not valid(s) then return nil,"Blocked" end
    local qty,subtotal = ZBayCatalog.total(ZBayCatalog.load(),cart)
    if not qty then return nil,"StockChanged" end
    if qty==0 then return nil,"Empty" end
    local db=ZBayEconomy.data()
    local changes=ZBayStock.adjust(db,cart,false)
    if setting("LimitedStock",true) and not changes then return nil,"StockChanged" end
    local hours,fee = O.terms(fast)
    local o = {id=#book.list+1, items={},qty=qty,total=subtotal+fee,fee=fee,fast=fast,card=card==true,
        address={x=a.x,y=a.y,z=a.z},due=now()+hours,dispatch=now()+hours/2,
        eta=dateAfter(hours),state="Preparing",refund=setting("Refund",true)}
    for id,n in pairs(cart) do o.items[id]=n end
    if o.card and not ZBayBank.hasCard(p) then return nil,"NeedCard" end
    local available=o.card and ZBayBank.account(p).balance or ZBayBank.cash(p)
    if available<o.total then return nil,"Short" end
    local ok,box,reason = pcall(pack,o)
    if not ok or not box then return nil,reason or "Unavailable" end
    local paid,err
    if o.card then paid,err=ZBayBank.pay(p,o.total,o.id)
    else paid,err=ZBayBank.take(p,o.total) end
    if not paid then return nil,err end
    ZBayStock.commit(db,changes)
    o.stockTaken=changes~=nil
    -- Roll once after payment. Redirects and reloads cannot change the result.
    local risk=O.stoneChance()
    o.stone=risk>0 and ZombRand(100)<risk
    book.list[o.id] = o
    for id in pairs(o.items) do cart[id]=nil end
    return o
end

function O.state(o)
    if o.state=="Preparing" and now()>=o.dispatch then return "Transit" end
    return o.state
end

function O.cancel(p,o)
    if not O.localGame() or O.book(p).list[o.id]~=o or O.state(o)~="Preparing" then return false end
    ZBayStock.restore(o)
    o.state="Cancelled"
    o.owed=o.refund and o.total or 0
    return true
end

function O.redirect(p,o)
    local b=O.book(p)
    if not O.localGame() or b.list[o.id]~=o or not b.address then return false end
    if o.state~="Blocked" and o.state~="Waiting" then return false end
    o.address={x=b.address.x,y=b.address.y,z=b.address.z}
    o.state="Transit"
    return true
end

local function notify(p,o)
    if setting("DeliveryNotice",true) then
        p:setHaloNote("ZBAY #"..o.id.." - "..tr(o.state=="Delivered" and o.stone and "StoneReceived" or o.state))
    end
    if o.state~="Delivered" or not setting("DeliverySound",true) then return end
    local volume=setting("DeliveryVolume",50)
    if volume<=0 then return end
    local mgr=getSoundManager()
    local id=mgr:playUISound("UIObjectMenuObjectPlace")
    if not id or id==0 then id=mgr:playUISound("UIActivatePlayButton") end
    local emitter=mgr:getUIEmitter()
    if emitter and id and id~=0 then emitter:setVolume(id,volume/100) end
end

local function deliver(p,o)
    local s=square(o.address)
    if not s then o.state="Waiting" return end
    if not valid(s) then o.state="Blocked" return end
    local ok,box=pcall(pack,o)
    if not ok or not box then
        ZBayStock.restore(o)
        o.state="Failed"
        o.owed=o.total
        return
    end
    pcall(function() return s:AddWorldInventoryItem(box,0.5,0.5,0) end)
    if not box:getWorldItem() then o.state="Blocked" return end
    o.state="Delivered"
    o.received=dateAfter(0)
end

function O.process(p)
    if not O.localGame() or not p or p:isDead() then return end
    local b=p:getModData().ZBayOrders
    if not b then return end
    for _,o in ipairs(b.list) do
        if o.state=="Preparing" or o.state=="Transit" or o.state=="Waiting" or o.state=="Blocked" then
            if now()>=o.due then
                local previous=o.state
                deliver(p,o)
                if previous~=o.state then notify(p,o) end
            end
        end
        if o.owed and o.owed>0 then ZBayBank.refund(p,o) end
    end
end

Events.EveryTenMinutes.Add(function()
    if O.localGame() then
        for i=0,getNumActivePlayers()-1 do
            local player=getSpecificPlayer(i)
            O.process(player)
            ZBayMarket.soloTick(player)
        end
    end
end)
