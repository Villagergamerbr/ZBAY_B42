-- World-owned overrides. Clients never write global ModData.
ZBayEconomy={}
local E=ZBayEconomy
local remote={revision=-1,items={},cars={}}
function E.option(k,d)
    local t=SandboxVars and SandboxVars.ZBay42
    if t and t[k]~=nil then return t[k] end
    return d
end
function E.data()
    if isClient() then return remote end
    local db=ModData.getOrCreate("ZBayEconomy42")
    if not db.version then
        db.version=1
        db.revision=0
        db.items={}
        db.cars={}
    end
    return db
end
function E.day()
    local g=getGameTime()
    return (g:getYear()*12+g:getMonth())*31+g:getDay()
end
function E.stamp()
    local variation=E.option("Variation",0)
    return E.data().revision.."/"..variation.."/"..(variation>0 and E.day() or 0)
        .."/"..E.option("ItemMin",1).."/"..E.option("ItemMax",100)
end
local prices={Food=5,Beverage=4,Water=3,Tool=24,Tools=24,Material=8,
    Medical=18,Clothing=12,Weapon=48,Ammo=9,Firearm=95,Literature=10,
    SkillBook=32,Electronics=35,Mechanics=45,Container=22,Junk=2}
local staples={["Base.Avocado"]=3,["Base.Pineapple"]=6,["Base.Nails"]=1,
    ["Base.NailsBox"]=85,["Base.Plank"]=5,["Base.Hammer"]=18,
    ["Base.Axe"]=65,["Base.Generator"]=100,["Base.Bandage"]=4}
function E.price(id,cat,db)
    local rule=(db or E.data()).items[id]
    local lo=E.option("ItemMin",1)
    local hi=math.max(lo,E.option("ItemMax",100))
    local n=rule and rule.price or 0
    if n==0 then
        if not cat then
            local s=getScriptManager():getItem(id)
            cat=s and s:getDisplayCategory()
        end
        n=staples[id] or prices[cat] or 12
        local spread=E.option("Variation",0)
        if spread>0 then
            local seed=E.day()
            for i=1,#id do seed=(seed*31+string.byte(id,i))%1000003 end
            n=math.floor(n*(100-spread+seed%(2*spread+1))/100+0.5)
        end
    end
    return math.min(hi,math.max(lo,n))
end
function E.sellable(id)
    local r=E.data().items[id]
    return not (r and r.noSale)
end
function E.canEdit(p)
    return E.option("EconomyEditor",false) and
        (not (isClient() or isServer()) or string.lower(p:getAccessLevel() or "")=="admin")
end
function E.validItem(s,id)
    return id and id~="" and s and s:getFullName()==id and not s:getObsolete()
        and not s:isHidden() and s:getModuleName()~="ZBY"
        and id~="Base.Money" and id~="Base.MoneyBundle"
end
local function apply(db,a)
    local t=db[a.group]
    if a.price==0 and not a.blocked and not a.noSale then t[a.id]=nil
    else t[a.id]={price=a.price,blocked=a.blocked,noSale=a.noSale} end
    if a.stock~=nil then
        db.stock=db.stock or {}
        if a.stock<0 then db.stock[a.id]=nil
        else db.stock[a.id]={left=a.stock,cap=a.capacity,period=a.period,sold=0} end
    end
    db.revision=db.revision+1
end
function E.save(p,a)
    if isClient() or not E.canEdit(p) then return false end
    local db=E.data()
    local id,n=a.id,a.price
    if db.version~=1 or a.revision~=db.revision or type(id)~="string" or #id>200
        or type(n)~="number" or n<0 or n>1000000 or n~=math.floor(n)
        or type(a.blocked)~="boolean" or type(a.noSale)~="boolean" then return false end
    if a.group=="cars" then
        if a.stock~=nil or a.noSale or not ZBayMotors.catalog().byId[id] then return false end
    elseif a.group=="items" then
        local item=getScriptManager():getItem(id)
        if not E.validItem(item,id) then return false end
        if a.stock~=nil then
            if type(a.stock)~="number" or a.stock~=math.floor(a.stock) or a.stock< -1 or a.stock>999
                or a.stockRev~=(db.stockRev or 0) or a.period~=ZBayStock.period(db) then return false end
            local cap=ZBayStock.capacity(id,item:getDisplayCategory())
            a.capacity=math.max(cap,a.stock)
        end
    else return false end
    apply(db,a)
    return true
end
local buffer
Events.OnGameStart.Add(function()
    remote={revision=-1,items={},cars={}}
    buffer=nil
end)
function E.receive(cmd,a)
    if cmd=="part" then
        if a.first then buffer={items={},cars={},stock={},revision=a.revision,
            stockRev=a.stockRev,seed=a.seed,startHour=a.startHour,saleDay=a.saleDay,deals=a.deals} end
        if not buffer or buffer.revision~=a.revision then return end
        for _,r in ipairs(a.rows) do buffer[r.group][r.id]=r.rule end
        if a.last then remote=buffer buffer=nil end
    elseif cmd=="stock" and remote.stockRev==a.stockRev then
        ZBayStock.commit(remote,a.changes)
    elseif cmd=="deals" then
        remote.saleDay=a.saleDay
        remote.deals=a.deals
    elseif cmd=="edit" and remote.revision==a.revision then
        apply(remote,a)
    end
end
