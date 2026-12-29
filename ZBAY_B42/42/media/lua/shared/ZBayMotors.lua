require "ZBayEconomy"
require "ZBayMarket"
ZBayMotors={}
local D=ZBayMotors
local function option(k,d)
    local t=SandboxVars and SandboxVars.ZBay42
    if t and t[k]~=nil then return t[k] end
    return d
end

-- Nominal capacities from the B42.23 vehicle templates and matching trunk items.
local trunk={CarLights=55,CarNormal=55,CarLuxury=45,ModernCar=45,ModernCar02=45,
    CarRacecar=45,SmallCar=40,SmallCar02=40,CarStationWagon=55,OffRoad=40,
    PickUpTruck=85,PickUpTruckLights=85,PickUpVan=85,PickUpVanLights=150,
    StepVan=150,StepVanMail=150,SUV=85}
local function describe(s)
    local name=s:getName()
    local lower=string.lower(name)
    for _,bad in ipairs({"burnt","smashed","wreck","trailer"}) do
        if string.find(lower,bad,1,true) then return end
    end
    if s:getWheelCount()<4 or s:getPassengerCount()<1 or s:getEngineForce()<=0 or not s:getModel() then return end
    local ext=s:getExtents()
    local length,width=ext:z(),ext:x()
    if length<=0 or width<=0 or length>12 or width>5 then return end
    local kind=s:getMechanicType()
    if kind~=2 and kind~=3 then kind=1 end
    local id=s:getFullName()
    return {id=id,name=name,kind=kind,seats=s:getPassengerCount(),
        capacity=id=="Base."..name and trunk[name] or nil,
        rx=math.max(3,math.ceil((length+width*0.21)/2)),
        ry=math.max(2,math.ceil((width+length*0.21)/2))}
end

