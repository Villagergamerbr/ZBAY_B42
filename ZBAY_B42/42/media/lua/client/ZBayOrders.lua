require "ZBayDelivery"
local D=ZBayDelivery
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
    local b=m.ZBayOrders
    if not b.addresses then
        b.addresses={}
        if b.address and not b.address.office then b.addresses[1]=D.copy(b.address) end
    end
    return b
end

function O.location(a)
    if not a then return tr("MarkHelp") end
    return (a.name and a.name.."  " or "")..a.x .. ", " .. a.y .. ", " .. a.z
end

local valid=D.valid
function O.saveAddress(p,a,name)
    local dest,err=D.destination(a)
    if not dest then return false,err end
    local book=O.book(p)
    if dest.office then book.address=dest return true end
    local s=getCell():getGridSquare(dest.x,dest.y,0)
    if s and not valid(s) then return false,"Blocked" end
    local index
    for i,v in ipairs(book.addresses) do
        if v.x==dest.x and v.y==dest.y then index=i break end
    end
    if not index and #book.addresses>=ZBayEconomy.option("AddressLimit",10) then return false,"AddressFull" end
    if name and #name>120 then return false,"AddressFull" end
    if name and string.find(name,"%S") then dest.name=name
    elseif index then dest.name=book.addresses[index].name end
    book.addresses[index or #book.addresses+1]=dest
    book.address=D.copy(dest)
    return true
end
function O.removeAddress(p,a)
    local b=O.book(p)
    for i,v in ipairs(b.addresses) do
        if not a.office and v.x==a.x and v.y==a.y then
            table.remove(b.addresses,i)
            if b.address and not b.address.office and b.address.x==a.x and b.address.y==a.y then
                b.address=D.copy(b.addresses[1])
            end
            return true
        end
    end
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

local function greenMarker(s)
    return getWorldMarkers():addGridSquareMarker(s,0.2,1,0.65,true,0.65)
end

-- Keep transient world handles separate from the right-click confirmation and saves.
local pickups={}
local function syncDoors(slot)
    for id,handle in pairs(slot.handles) do
        local a=slot.doors[id]
        if not a or not square(a) then
            getWorldMarkers():removeGridSquareMarker(handle)
            slot.handles[id]=nil
        end
    end
    for id,a in pairs(slot.doors) do
        if not slot.handles[id] then
            local s=square(a)
            if s then slot.handles[id]=greenMarker(s) end
        end
    end
end

function O.refreshPickups(p)
    local index=p:getPlayerNum()
    local slot=pickups[index] or {handles={}}
    pickups[index]=slot
    slot.player=p
    slot.doors={}
    local book=p:getModData().ZBayOrders
    if type(book)=="table" and type(book.list)=="table" and not p:isDead() then
        for _,order in ipairs(book.list) do
            local a=type(order)=="table" and order.address
            if type(a)=="table" and order.state=="AwaitPickup" and a.office and type(a.x)=="number" and type(a.y)=="number" and a.z==0 then slot.doors[a.office]=a end
        end
    end
    syncDoors(slot)
end

-- Recheck loaded squares without scanning the order history on every frame.
local ticks=0
Events.OnTick.Add(function()
    ticks=ticks+1
    if ticks<30 then return end
    ticks=0
    for i,slot in pairs(pickups) do
        if getSpecificPlayer(i)~=slot.player or slot.player:isDead() then
            slot.doors={}
            syncDoors(slot)
            pickups[i]=nil
        else
            syncDoors(slot)
        end
    end
    for i=0,getNumActivePlayers()-1 do
        local p=getSpecificPlayer(i)
        if p and not pickups[i] and not p:isDead() then O.refreshPickups(p) end
    end
end)

local function mark(p)
    local s = p:getSquare()
    if not valid(s) then return end
    clearMarker(p)
    markers[p] = {address={x=s:getX(), y=s:getY(), z=s:getZ()},
        handle=greenMarker(s)}
    p:Say(tr("MarkAgain"))
end

local function confirm(p)
    local m = markers[p]
    if m and valid(square(m.address)) then
        local ok,err=O.saveAddress(p,m.address)
        p:Say(ok and tr("Marked").." "..O.location(m.address) or tr(err))
    end
    clearMarker(p)
end

function O.context(index, context, test)
    if isServer() or (isClient() and not ZBayEconomy.option("MPShipping",true)) then return end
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

local pack=D.pack
local dateAfter=D.dateAfter
function O.place(p,cart,fast,card,expected)
    if not O.localGame() then return nil,"Solo" end
    local book = O.book(p)
    local a = book.address
    if not a then return nil,"MarkHelp" end
    local qty,subtotal = ZBayCatalog.total(ZBayCatalog.load(),cart)
    if not qty then return nil,"StockChanged" end
    if qty==0 then return nil,"Empty" end
    local db=ZBayEconomy.data()
    local changes=ZBayStock.adjust(db,cart,false)
    if setting("LimitedStock",true) and not changes then return nil,"StockChanged" end
    local o,why=D.new(p,#book.list+1,a,fast,cart,subtotal)
    if not o then return nil,why end
    if expected and o.total~=expected then return nil,"Reprice" end
    o.card=card==true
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
    D.schedule(o)
    book.list[o.id] = o
    for id in pairs(o.items) do cart[id]=nil end
    return o
end

O.state=D.state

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
    local dest=D.destination(b.address)
    if not dest or dest.office then return false end
    o.address=dest
    o.state="Transit"
    return true
end

function O.preferences(p)
    local data=p:getModData()
    if type(data.ZBayPreferences)~="table" then data.ZBayPreferences={} end
    return data.ZBayPreferences
end

function O.notify(p,o)
    local prefs=O.preferences(p)
    if not prefs.muteNotice and setting("DeliveryNotice",true) then
        p:setHaloNote("ZBAY #"..o.id.." - "..tr(o.state=="Delivered" and o.stone and "StoneReceived" or o.state))
    end
    if prefs.muteSound or o.state~="Delivered" or not setting("DeliverySound",true) then return end
    local volume=setting("DeliveryVolume",50)*(prefs.deliveryLevel or 100)/100
    if volume<=0 then return end
    local mgr=getSoundManager()
    local id=mgr:playUISound("UIObjectMenuObjectPlace")
    if not id or id==0 then id=mgr:playUISound("UIActivatePlayButton") end
    local emitter=mgr:getUIEmitter()
    if emitter and id and id~=0 then emitter:setVolume(id,volume/100) end
end

local function deliver(p,o)
    if D.arrive(o) then return end
    local s=square(o.address)
    if not s then o.state="Waiting" return end
    if not valid(s) then o.state="Blocked" return end
    local ok,box=pcall(pack,o)
    if not ok or not box then
        o.state="Failed"
        o.owed=o.total
        return
    end
    pcall(function() return s:AddWorldInventoryItem(box,0.5,0.5,0) end)
    if not box:getWorldItem() then o.state="Blocked" return end
    o.state="Delivered"
    o.received=dateAfter(0)
end

-- Only invoked after a fresh diagnostic scan. Use the regular delivery path.
function O.retryDelivery(p,o)
    if not O.localGame() or p:isDead() or p:getModData().ZBayOrders.list[o.id]~=o
        or not D.pending(o) or o.lost or now()<o.due then return false end
    deliver(p,o)
    O.refreshPickups(p)
    if o.state=="Delivered" or o.state=="AwaitPickup" then O.notify(p,o) return true end
    return false
end

function O.process(p)
    if not O.localGame() or not p or p:isDead() then return end
    local b=p:getModData().ZBayOrders
    if type(b)~="table" or type(b.list)~="table" then return end
    for _,o in ipairs(b.list) do
        if type(o)=="table" then
            local previous=o.state
            local a=o.address
            if not o.received and type(a)=="table" and type(a.x)=="number" and type(a.y)=="number" and a.z==0 then
                if D.pending(o) and type(o.due)=="number" and now()>=o.due then deliver(p,o) end
                if o.state=="AwaitPickup" then D.receive(p,o) end
            end
            if o.state=="Failed" and type(o.items)=="table" then ZBayStock.restore(o) end
            if previous~=o.state then O.notify(p,o) end
            if type(o.owed)=="number" and o.owed>0 then ZBayBank.refund(p,o) end
        end
    end
    O.refreshPickups(p)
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
