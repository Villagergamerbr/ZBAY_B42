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
local function snapshot(p)
    local db=E.data()
    local part={first=true,rows={},revision=db.revision}
    for _,group in ipairs({"items","cars"}) do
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
Events.OnClientCommand.Add(function(module,command,p,args)
    if command~="request" or not p or type(args)~="table" then return end
    if module=="ZBayEconomy" then
        if not nearComputer(p,args) then return end
        if args.op=="view" then
            if args.revision~=E.data().revision then snapshot(p) end
        elseif args.op=="save" then
            local ok=E.save(p,args)
            if ok then
                sendServerCommand(module,"edit",{group=args.group,id=args.id,revision=args.revision,
                    price=args.price,blocked=args.blocked,noSale=args.noSale})
            elseif args.revision~=E.data().revision then snapshot(p) end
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
