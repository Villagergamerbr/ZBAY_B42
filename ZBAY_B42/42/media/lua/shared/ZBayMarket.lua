require "ZBayEconomy"
local E=ZBayEconomy
-- Market rules shared for solo and server execution. No world items or player objects in saved state.
ZBayMarket = {}
local M=ZBayMarket
local seeds={"Nails","Rope","Saw","Screws","ScrapMetal","Needle","Sheet","Paperclip","SmallSheetMetal","BarbedWire"}
local function opt(k,d)
    local t=SandboxVars and SandboxVars.ZBay42
    if t and t[k]~=nil then return t[k] end
    return d
end
local function number(n,limit)
    return type(n)=="number" and n>=1 and n<=limit and n==math.floor(n)
end
local function clock() return getGameTime():getWorldAgeHours() end
local function bots() return opt("Bots",true) and (not isServer() or opt("MPBots",false)) end
local function account(db,key)
    db.people=db.people or {}
    local u=db.people[key]
    if not u then u={history={},credit=0,seq=0} db.people[key]=u end
    return u
end
local function history(u,l,kind,value)
    table.insert(u.history,1,{id=l.id,item=l.item,n=l.n,price=value,kind=kind,time=math.floor(clock())})
    if #u.history>60 then table.remove(u.history) end
end
local function net(l,price)
    return price-math.floor(price*l.fee/100)
end
local function value(row)
    return math.max(1,math.floor(E.price(row.item)*row.hp/row.max*row.n))
end
local function instant(row)
    return math.max(1,math.floor(value(row)*opt("Resale",40)/100))
end
local function eligible(item)
    -- Only plain material/tool definitions are fungible. Refuse equipment and custom state.
    local cat=item:getScriptItem():getDisplayCategory()
    return (cat=="Material" or cat=="Tool") and item:getCategory()=="Item"
        and not item:isFavorite() and not item:isEquipped() and not item:isCustomName()
        and not item:isCustomWeight() and not item:isCustomColor() and not item:hasModData()
        and not item:isFluidContainer() and not item:IsDrainable() and not item:IsWeapon()
        and not item:isWet() and not item:haveExtraItems() and not item:isInfected()
        and not item:isBloody() and not item:isBroken() and item:getUses()==1
        and item:getConditionMax()>0 and item:getActualWeight()<=20
