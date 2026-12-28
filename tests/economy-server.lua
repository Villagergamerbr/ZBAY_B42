local p=shopper("editor",71)
local E=ZBayEconomy
local function check(v,msg) if not v then error(msg) end end
local function send(t)
    t.x,t.y,t.z=0,0,0
    Events.OnClientCommand.run("ZBayEconomy","request",p,t)
    return p.response
end
local a={op="save",group="cars",id="Base.CarNormal",price=900,blocked=true,noSale=false,revision=0}
function p:getAccessLevel() return self.role end
p.role="None"
SandboxVars.ZBay42.EconomyEditor=true
check(not send(a).ok and E.data().revision==0,"player denied")
p.role="Admin"
local original=sendServerCommand
local broadcast
function sendServerCommand(who,module,cmd,r)
    if who=="ZBayEconomy" then broadcast=cmd else original(who,module,cmd,r) end
end
check(send(a).ok and broadcast.price==900,"admin")
check(not send(a).ok and E.data().revision==1,"stale command")
a.revision=1
a.price=-1
check(not send(a).ok,"invalid price")
local part=send({op="view",revision=-1})
check(part.last and part.first and part.rows[1].rule.blocked,"snapshot")
E.receive("part",part)
local client=isClient
function isClient() return true end
check(E.data().cars[a.id].price==900,"client load")
E.receive("edit",{revision=1,group="cars",id=a.id,price=0,blocked=false,noSale=false})
check(not E.data().cars[a.id] and E.data().revision==2,"client update")
isClient=client
sendServerCommand=original
return "ECONOMY MP SIMULATION PASS"
