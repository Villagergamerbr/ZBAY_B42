-- Solo ledger. Only plain data is saved. Only recovered cards carry their own ledger.
ZBayBank = {}
local B = ZBayBank
local NOTE, PACK, CARD = "Base.Money", "Base.MoneyBundle", "Base.CreditCard"
local function enabled(p)
    return not isClient() and not isServer() and p and not p:isDead()
end

function B.option(k,default)
    local t=SandboxVars and SandboxVars.ZBay42
    if t and t[k]~=nil then return t[k] end
    return default
end

local function valid(n)
    return type(n)=="number" and n>0 and n<=1000000000 and math.floor(n)==n
end

local function record(a,kind,delta,order)
    a.balance=a.balance+delta
    local t=getGameTime()
    local h=math.floor(t:getTimeOfDay()*60)
    local function pad(n) return n<10 and "0"..n or tostring(n) end
    local stamp=pad(t:getDay()+1).."/"..pad(t:getMonth()+1).."/"..t:getYear().." "..pad(math.floor(h/60))..":"..pad(h%60)
    table.insert(a.entries,1,{kind=kind,delta=delta,order=order,balance=a.balance,stamp=stamp})
    local limit=B.option("StatementSize",100)
    while #a.entries>limit do table.remove(a.entries) end
end

function B.account(p)
    if not enabled(p) then return nil end
    local data=p:getModData()
    if not data.ZBayBank then
        data.ZBayBank={balance=0,entries={}}
        record(data.ZBayBank,"Opening",B.option("OpeningBalance",0))
    end
    if SpiffosJackpot then SpiffosJackpot.reconcile(p,data.ZBayBank) end
    return data.ZBayBank
end

function B.cash(p)
    local inv=p:getInventory()
    return inv:getItemCountRecurse(NOTE)+100*inv:getItemCountRecurse(PACK)
end

function B.hasCard(p)
    local a=B.account(p)
    if not a or not a.card then return false end
    local cards=p:getInventory():getAllTypeRecurse(CARD)
    for i=0,cards:size()-1 do
        local card=cards:get(i)
        if card:getID()==a.card and card:getModData().ZBayIssued==a.serial then return true end
    end
    return false
end

function B.issue(p)
    local a=B.account(p)
    if not a then return false,"Solo" end
    if B.hasCard(p) then return false,"CardPresent" end
    local card=instanceItem(CARD)
    if not card then return false,"CashError" end
    local serial=(a.serial or 0)+1
    card:setName("Knox Bank #"..serial)
    card:getModData().ZBayIssued=serial
    if not p:getInventory():AddItem(card) then return false,"CashError" end
    a.card=card:getID()
    a.serial=serial
    record(a,"Issued",0)
    return true,"Issued"
end