end
local function stock(p)
    local list=p:getInventory():getItems()
    local rows,groups={},{}
    for i=0,list:size()-1 do
        local v=list:get(i)
        if eligible(v) and E.sellable(v:getFullType()) then
            local id=v:getFullType()
            local key=id.."/"..v:getCondition().."/"..v:getConditionMax()
            local r=groups[key]
            if not r then
                r={item=id,hp=v:getCondition(),max=v:getConditionMax(),key=key,n=0,refs={}}
                groups[key]=r
                rows[#rows+1]=r
            end
            r.n=r.n+1
            r.refs[r.n]=v
        end
    end
    return rows,groups
end
local function sync(inv,v,add)
    if isServer() then
        if add then sendAddItemToContainer(inv,v) else sendRemoveItemFromContainer(inv,v) end
    end
end
local function reserve(p,r,n)
    local inv=p:getInventory()
    local weight=0
    for i=1,n do weight=weight+r.refs[i]:getActualWeight() end
    if weight>20.0001 then return false end
    for i=1,n do
        local v=r.refs[i]
        inv:Remove(v)
        if v:getContainer() then
            for j=1,i-1 do inv:AddItem(r.refs[j]) end
            return false
        end
    end
    for i=1,n do sync(inv,r.refs[i],false) end
    return true
end
local function issue(db,l)
    db.serial=(db.serial or 0)+1
    l.id=db.serial
    l.expires=clock()+24*opt("MarketDays",7)
    l.fee=opt("MarketFee",5)
    db.ads[l.id]=l
end
local function settle(db,l,price)
    local u=account(db,l.owner)
    local earned=net(l,price)
    u.credit=u.credit+earned
    history(u,l,"Sold",earned)
    db.ads[l.id]=nil
end
local function update(db)
    db.ads=db.ads or {}
    local time=clock()
    local day=math.floor(time/24)
    local stamp=E.stamp()
    local remove,sales={},{}
    for id,l in pairs(db.ads) do
        if l.bot and (not bots() or l.day~=day) then
            remove[#remove+1]=id
        elseif not E.sellable(l.item) then
            l.offer=nil
            if not l.bot then l.expired=true end
        elseif l.bot and db.priceStamp~=stamp then
            l.price=math.min(opt("MarketPrice",100000),math.max(1,math.floor(value(l)*0.85)))
        elseif not l.bot and not l.expired then
            if bots() and l.review and time>=l.review and l.review<l.expires then
                local bid=math.max(1,math.floor(value(l)*(45+(l.id*13+day*7)%36)/100))
                l.review=nil
                if bid>=l.price then
                    sales[#sales+1]=l
                else l.offer=bid end
            end
            if db.ads[id] and time>=l.expires then l.expired=true l.offer=nil end
        end
    end
    for _,l in ipairs(sales) do settle(db,l,l.price) end
    for _,id in ipairs(remove) do db.ads[id]=nil end
    db.priceStamp=stamp
    if bots() and db.day~=day then
        db.day=day
        for i=1,5 do
            local id="Base."..seeds[(day*3+i-1)%#seeds+1]
            local item=instanceItem(id)
            if item and item:getConditionMax()>0 then
                local max=item:getConditionMax()
                local l={owner="",bot=true,day=day,item=id,n=1,max=max,hp=math.max(1,math.floor(max*(55+(day+i*7)%46)/100))}
                l.price=math.min(opt("MarketPrice",100000),math.max(1,math.floor(value(l)*0.85)))
                issue(db,l)
                l.expires=(day+1)*24
            end
        end
    end
end

local function parcel(l)
    local box=instanceItem("Base.Parcel_ExtraLarge")
    if not box then return end
    box:setName("FleaNet #"..l.id)
    local weight=0
    for i=1,l.n do
        local item=instanceItem(l.item)
        if not item or item:getFullType()~=l.item or item:getConditionMax()~=l.max then return end
        item:setCondition(l.hp)
        weight=weight+item:getActualWeight()
        if weight>20.0001 or not box:getInventory():AddItem(item) then return end
    end
    return box
end

-- Server holds MP sale proceeds even while the seller is offline.
local function wallet(p,u,withdraw)
    local inv=p:getInventory()
    if withdraw then
        local n=math.min(u.credit,10000)
        if n<1 then return "Short" end
        local packs=math.floor(n/100)
        for i=1,packs+n%100 do
            local big=i<=packs
            local v=inv:AddItem(big and "Base.MoneyBundle" or "Base.Money")
            if not v then return "CashError" end
            u.credit=u.credit-(big and 100 or 1)
            sync(inv,v,true)
        end
    else
        local list=inv:getItems()
        local moved=0
        for i=list:size()-1,0,-1 do
            local v=list:get(i)
            local id=v:getFullType()
            local n=id=="Base.MoneyBundle" and 100 or (id=="Base.Money" and 1 or 0)
            if n>0 and not v:isFavorite() and moved+n<=10000 then
                inv:Remove(v)
                if not v:getContainer() then
                    moved=moved+n
                    u.credit=u.credit+n
                    sync(inv,v,false)
                end
            end
        end
        if moved==0 then return "Short" end
    end
    return "Success"
end
local function execute(db,p,key,u,a)
    local op=a.op
    if isServer() and (op=="fund" or op=="cashout") then return wallet(p,u,op=="cashout") end
    if op=="list" or op=="instant" then
        local count=0
        for _,v in pairs(db.ads) do if v.owner==key then count=count+1 end end
        if op=="list" and count>=opt("MarketSlots",20) then return "Slots" end
        local _,groups=stock(p)
        local r=groups[a.key]
        if not r or not number(a.n,math.min(r.n,100)) then return "InvalidAmount" end
        local l={item=r.item,n=a.n,hp=r.hp,max=r.max,owner=key}
        if op=="instant" then
            if not bots() or not opt("Instant",true) then return "Disabled" end
            l.price=instant(l)
            if a.quote~=net({fee=opt("MarketFee",5)},l.price) then return "Gone" end
        else l.price=a.price end
        if not number(l.price,opt("MarketPrice",100000)) then return "InvalidAmount" end
        local sample=instanceItem(l.item)
        if not sample or sample:getFullType()~=l.item or sample:getConditionMax()~=l.max then return "Unavailable" end
        if not reserve(p,r,l.n) then return "Heavy" end
        issue(db,l)
        if op=="instant" then settle(db,l,l.price) return "Sold" end
        l.review=clock()+1+l.id%10
        return "Listed"
    end
    local l=db.ads[a.id]
    if not l then return "Gone" end
    if op=="buy" then
        if not E.sellable(l.item) or l.price~=a.price or l.expired or l.owner==key then return "Gone" end
        local box=parcel(l)
        if not box then return "Unavailable" end
        if isServer() then
            if u.credit<l.price then return "Short" end
        else
            local ok,err=ZBayBank.marketPay(p,l.price,l.id)
            if not ok then return err end
        end
        local inv=p:getInventory()
        if not inv:AddItem(box) then
            if not isServer() then ZBayBank.marketCredit(p,l.price,l.id,"Reversal") end
            return "CashError"
        end
        if isServer() then u.credit=u.credit-l.price end
        if l.bot then db.ads[l.id]=nil else settle(db,l,l.price) end
        history(u,l,"Bought",l.price)
        sync(inv,box,true)
        return "Bought"
    end
    if l.owner~=key then return "Gone" end
    if op=="cancel" then
        local box=parcel(l)
        if not box or not p:getInventory():AddItem(box) then return "Unavailable" end
        db.ads[l.id]=nil
        history(u,l,"Returned",0)
        sync(p:getInventory(),box,true)
        return "Returned"
    end
    if l.expired then return "Gone" end
    if op=="accept" and l.offer and a.price==l.offer and bots() then settle(db,l,l.offer) return "Sold" end
    if op=="counter" and number(a.price,opt("MarketPrice",100000)) then
        l.price=a.price
        l.offer=nil
        l.review=clock()+2
        return "Listed"
    end
    return "Gone"
end

local function collectCredit(p,u)
    if not isServer() and u.credit>0 and ZBayBank.marketCredit(p,u.credit,nil,"Sold") then
        u.credit=0
    end
end
function M.soloTick(p)
    if isServer() or isClient() or not p or p:isDead() then return end
    local db=p:getModData().ZBayMarket
    if db and opt("MarketEnabled",true) then
        update(db)
        collectCredit(p,account(db,"solo"))
    end
end

function M.request(p,a)
    if isClient() or not p or p:isDead() or type(a)~="table" then return end
    local enabled=opt("MarketEnabled",true)
    local key,db
    if isServer() then
        key=p:getUsername()
        if not key or key=="" then return end
        db=ModData.getOrCreate("ZBayMarket42")
    else
        key="solo"
        local d=p:getModData()
        d.ZBayMarket=d.ZBayMarket or {}
        db=d.ZBayMarket
    end
    if enabled then update(db) else db.ads=db.ads or {} end
    local u=account(db,key)
    if isServer() and SpiffosJackpot then SpiffosJackpot.reconcile(p,u) end
    local msg
    if not enabled and a.op~="cancel" and a.op~="cashout" then msg="Disabled"
    elseif a.op~="view" then
        if a.seq~=u.seq then msg="Gone"
        else
            u.seq=u.seq+1
            msg=execute(db,p,key,u,a)
        end
    end
    collectCredit(p,u)
    local rows={}
    if not enabled and a.tab~="mine" and a.tab~="history" then rows={}
    elseif a.tab=="sell" then
        rows=stock(p)
        for _,r in ipairs(rows) do r.refs=nil end
    elseif a.tab=="history" then rows=u.history
    else
        local mine=a.tab=="mine"
        for _,l in pairs(db.ads) do
            if (mine and l.owner==key) or (not mine and E.sellable(l.item) and l.owner~=key and not l.expired) then
                rows[#rows+1]={item=l.item,id=l.id,n=l.n,price=l.price,hp=l.hp,max=l.max,
                    hours=math.max(0,math.ceil(l.expires-clock())),expired=l.expired,
                    offer=mine and l.offer or nil,fee=l.fee}
            end
        end
        table.sort(rows,function(x,y) return x.id>y.id end)
    end
    local pages=math.max(1,math.ceil(#rows/5))
    local page=number(a.page,100000) and math.min(a.page,pages) or 1
    local result={seq=u.seq,rows={},page=page,pages=pages,msg=msg,instant=bots() and opt("Instant",true),
        fee=opt("MarketFee",5),cap=opt("MarketPrice",100000),
        balance=isServer() and u.credit or ZBayBank.account(p).balance}
    for i=(page-1)*5+1,math.min(page*5,#rows) do result.rows[#result.rows+1]=rows[i] end
    return result
end
function M.quote(row,n,fee)
    local price=instant({item=row.item,hp=row.hp,max=row.max,n=n})
    return net({fee=fee},price)
end

function M.walletForDealer(p)
    if not isServer() then return end
    local u=account(ModData.getOrCreate("ZBayMarket42"),p:getUsername())
    if SpiffosJackpot then SpiffosJackpot.reconcile(p,u) end
    return u
end
