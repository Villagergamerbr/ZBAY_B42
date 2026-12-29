require "ZBayEconomy"
require "ZBayPostOffices"
ZBayDelivery={}
local D=ZBayDelivery
local opt=ZBayEconomy.option
local function now() return getGameTime():getWorldAgeHours() end
function D.copy(a)
    if a then return {x=a.x,y=a.y,z=a.z,name=a.name,office=a.office} end
end
function D.distance(p,a)
    local s=p:getSquare()
    if not a or not s then return 0 end
    local dx,dy=s:getX()-a.x,s:getY()-a.y
    return math.sqrt(dx*dx+dy*dy)
end
function D.near(p,a)
    local s=p:getSquare()
    return s and not p:isDead() and not p:getVehicle() and s:getZ()==a.z and D.distance(p,a)<=opt("PickupRadius",4)
end
function D.branches(p)
    local list={}
    if opt("PostPickup",true) then
        for _,a in ipairs(ZBayPostOffices) do list[#list+1]=D.copy(a) end
        table.sort(list,function(a,b) return D.distance(p,a)<D.distance(p,b) end)
    end
    return list
end
local function coord(v) return type(v)=="number" and v>=0 and v<=100000 and v==math.floor(v) end
function D.destination(a)
    if type(a)~="table" then return nil,"MarkHelp" end
    if a.office then
        if opt("PostPickup",true) then
            for _,branch in ipairs(ZBayPostOffices) do
                if branch.office==a.office then return D.copy(branch) end
            end
        end
        return nil,"NoBranch"
    end
    if not coord(a.x) or not coord(a.y) or a.z~=0 then return nil,"Blocked" end
    if a.name and (type(a.name)~="string" or #a.name>120 or string.find(a.name,"[%c]")) then return nil,"Blocked" end
    return {x=a.x,y=a.y,z=0,name=a.name}
end
function D.valid(s)
    return s and s:getZ()==0 and s:isOutside() and s:isFree(false) and not s:getVehicleContainer()
end
function D.weight(cart)
    local total=0
    for id,n in pairs(cart) do
        local script=getScriptManager():getItem(id)
        if script then total=total+script:getActualWeight()*n end
    end
    return math.floor(total*100+0.5)/100
end
function D.mode(m)
    if m==true or m=="Fast" then return "Fast" end
    if m=="EconomyShip" then return "EconomyShip" end
    return "Normal"
end
function D.quote(p,a,m,weight)
    local km=D.distance(p,a)/1000
    if a and a.office then return opt("PickupHours",24),0,km end
    local extra=opt("FeeKm",2)*km+opt("FeeKg",1)*weight
    local normal=opt("NormalFee",0)+extra
    if D.mode(m)=="EconomyShip" then return opt("EconomyHours",48),math.floor(normal/2+0.5),km end
    if D.mode(m)=="Fast" then return opt("ExpressHours",1),math.floor(opt("ExpressFee",50)+extra+0.5),km end
    return opt("NormalHours",24),math.floor(normal+0.5),km
end
function D.dateAfter(hours)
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
-- A generator ships alone. Recompute on the server and at delivery, never trust a client limit.
local generators={
    ["Base.Generator"]=true, ["Base.Generator_Yellow"]=true,
    ["Base.Generator_Blue"]=true, ["Base.Generator_Old"]=true
}
function D.parcelLimit(items)
    local generator,lines=false,0
    for id,n in pairs(items) do
        lines=lines+1
        if generators[id] then
            if n~=1 then return 20,"GeneratorAlone" end
            generator=true
        end
    end
    if not generator then return 20 end
    if lines>1 then return 20,"GeneratorAlone" end
    return 40
end

function D.pack(order)
    local limit,err=D.parcelLimit(order.items)
    if err then return nil,err end
    local large=limit==40 and not order.stone
    -- B42 treats any full type containing ".Generator" as a placed IsoGenerator.
    local box = instanceItem(large and "ZBY.FreightCrate" or "Base.Parcel_ExtraLarge")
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
            if id=="Base.CreditCard" or id=="Base.CreditCard_Stolen" then item:getModData().ZBayStoreCard=true end
            weight = weight + item:getActualWeight()
            if weight > limit+0.0001 then return nil,"Heavy" end
            if not bag:AddItem(item) then return nil,"Unavailable" end
        end
    end
    return box
end


function D.new(p,id,a,m,cart,subtotal)
    local dest,err=D.destination(a)
    if not dest then return nil,err end
    if not dest.office then
        local square=getCell():getGridSquare(dest.x,dest.y,dest.z)
        if square and not D.valid(square) then return nil,"Blocked" end
    end
    local weight=D.weight(cart)
    local hours,fee,km=D.quote(p,dest,m,weight)
    local order={id=id,items={},qty=0,weight=weight,km=km,mode=dest.office and "Pickup" or D.mode(m),
        total=subtotal+fee,fee=fee,fast=D.mode(m)=="Fast",address=dest,placed=D.dateAfter(0),
        due=now()+hours,dispatch=now()+hours/2,eta=D.dateAfter(hours),state="Preparing",refund=opt("Refund",true)}
    for key,n in pairs(cart) do order.items[key]=n order.qty=order.qty+n end
    return order
end
local function roll(k)
    local risk=opt(k,0)
    return risk>0 and ZombRand(100)<risk
end
function D.schedule(o)
    if roll("DelayChance") then
        o.delay=1+ZombRand(opt("DelayHours",12))
        o.originalDue=o.due
        o.due=o.due+o.delay
        o.eta=D.dateAfter(o.due-now())
    end
    o.lost=roll("LossChance")
    o.lossRefund=opt("LossRefund",true)
    o.stone=not o.lost and roll("DeliveryStoneChance")
end
function D.state(o)
    if o.state=="Preparing" or o.state=="Transit" then
        if o.originalDue and now()>=o.originalDue and now()<o.due then return "Delayed" end
        if now()>=o.dispatch then return "Transit" end
    end
    return o.state
end
function D.pending(o)
    return o.state=="Preparing" or o.state=="Transit" or o.state=="Waiting" or o.state=="Blocked"
end
function D.arrive(o)
    if o.lost then
        o.state="Lost"
        o.owed=o.lossRefund and o.total or 0
    elseif o.address.office then o.state="AwaitPickup"
    else return false end
    return true
end
function D.receive(p,o)
    if o.state~="AwaitPickup" or not D.near(p,o.address) then return false end
    local ok,box=pcall(D.pack,o)
    if not ok or not box then o.state="Failed" o.owed=o.total return false end
    local inv=p:getInventory()
    if not inv:AddItem(box) then return false end
    o.state="Delivered"
    o.received=D.dateAfter(0)
    if isServer() then sendAddItemToContainer(inv,box) end
    return true
end