local cache
function D.catalog()
    if cache then return cache end
    local rows,byId={},{}
    local scripts=getScriptManager():getAllVehicleScripts()
    for i=0,scripts:size()-1 do
        local ok,r=pcall(describe,scripts:get(i))
        if ok and r and not byId[r.id] then
            byId[r.id]=r
            rows[#rows+1]=r
        end
    end
    table.sort(rows,function(x,y) return x.id<y.id end)
    cache={rows=rows,byId=byId}
    return cache
end

function D.price(r,used)
    local base=option("CarStandard",2500)
    if r.kind==2 then base=option("CarHeavy",4000)
    elseif r.kind==3 then base=option("CarSport",5500) end
    local rule=ZBayEconomy.data().cars[r.id]
    if rule and rule.price>0 then base=rule.price end
    return math.max(1,math.floor(base*(used and option("CarDiscountPrice",60) or 100)/100))
end

local function free(s,occupied)
    return s and s:getZ()==0 and s:isOutside() and s:isFree(occupied) and not s:getVehicleContainer()
end
local function location(a,r)
    if not a then return nil,"CarMarkHelp" end
    local cell=getCell()
    for x=a.x-r.rx,a.x+r.rx do
        for y=a.y-r.ry,a.y+r.ry do
            local s=cell:getGridSquare(x,y,0)
            if not s then return nil,"CarUnloaded" end
            if not free(s,true) then return nil,"CarBlocked" end
        end
    end
    return cell:getGridSquare(a.x,a.y,0)
end
local function account(p)
    if isServer() then
        local u=ZBayMarket.walletForDealer(p)
        u.motors=u.motors or {seq=0}
        return u.motors,u
    end
    local m=p:getModData()
    m.ZBayMotors=m.ZBayMotors or {seq=0}
    return m.ZBayMotors
end
local function configure(car,used)
    car:repair()
    if used then
        -- Keep the engine, body and fitted parts at the advertised wear level.
        for i=0,car:getPartCount()-1 do
            local part=car:getPartByIndex(i)
            if part and part:getCondition()>0 then
                part:setCondition(70)
                if isServer() then car:transmitPartCondition(part) end
            end
        end
        car:updatePartStats()
    end
    local tank=car:getPartById("GasTank")
    if tank then
        tank:setContainerContentAmount(tank:getContainerCapacity()*0.25)
        if isServer() then car:transmitPartModData(tank) end
    end
    return car:createVehicleKey()
end
local function purchase(p,a,b,wallet)
    local r=D.catalog().byId[a.id]
    local rule=ZBayEconomy.data().cars[a.id]
    if not r or (rule and rule.blocked) or type(a.used)~="boolean" then return "Unavailable" end
    local price=D.price(r,a.used)
    if a.price~=price then return "CarQuote" end
    local s,reason=location(b.spot,r)
    if not s then return reason end
    if wallet then
        if wallet.credit<price then return "Short" end
    elseif a.card then
        if not ZBayBank.hasCard(p) then return "NeedCard" end
        if ZBayBank.account(p).balance<price then return "Short" end
    elseif ZBayBank.cash(p)<price then return "Short" end
    local car=addVehicleDebug(r.id,IsoDirections.E,nil,s)
    if not car or not car:getSquare() then return "CarBlocked" end
    local ok,key=pcall(configure,car,a.used)
    if not ok or not key then
        car:permanentlyRemove()
        return "CarFailed"
    end
    local inv=p:getInventory()
    if not inv:AddItem(key) then
        car:permanentlyRemove()
        return "CarFailed"
    end
    local paid,err
    if wallet then
        wallet.credit=wallet.credit-price
        paid=true
    elseif a.card then
        paid,err=ZBayBank.carPay(p,price,b.seq)
    else paid,err=ZBayBank.take(p,price) end
    if not paid then
        inv:Remove(key)
        car:permanentlyRemove()
        return err or "CarFailed"
    end
    if wallet then
        b.owned=b.owned or {}
        b.owned[tostring(car:getKeyId())]=r.id
    end
    b.last={id=r.id,x=b.spot.x,y=b.spot.y,price=price,used=a.used}
    b.spot=nil
    if wallet then sendAddItemToContainer(inv,key) end
    return "CarDelivered"
end
-- In solo the world vehicle can be loaded before a network ID is assigned.
local function findVehicle(id,square)
    if id>=0 then
        local car=getVehicleById(id)
        if car then return car end
    end
    if square and not isServer() then return square:getVehicleContainer() end
end
local function selectKey(p,a,b,wallet)
    if type(a.vehicle)~="number" or a.vehicle<(wallet and 0 or -1) or a.vehicle>32767 or a.vehicle~=math.floor(a.vehicle) then return "KeyInvalid" end
    local car=not wallet and p:getNearVehicle() or findVehicle(a.vehicle)
    if car and car:getId()~=a.vehicle then return "KeyInvalid" end
    local s=car and car:getSquare()
    local here=p:getSquare()
    if not s or not here or s:getZ()~=here:getZ() or not D.catalog().byId[car:getScriptName()] then return "KeyInvalid" end
    local dx,dy=here:getX()-s:getX(),here:getY()-s:getY()
    if dx*dx+dy*dy>25 or car:getKeyId()<0 then return "KeyInvalid" end
    if wallet and (not b.owned or b.owned[tostring(car:getKeyId())]~=car:getScriptName()) then return "KeyOwner" end
    b.selected={vehicle=a.vehicle,key=car:getKeyId(),model=car:getScriptName(),x=s:getX(),y=s:getY()}
    b.seq=b.seq+1
    return "KeySelected"
end

local function duplicate(p,a,b,wallet)
    local ref=b.selected
    local price=option("CarKeyPrice",50)
    if not ref or a.seq~=b.seq or a.price~=price or a.vehicle~=ref.vehicle then return "KeyInvalid" end
    local car=findVehicle(ref.vehicle,getCell():getGridSquare(ref.x,ref.y,0))
    if not car or not car:getSquare() or car:getKeyId()~=ref.key or car:getScriptName()~=ref.model then return "KeyInvalid" end
    if wallet then
        if not b.owned or b.owned[tostring(ref.key)]~=ref.model then return "KeyOwner" end
        if wallet.credit<price then return "Short" end
    elseif a.card then
        if not ZBayBank.hasCard(p) then return "NeedCard" end
        if ZBayBank.account(p).balance<price then return "Short" end
    elseif ZBayBank.cash(p)<price then return "Short" end
    local inv=p:getInventory()
    local ok,key=pcall(function() return car:createVehicleKey() end)
    if not ok or not key or key:getKeyId()~=ref.key or not inv:AddItem(key) then return "CarFailed" end
    local paid,err
    if wallet then wallet.credit=wallet.credit-price paid=true
    elseif a.card then paid,err=ZBayBank.marketPay(p,price,b.seq,"KeyPayment")
    else paid,err=ZBayBank.take(p,price) end
    if not paid then inv:Remove(key) return err or "CarFailed" end
    b.selected=nil
    b.seq=b.seq+1
    if wallet then sendAddItemToContainer(inv,key) end
    return "KeyIssued"
end

function D.request(p,a)
    if isClient() or not p or p:isDead() or p:getVehicle() then return end
    local b,wallet=account(p)
    local msg
    if a.op=="selectKey" then msg=selectKey(p,a,b,wallet)
    elseif a.op=="duplicate" then msg=duplicate(p,a,b,wallet)
    elseif a.op=="mark" then
        local s=p:getSquare()
        if free(s,false) then
            b.spot={x=s:getX(),y=s:getY()}
            b.seq=b.seq+1
            msg="CarMarked"
        else msg="CarBlocked" end
    elseif a.op=="buy" then
        if b.seq~=a.seq then msg="CarQuote"
        else
            b.seq=b.seq+1
            msg=purchase(p,a,b,wallet)
        end
    end
    local v=b.selected
    return {msg=msg,seq=b.seq,spot=b.spot,last=b.last,keyPrice=option("CarKeyPrice",50),
        selected=v and {model=v.model,vehicle=v.vehicle,x=v.x,y=v.y} or nil,
        balance=wallet and wallet.credit or ZBayBank.account(p).balance}
end
