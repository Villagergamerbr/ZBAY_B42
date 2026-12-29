require "ZBayDelivery"
local D=ZBayDelivery
require "ZBayStock"
require "SpiffosJackpot"
require "ZBayMotors"
require "ZBayMarket"
if not isServer() then return end
local function nearComputer(p,a)
    local here=p:getSquare()
    if not here or p:isDead() or p:getVehicle() or type(a.x)~="number" or type(a.y)~="number"
        or here:getZ()~=a.z or math.abs(here:getX()-a.x)>1 or math.abs(here:getY()-a.y)>1
        or a.x~=math.floor(a.x) or a.y~=math.floor(a.y) then return false end
    local s=getCell():getGridSquare(a.x,a.y,a.z)
    if not s or (here~=s and not here:canReachTo(s)) then return false end
    if not (s:haveElectricity() or (s:hasGridPower() and not s:isOutside())) then return false end
    local objects=s:getObjects()
    for i=0,objects:size()-1 do
        local obj=objects:get(i)
        local sprite=obj:getSprite()
        local name=sprite and sprite:getName()
        if name and string.find(name,"^appliances_com_01_7[2-9]$") then return true end
    end
    return false
end
local E=ZBayEconomy
local S=ZBayStock
local function prepareStock()
    local db=E.data()
    if S.prepare(db) then
        sendServerCommand("ZBayEconomy","deals",{saleDay=db.saleDay,deals=db.deals})
    end
    return db
end
local function snapshot(p)
    local db=E.data()
    local part={first=true,rows={},revision=db.revision,seed=db.seed,startHour=db.startHour,
        saleDay=db.saleDay,deals=db.deals,stockRev=db.stockRev or 0}
    for _,group in ipairs({"items","cars","stock"}) do
        for id,rule in pairs(db[group]) do
            table.insert(part.rows,{group=group,id=id,rule=rule})
            if #part.rows==32 then
                sendServerCommand(p,"ZBayEconomy","part",part)
                part={rows={},revision=db.revision}
            end
        end
    end
    part.last=true
    sendServerCommand(p,"ZBayEconomy","part",part)
end
local function restore(o)
    if not o.stockTaken then return end
    local db=E.data()
    local revision=db.stockRev or 0
    S.restore(o)
    local changes={}
    for id in pairs(o.items) do changes[id]=db.stock[id] end
    sendServerCommand("ZBayEconomy","stock",{stockRev=revision,changes=changes})
end

local function visible(o)
    -- Keep the outcome private until arrival.
    local r={}
    for k,v in pairs(o) do
        if k~="lost" and k~="stone" and k~="stockTaken" then r[k]=v end
    end
    if o.state=="Delivered" then r.stone=o.stone end
    return r
end
local function advanceOrders(p,w)
    if not w.orders or p:isDead() then return end
    local now=getGameTime():getWorldAgeHours()
    for _,o in ipairs(w.orders) do
        local previous=o.state
        if D.pending(o) and now>=o.due and not D.arrive(o) then
            local a=o.address
            local square=getCell():getGridSquare(a.x,a.y,a.z)
            if not square then o.state="Waiting"
            elseif not D.valid(square) then o.state="Blocked"
            else o.state="AwaitPickup" end
        end
        if o.state=="AwaitPickup" and D.near(p,o.address) then
            local a=o.address
            if a.office or D.valid(getCell():getGridSquare(a.x,a.y,a.z)) then D.receive(p,o)
            else o.state="Blocked" end
        end
        if o.state=="Failed" then restore(o) end
        if o.owed and o.owed>0 then w.credit=w.credit+o.owed o.owed=0 end
        if previous~=o.state then
            sendServerCommand(p,"ZBayStock","arrival",{player=p:getOnlineID(),order=visible(o),balance=w.credit})
        end
    end
end
Events.EveryTenMinutes.Add(function()
    local people=ModData.getOrCreate("ZBayMarket42").people
    if not people then return end
    local players=getOnlinePlayers()
    for i=0,players:size()-1 do
        local p=players:get(i)
        local w=people[p:getUsername()]
        if w then advanceOrders(p,w) end
    end
end)
local function changeOrder(w,a)
    for _,o in ipairs(w.orders or {}) do
        if a.orderId==o.id then
            if a.op=="cancel" and D.state(o)=="Preparing" then
                o.state="Cancelled"
                if o.refund then w.credit=w.credit+o.total end
                o.owed=0
                restore(o)
                return "Cancelled"
            elseif a.op=="redirect" and (o.state=="Blocked" or o.state=="Waiting") then
                local dest=D.destination(a.address)
                if not dest or dest.office then return "Blocked" end
                o.address=dest
                o.state="Transit"
                return "Transit"
            end
        end
    end
    return "Unavailable"
