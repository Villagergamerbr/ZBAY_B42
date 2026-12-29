local function check(ok,m) if not ok then error(m) end end
function isClient() return false end
function isServer() return true end
function sendServerCommand(p,module,command,result)
    if type(p)=="table" then p.response=result end
end
local cfg=SandboxVars.ZBay42
cfg.MPShipping=true
cfg.LimitedStock=false
cfg.PickupHours=1
cfg.Refund=true
local offices=ZBayPostOffices
ZBayPostOffices={{office="A",name="Test",x=400,y=0,z=0}}
local p,q=shopper("postbuyer",101),shopper("other",102)
local terminal=p.sq
local wallet=ZBayMarket.walletForDealer(p)
wallet.credit=1000
local function request(who,a)
    a.x,a.y,a.z=0,0,0
    Events.OnClientCommand.run("ZBayStock","request",who,a)
    return who.response
end
local id="Base.Food1"
local price=ZBayStock.quote(ZBayEconomy.data(),id,"Food")
local a={op="buy",seq=0,mode="Normal",address={office="forged"},cart={[id]=1},total=price,stamp=ZBayStock.stamp(),fee=0}
check(request(p,a).msg=="NoBranch","fake branch")
a.address={office="A",x=0,y=0,z=0}
check(request(p,a).msg=="Placed" and wallet.orders[1].address.x==400,"server chooses branch")
check(request(q,{op="cancel",orderId=1}).msg=="Unavailable","not owner")
check(request(p,{op="cancel",orderId=1}).msg=="Cancelled" and wallet.credit==1000,"cancel")
check(request(p,{op="cancel",orderId=1}).msg=="Unavailable" and wallet.credit==1000,"replay")
a.seq=1
check(request(p,a).msg=="Placed","order")
q.sq=point(400)
function getOnlinePlayers() return {size=function() return 2 end,get=function(_,i) if i==0 then return p end return q end} end
advance(2)
check(wallet.orders[2].state=="AwaitPickup" and #q.bag.items==0 and #p.bag.items==0,"buyer absent")
p.sq=points[400]
advance(1)
advance(1)
check(#p.bag.items==1 and #q.bag.items==0 and wallet.credit==1000-price,"one delivery to buyer")
p.sq=terminal
a.address={x=600,y=0,z=0,name="Camp"}
a.mode="Fast"
a.seq=2
a.stamp=ZBayStock.stamp()
a.total=ZBayStock.quote(ZBayEconomy.data(),id,"Food")
local destination=point(600)
local _,fee=ZBayDelivery.quote(p,a.address,a.mode,1)
a.fee=0
local before=wallet.credit
check(request(p,a).msg=="Reprice" and wallet.credit==before,"fee validated")
a.fee=fee
check(request(p,a).msg=="Placed" and wallet.credit==before-fee-a.total,"charged once")
destination.blocked=true
advance(2)
check(wallet.orders[3].state=="Blocked","blocked at arrival")
destination.blocked=false
advance(1)
check(wallet.orders[3].state=="AwaitPickup" and #p.bag.items==1,"wait for buyer")
p.sq=destination
advance(1)
advance(1)
check(wallet.orders[3].state=="Delivered" and #p.bag.items==2,"collect scheduled home once")
ZBayPostOffices=offices
return "DELIVERY MP SIMULATION PASS"