-- Withdrawals and refunds create at most 99 loose notes plus full bundles.
function B.give(p,n)
    if not enabled(p) or not valid(n) then return false end
    local inv=p:getInventory()
    local made={}
    local packs=math.floor(n/100)
    for i=1,packs+n%100 do
        local item=inv:AddItem(i<=packs and PACK or NOTE)
        if not item then
            for _,v in ipairs(made) do inv:Remove(v) end
            return false
        end
        made[#made+1]=item
    end
    return true
end

-- Collect by source container before mutating any inventory. Keep exact objects for rollback.
local function collect(list,n,id,removed)
    if n==0 then return true end
    local byOwner={}
    for i=0,n-1 do
        local item=list:get(i)
        local inv=item:getContainer()
        if not inv or item:getFullType()~=id then return false end
        local group=byOwner[inv] or {}
        group[#group+1]=item
        byOwner[inv]=group
    end
    for inv,group in pairs(byOwner) do
        if #group>=32 and inv.RemoveAll then
            local batch=inv:RemoveAll(id,#group)
            removed[#removed+1]={source=inv,batch=batch}
            if batch:size()~=#group then return false end
        else
            for _,item in ipairs(group) do
                inv:Remove(item)
                if item:getContainer() then return false end
                removed[#removed+1]={source=inv,item=item}
            end
        end
    end
    return true
end

function B.take(p,n)
    if not enabled(p) or not valid(n) then return false,"InvalidAmount" end
    local inv=p:getInventory()
    local bundles=inv:getAllTypeRecurse(PACK)
    local count=math.min(math.floor(n/100),bundles:size())
    local loose=n-count*100
    local notes,change=nil,0
    if loose>0 then
        notes=inv:getAllTypeRecurse(NOTE)
        if notes:size()<loose then
            if bundles:size()<=count then return false,"Short" end
            count=count+1
            change=100-loose
            loose=0
        end
    end
    local removed={}
    if collect(bundles,count,PACK,removed) and collect(notes,loose,NOTE,removed)
        and (change==0 or B.give(p,change)) then return true end
    for _,v in ipairs(removed) do
        if v.batch then
            for i=0,v.batch:size()-1 do v.source:AddItem(v.batch:get(i)) end
        else v.source:AddItem(v.item) end
    end
    return false,"CashError"
end

-- Issued cards (even revoked ones) and store stock cannot become loot.
local cardTypes={CARD,"Base.CreditCard_Stolen"}
local function initialFunds()
    if ZombRand(100)>=B.option("LootCardFunded",20) then return 0 end
    local cap=B.option("LootCardMax",500)
    local threshold=math.min(cap,B.option("LootCardCommon",150))
    if cap>threshold and ZombRand(100)<B.option("LootCardRare",5) then
        return threshold+1+ZombRand(cap-threshold)
    end
    return 1+ZombRand(threshold)
end

local function recover(card)
    local data=card:getModData()
    if data.ZBayIssued or data.ZBayStoreCard then return nil end
    if not data.ZBayRecovered then
        local a={balance=0,entries={}}
        record(a,"Opening",initialFunds())
        data.ZBayRecovered=a
    end
    return data.ZBayRecovered
end

function B.markStoreCard(item)
    local id=item:getFullType()
    if id==CARD or id=="Base.CreditCard_Stolen" then
        item:getModData().ZBayStoreCard=true
    end
end

Events.OnZombieDead.Add(function(z)
    if isClient() or isServer() or not B.option("LootCards",true) then return end
    local inv=z:getInventory()
    if not inv then return end
    for _,id in ipairs(cardTypes) do
        local list=inv:getAllTypeRecurse(id)
        for i=0,list:size()-1 do
            recover(list:get(i))
        end
    end
end)

function B.foundCards(p,atATM)
    local cards={}
    if not enabled(p) or not B.option("LootCards",true) then return cards end
    for _,id in ipairs(cardTypes) do
        local list=p:getInventory():getAllTypeRecurse(id)
        for i=0,list:size()-1 do
            local card=list:get(i)
            local data=card:getModData()
            -- Some cards appear after the death callback, e.g. newly opened wallets.
            if atATM then recover(card) end
            if not data.ZBayIssued and not data.ZBayStoreCard and data.ZBayRecovered then
                cards[#cards+1]=card
            end
        end
    end
    return cards
end

function B.move(p,n,withdraw,atm,found)
    if not enabled(p) then return false,"Solo" end
    local a
    if found then
        if not atm then return false,"VisitATM" end
        for _,card in ipairs(B.foundCards(p)) do
            if card==found then a=card:getModData().ZBayRecovered break end
        end
        if not a then return false,"LootCardMissing" end
    else a=B.account(p) end
    if not atm and B.option("ATMOnly",false) then return false,"VisitATM" end
    if not valid(n) then return false,"InvalidAmount" end
    if n>B.option("BankLimit",10000) then return false,"LimitExceeded" end
    if withdraw then
        if not found and not B.hasCard(p) then return false,"NeedCard" end
        if a.balance<n then return false,"Short" end
        if not B.give(p,n) then return false,"CashError" end
        record(a,"Withdraw",-n)
    else
        local ok,err=B.take(p,n)
        if not ok then return false,err end
        record(a,"Deposit",n)
    end
    return true,"Success"
end

function B.pay(p,n,id)
    local a=B.account(p)
    if not a then return false,"Solo" end
    if not valid(n) then return false,"InvalidAmount" end
    if not B.hasCard(p) then return false,"NeedCard" end
    if a.balance<n then return false,"Short" end
    record(a,"Purchase",-n,id)
    return true
end

function B.refund(p,o)
    if not enabled(p) or not valid(o.owed) then return end
    if o.card then record(B.account(p),"Reversal",o.owed,o.id)
    elseif not B.give(p,o.owed) then return end
    o.owed=0
end

function B.marketPay(p,n,id,kind)
    local a=B.account(p)
    if not a then return false,"Solo" end
    if not valid(n) then return false,"InvalidAmount" end
    if not B.hasCard(p) then return false,"NeedCard" end
    if a.balance<n then return false,"Short" end
    record(a,kind or "Bought",-n,id)
    return true
end

function B.marketCredit(p,n,id,kind)
    local a=B.account(p)
    if not a or not valid(n) then return false end
    record(a,kind,n,id)
    return true
end

function B.carPay(p,n,id)
    return B.marketPay(p,n,id,"CarPayment")
end

function B.jackpotEntry(p,delta,kind,id)
    record(B.account(p),kind,delta,id)
end