end
-- One command owns stock validation, payment and parcel creation. Never
-- accept a price, account, delivery target or item object from a client.
local function buy(p,a,wallet,db)
    if a.seq~=(wallet.shopSeq or 0) or a.stamp~=S.stamp() or type(a.cart)~="table" then return "Reprice" end
    local total,units,lines,bytes=0,0,0,0
    for id,n in pairs(a.cart) do
        lines=lines+1
        if lines>40 or type(id)~="string" or #id>200 or type(n)~="number"
            or n~=math.floor(n) or n<1 or n>999 or units+n>999 then return "InvalidAmount" end
        bytes=bytes+#id
        if bytes>2000 then return "InvalidAmount" end
        local item=getScriptManager():getItem(id)
        if not E.validItem(item,id) or (db.items[id] and db.items[id].blocked) then return "Unavailable" end
        local price,left=S.quote(db,id,item:getDisplayCategory())
        if n>left then return "StockChanged" end
        total=total+price*n
        units=units+n
    end
    if units==0 or total~=a.total then return "Reprice" end
    local scheduled=E.option("MPShipping",true)
    local o,remove
    if scheduled then
        if a.mode~="Normal" and a.mode~="Fast" and a.mode~="EconomyShip" then return "InvalidAmount" end
        local why
        o,why=D.new(p,a.seq+1,a.address,a.mode,a.cart,total)
        if not o then return why end
        if o.fee~=a.fee then return "Reprice" end
        total=o.total
        wallet.orders=wallet.orders or {}
        if #wallet.orders>=15 then
            for i,v in ipairs(wallet.orders) do
                if not D.pending(v) and v.state~="AwaitPickup" then remove=i break end
            end
            if not remove then return "OrderFull" end
        end
    end
    if wallet.credit<total then return "Short" end
    local changes=S.adjust(db,a.cart,false)
    if E.option("LimitedStock",true) and not changes then return "StockChanged" end
    local ok,box,reason=pcall(D.pack,o or {id=a.seq+1,items=a.cart})
    if not ok or not box then return reason or "Unavailable" end
    local inv=p:getInventory()
    if scheduled then
        D.schedule(o)
        o.stockTaken=changes~=nil
        if remove then table.remove(wallet.orders,remove) end
        table.insert(wallet.orders,o)
    elseif not inv:AddItem(box) then return "Unavailable" end
    wallet.shopSeq=a.seq+1
    wallet.credit=wallet.credit-total
    if changes then
        local revision=db.stockRev or 0
        S.commit(db,changes)
        sendServerCommand("ZBayEconomy","stock",{stockRev=revision,changes=changes})
    end
    if scheduled then return "Placed" end
    sendAddItemToContainer(inv,box)
    return "StockBought"
end

Events.OnClientCommand.Add(function(module,command,p,args)
    if command~="request" or not p or type(args)~="table" then return end
    if module=="ZBayStock" then
        local reply={player=p:getOnlineID(),msg="NoPower",op=args.op,fromOrders=args.fromOrders==true}
        if nearComputer(p,args) and (args.op=="view" or args.op=="buy" or args.op=="cancel" or args.op=="redirect") then
            local db=prepareStock()
            local wallet=ZBayMarket.walletForDealer(p)
            reply.msg="Wallet"
            advanceOrders(p,wallet)
            if args.op=="buy" then reply.msg=buy(p,args,wallet,db)
            elseif args.op~="view" then reply.msg=changeOrder(wallet,args) end
            if wallet.orders then
                reply.orders={}
                for i,v in ipairs(wallet.orders) do reply.orders[i]=visible(v) end
            end
            reply.seq=wallet.shopSeq or 0
            reply.balance=wallet.credit
            if args.revision~=db.revision or (reply.msg~="StockBought" and reply.msg~="Placed" and args.stockRev~=(db.stockRev or 0)) then snapshot(p) end
        end
        sendServerCommand(p,module,"result",reply)
        return
    end
    if module=="ZBayEconomy" then
        if not nearComputer(p,args) then return end
        local db=prepareStock()
        if args.op=="view" then
            if args.revision~=db.revision or args.stockRev~=(db.stockRev or 0) or args.saleDay~=db.saleDay then snapshot(p) end
        elseif args.op=="save" then
            local ok=E.save(p,args)
            if ok then
                sendServerCommand(module,"edit",{group=args.group,id=args.id,revision=args.revision,
                    price=args.price,blocked=args.blocked,noSale=args.noSale,stock=args.stock,capacity=args.capacity,period=args.period})
            else snapshot(p) end
            sendServerCommand(p,module,"saved",{player=p:getOnlineID(),ok=ok})
        end
        return
    end
    if module=="SpiffosJackpot" then
        local result
        if nearComputer(p,args) then result=SpiffosJackpot.request(p,args) end
        result=result or {msg="NoPower"}
        result.player=p:getOnlineID()
        sendServerCommand(p,module,"result",result)
        return
    end
    if module=="ZBayMotors" then
        local r
        if args.op=="mark" or args.op=="selectKey" or nearComputer(p,args) then r=ZBayMotors.request(p,args) end
        r=r or {msg="NoPower"}
        r.mark=args.op=="mark" or args.op=="selectKey"
        r.player=p:getOnlineID()
        sendServerCommand(p,module,"result",r)
        return
    end
    if module~="ZBayMarket" then return end
    local result
    if nearComputer(p,args) then result=ZBayMarket.request(p,args) end
    result=result or {msg="NoPower",rows={},page=1,pages=1}
    result.player=p:getOnlineID()
    sendServerCommand(p,"ZBayMarket","result",result)
end)
