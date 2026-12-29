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
-- One command owns stock validation, payment and parcel creation. Never
-- accept a price, account, delivery target or item object from a client.
local function buy(p,a,wallet,db)
    if a.seq~=(wallet.shopSeq or 0) or a.stamp~=S.stamp() or type(a.cart)~="table" then return "Reprice" end
    local total,units,lines=0,0,0
    for id,n in pairs(a.cart) do
        lines=lines+1
        if lines>40 or type(id)~="string" or #id>200 or type(n)~="number"
            or n~=math.floor(n) or n<1 or n>999 or units+n>999 then return "InvalidAmount" end
        local item=getScriptManager():getItem(id)
        if not E.validItem(item,id) or (db.items[id] and db.items[id].blocked) then return "Unavailable" end
        local price,left=S.quote(db,id,item:getDisplayCategory())
        if n>left then return "StockChanged" end
        total=total+price*n
        units=units+n
    end
    if units==0 or total~=a.total then return "Reprice" end
    if wallet.credit<total then return "Short" end
    local changes=S.adjust(db,a.cart,false)
    if E.option("LimitedStock",true) and not changes then return "StockChanged" end
    local box=instanceItem("Base.Parcel_ExtraLarge")
    if not box then return "Unavailable" end
    local weight=0
    for id,n in pairs(a.cart) do
        for i=1,n do
            local item=instanceItem(id)
            if not item or item:getFullType()~=id then return "Unavailable" end
            weight=weight+item:getActualWeight()
            if weight>20.0001 then return "Heavy" end
            if id=="Base.CreditCard" or id=="Base.CreditCard_Stolen" then item:getModData().ZBayStoreCard=true end
            if not box:getInventory():AddItem(item) then return "Unavailable" end
        end
    end
    box:setName("ZBAY #"..(a.seq+1))
    local inv=p:getInventory()
    if not inv:AddItem(box) then return "Unavailable" end
    wallet.shopSeq=a.seq+1
    wallet.credit=wallet.credit-total
    if changes then
        local revision=db.stockRev or 0
        S.commit(db,changes)
        sendServerCommand("ZBayEconomy","stock",{stockRev=revision,changes=changes})
    end
    sendAddItemToContainer(inv,box)
    return "StockBought"
end

Events.OnClientCommand.Add(function(module,command,p,args)
    if command~="request" or not p or type(args)~="table" then return end
    if module=="ZBayStock" then
        local reply={player=p:getOnlineID(),msg="NoPower",op=args.op}
        if nearComputer(p,args) and (args.op=="view" or args.op=="buy") then
            local db=prepareStock()
            local wallet=ZBayMarket.walletForDealer(p)
            reply.msg="Wallet"
            if args.op=="buy" then reply.msg=buy(p,args,wallet,db) end
            reply.seq=wallet.shopSeq or 0
            reply.balance=wallet.credit
            if args.revision~=db.revision or (reply.msg~="StockBought" and args.stockRev~=(db.stockRev or 0)) then snapshot(p) end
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
        if args.op=="mark" or nearComputer(p,args) then r=ZBayMotors.request(p,args) end
        r=r or {msg="NoPower"}
        r.mark=args.op=="mark"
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
