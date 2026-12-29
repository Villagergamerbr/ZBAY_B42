local function check(ok,m) if not ok then error(m) end end
local a,b=shopper("first",5),shopper("second",6)
local spot=parking()
local function send(p,op,price)
    Events.OnClientCommand.run("ZBayMotors","request",p,{op=op,seq=p.response and p.response.seq,
        x=0,y=0,z=0,id="Base.CarNormal",used=false,price=price})
    return p.response.msg
end
for _,p in ipairs({a,b}) do
    ZBayMarket.walletForDealer(p).credit=300
    local old=p.sq
    p.sq=spot
    check(send(p,"mark")=="CarMarked","mark by server")
    p.sq=old
end
check(send(a,"buy",1)=="CarQuote","server price")
check(send(a,"buy",200)=="CarDelivered" and a.response.balance==100,"MP debit")
check(send(b,"buy",200)=="CarBlocked" and b.response.balance==300,"conflict")
check(a.bag:getItemCountRecurse("Base.Key")==1 and #b.bag.items==0,"single key")
local function keyOp(p,op)
    Events.OnClientCommand.run("ZBayMotors","request",p,{op=op,vehicle=spot.auto:getId(),price=50,seq=p.response.seq,x=0,y=0,z=0})
    return p.response.msg
end
local old=a.sq
a.sq=spot
b.sq=spot
check(keyOp(b,"selectKey")=="KeyOwner","deny other buyer")
check(keyOp(a,"selectKey")=="KeySelected","MP owner")
a.sq=old
check(keyOp(a,"duplicate")=="KeyIssued" and a.response.balance==50,"MP replacement")
check(keyOp(a,"duplicate")=="KeyInvalid" and a.response.balance==50,"MP repeat")
return "MOTORS MP SIMULATION PASS"
