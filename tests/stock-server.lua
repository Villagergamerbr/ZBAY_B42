local function check(v,m) if not v then error(m) end end
local a,b=shopper("shop-a",72),shopper("shop-b",73)
local S,E=ZBayStock,ZBayEconomy
local db=E.data()
local cfg=SandboxVars.ZBay42
cfg.EconomyEditor=true
cfg.MPShipping=false
cfg.LimitedStock=true
local id="Base.Food1"
local wa,wb=ZBayMarket.walletForDealer(a),ZBayMarket.walletForDealer(b)
wa.credit,wb.credit=100,100
function a:getAccessLevel() return "Admin" end
function b:getAccessLevel() return "None" end
local rule={group="items",id=id,stock=1,stockRev=db.stockRev or 0,period=S.period(db),
    price=12,revision=db.revision,blocked=false,noSale=false}
check(not E.save(b,rule) and E.save(a,rule),"stock admin only")
local function send(p,request)
    request.x,request.y,request.z=0,0,0
    Events.OnClientCommand.run("ZBayStock","request",p,request)
    return p.response
end
local request={op="buy",seq=0,cart={[id]=1},stamp=S.stamp(),total=1}
check(send(a,request).msg=="Reprice" and wa.credit==100,"forged total")
request.total=12
a.sq.grid=false
check(send(a,request).msg=="NoPower","power required")
a.sq.grid=true
request.cart={["Base.Secret"]=1}
check(send(a,request).msg=="Unavailable","hidden item")
request.cart={[id]=1}
wa.credit=0
check(send(a,request).msg=="Short" and db.stock[id].left==1,"failed payment")
wa.credit=100
local add=a.bag.AddItem
a.bag.AddItem=function() return nil end
check(send(a,request).msg=="Unavailable" and wa.credit==100 and db.stock[id].left==1,"delivery rollback")
a.bag.AddItem=add
check(send(a,request).msg=="StockBought" and wa.credit==88 and db.stock[id].left==0,"last unit")
check(send(b,request).msg=="Reprice" and wb.credit==100,"competing cart")
request.stamp=S.stamp()
check(send(b,request).msg=="StockChanged","empty")
check(send(a,request).msg=="Reprice" and wa.credit==88,"replay")
check(#a.bag.items==1 and a.bag.items[1].bag.items[1].id==id and #b.bag.items==0,"one parcel only")
check(send(a,{op="view"}).seq==1,"server receipt")
-- Exercise the real shop panel, command handler, snapshot and broadcast together.
rule.stock=2
rule.stockRev=db.stockRev
rule.revision=db.revision
check(E.save(a,rule),"reopen")
local client=false
function isServer() return not client end
function isClient() return client end
function sendServerCommand(p,module,cmd,data)
    if type(p)=="string" then data=cmd cmd=module module=p end
    client=true
    Events.OnServerCommand.run(module,cmd,data)
    client=false
end
function sendClientCommand(p,module,cmd,data)
    client=false
    Events.OnClientCommand.run(module,cmd,p,data)
    client=true
end
function b:getPlayerNum() return 0 end
client=true
local session={player=b,sq=b.sq,window=ISPanel:new(0,0,700,400),canUse=function() return true end}
ZBayShop.open(session)
local panel=session.shop
panel:prerender()
check(panel.seq==0 and panel.data.byId[id].left==2,"initial snapshot")
panel.cart[id]=1
panel:showCart()
panel.checkout.click()
check(wb.credit==100 and panel.confirm,"MP confirmation")
panel.checkout.click()
check(wb.credit==88 and panel.qty==0 and panel.data.byId[id].left==1,"broadcast and UI")
check(not b.data.ZBayCart[id],"MP persisted cart cleared")
panel.cart[id]=1
panel:refresh(false)
local sendNow=sendClientCommand
local queued
function sendClientCommand(p,module,cmd,data) queued=data end
panel.checkout.click()
panel.checkout.click()
check(queued and queued.op=="buy" and b.data.ZBayCart[id]==1,"hold cart until MP payment")
panel:close()
sendClientCommand=sendNow
sendNow(b,"ZBayStock","request",queued)
check(wb.credit==76 and not b.data.ZBayCart[id],"MP receipt after shutdown")
cfg.MPShipping=true
ZBayShop.open(session)
ZBayShop.openOrders(session)
check(session.orders and session.orders.shop.balance==76 and session.shop and session.shop.balance==76,"MP orders standalone")
session.orders:prerender()
session.orders:close()
session.shop:network("view")
check(not session.shop.pending and session.shop.balance==76,"MP shop still receives replies")
session.shop:close()
return "STOCK MP SIMULATION PASS"
