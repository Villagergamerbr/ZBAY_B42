require "ZBayEconomy"
ZBayStock={}
local S,E=ZBayStock,ZBayEconomy
local opt=E.option

-- Keep only changed lines in world data. Everything else derives from a saved
-- seed and elapsed restock periods, even after long absences.
local function hour() return getGameTime():getWorldAgeHours() end
local function interval() return opt("RestockHours",72) end
function S.period(db)
    return math.max(0,math.floor((hour()-(db.startHour or 0))/interval()))
end
local function hash(id,seed)
    local n=seed
    for i=1,#id do n=(n*131+string.byte(id,i))%1000003 end
    return (n*48271)%2147483647
end
local ratios={Food=100,Beverage=100,Water=100,Material=100,Junk=100,Ammo=80,
    Medical=45,Tool=40,Tools=40,ToolWeapon=40,Container=35,Mechanics=30,Electronics=25,
    Weapon=20,SkillBook=15,Firearm=10}
function S.capacity(id,cat)
    local low=opt("StockMin",1)
    local ratio=ratios[cat] or 60
    if string.find(id,"%.Generator$") or string.find(id,"%.Generator_") then ratio=4 end
    return math.max(low,math.floor(opt("StockMax",30)*ratio/100)),ratio<=20
end

function S.line(db,id,cat)
    local cap,rare=S.capacity(id,cat)
    local row=db.stock and db.stock[id]
    local left,sold,period
    if row then
        cap=row.cap or cap
        left,sold,period=math.min(cap,row.left),row.sold,row.period
    else
        local seed=hash(id,db.seed or 0)
        local low=opt("StockMin",1)
        left=seed%100<opt("StockEmpty",15) and 0 or low+math.floor(seed/100)%(cap-low+1)
        sold,period=0,0
    end
    local waves=math.max(0,S.period(db)-period)
    local added=waves*math.ceil(cap*opt("RestockPercent",50)/100)
    return math.min(cap,left+added),cap,math.max(0,sold-added),rare
end

local function enabled() return opt("LimitedStock",true) end
function S.quote(db,id,cat)
    local left,cap,sold,rare=S.line(db,id,cat)
    local base=E.price(id,cat,db)
    local rule=db.items[id]
    if not enabled() then left=999 sold=0 rare=false end
    if rule and rule.price>0 then return base,left,0,rare,0 end
    local demand=math.floor(opt("DemandMax",50)*math.min(cap,sold)/cap)
    local regular=math.min(math.max(opt("ItemMin",1),opt("ItemMax",100)),math.floor(base*(100+demand)/100+0.5))
    local discount=db.deals and db.deals[id] or 0
    local price=math.max(opt("ItemMin",1),math.ceil(regular*(100-discount)/100))
    if price>=regular then discount=0 end
    return price,left,discount,rare,demand,regular
end

-- The server chooses offers only once per calendar day. A sold-out deal
-- stays on the list instead of generating another discount.
function S.prepare(db)
    if isClient() then return false end
    if not db.seed then
        db.seed=ZombRand(1000000)
        db.startHour=hour()
        db.stock={}
    end
    local day=E.day()
    local config=opt("DailyOffers",10).."/"..opt("DiscountMax",35)
    if db.saleDay==day and db.offerConfig==config then return false end
    db.offerConfig=config
    db.saleDay=day
    db.deals={}
    local count,maximum=opt("DailyOffers",10),opt("DiscountMax",35)
    if count==0 or maximum==0 then return true end
    local scripts=getAllItems()
    local size=scripts:size()
    if size==0 then return true end
    local start=hash(tostring(day),db.seed)%size
    local step=math.max(1,math.floor(size*0.618))
    local function gcd(a,b)
        while b>0 do a,b=b,a%b end
        return a
    end
    while gcd(size,step)~=1 do step=step+1 end
    for i=0,size-1 do
        local item=scripts:get((start+i*step)%size)
        local id=item:getFullName()
        local rule=db.items[id]
        if E.validItem(item,id) and not db.deals[id] and not (rule and (rule.blocked or rule.price>0)) then
            local price,left=S.quote(db,id,item:getDisplayCategory())
            local floor=opt("ItemMin",1)
            local minimum=math.ceil(100/price)
            if left>0 and price>floor and minimum<=maximum then
                db.deals[id]=minimum+hash(id,db.seed+day)%(maximum-minimum+1)
                count=count-1
                if count==0 then break end
            end
        end
    end
    return true
end
function S.stamp()
    local db=E.data()
    return E.stamp().."/"..E.day().."/"..(db.saleDay or -1).."/"..S.period(db).."/"..(db.stockRev or 0)
end

function S.adjust(db,cart,returning)
    if not enabled() and not returning then return end
    local changes={}
    for id,n in pairs(cart) do
        local item=getScriptManager():getItem(id)
        local cat=item and item:getDisplayCategory()
        local left,cap,sold=S.line(db,id,cat)
        if not returning and n>left then return nil end
        local delta=returning and -n or n
        local old=db.stock[id]
        changes[id]={left=math.min(cap,left-delta),sold=math.max(0,sold+delta),
            period=S.period(db),cap=old and old.cap}
    end
    return changes
end
function S.commit(db,changes)
    if not changes then return end
    for id,row in pairs(changes) do db.stock[id]=row end
    db.stockRev=(db.stockRev or 0)+1
    S.latest={world=db,changes=changes,revision=db.stockRev}
end
function S.restore(order)
    if not order.stockTaken then return end
    local db=E.data()
    S.commit(db,S.adjust(db,order.items,true))
    order.stockTaken=nil
end
