SandboxVars={ZBay42={FeeKm=0,FeeKg=0}}
local function check(ok,msg) if not ok then error(msg) end end
local tick = Events.OnTick.run
for i=72,75 do
    local o,s = computer(i)
    here=s
    local c,test=menu(o,true)
    check(test and not c.on and lights==0,"test menu")
    s.outside=true
    check(menu(o).on.notAvailable,"outdoor grid")
    s.generator=true
    check(not menu(o).on.notAvailable,"generator")
    local a=menu(o).on.click()
    a:stop()
    a:start()
    a:stop()
    check(windows==0 and lights==0 and o.name=="appliances_com_01_"..i,"cancel")
    a=menu(o).on.click()
    a:start()
    s.generator=false
    a:perform()
    check(windows==0 and lights==0,"outage during startup")
    s.outside=false
    menu(o).on.click():perform()
    check(windows==1 and lights==1 and o.name=="appliances_com_01_"..(i+4),"startup")
    if i==73 then
        buttons.UI_ZBay_DiagSettings.click()
        check(windows==1 and buttons.UI_ZBay_DiagSettings.target.session.settings.knoxFrame,"settings window")
    end
    if i==72 then
        buttons.UI_ZBay_Close.click()
        check(windows==0 and lights==1,"close desktop")
        menu(o).open.click():perform()
        check(windows==1 and lights==1,"reopen desktop")
        buttons.UI_ZBay_Off.click()
        action:perform()
    elseif i==73 then s.grid=false
    elseif i==74 then local _,far=computer(72) far.x=3 here=far
    else o.index=-1 end
    tick()
    check(windows==0 and lights==0,"cleanup")
    check(i==75 or o.name=="appliances_com_01_"..i,"orientation")
end
local first,s=computer(72)
local second,t=computer(73)
here=s
local a=menu(first).on.click()
local b=menu(second).on.click()
a:perform()
check(second.name=="appliances_com_01_73","independent targets")
menu(first).off.click():perform()
b:perform()
check(windows==1 and lights==1 and second.name=="appliances_com_01_77","successive actions")
menu(second).off.click():perform()
check(not menu(computer(80)).on and lights==0 and windows==0 and sounds>0,"unrelated object")
local data = ZBayCatalog.load()
for i=2,#data.items do
    check(data.items[i-1].name < data.items[i].name,"sorted catalog")
end
check(#data.items==5001,"catalog visibility and duplicate IDs")
check(#ZBayCatalog.filter(data,"Food","Normal","")==5000,"category and type")
check(#ZBayCatalog.filter(data,nil,nil,"mod[1]")==1,"literal search")
check(not ZBayCatalog.change(data,{},"Missing.Item",1),"unknown item")
check(not ZBayCatalog.total(data,{["Base.Food1"]=-1}),"invalid cart")
local pc,sq=computer(74)
here=sq
menu(pc).on.click():perform()
buttons[""].click()
local shop=buttons.UI_ZBay_Search.target
check(shop.limit>1 and #shop.controls<30 and shop.qty==0,"launch")
shop:prerender()
shop:onMouseWheel(1)
check(shop.offset==1 and shop.controls[1].row==shop.rows[2],"virtual scrolling")
shop.search.text="EXAMPLE."
buttons.UI_ZBay_Search.click()
check(#shop.rows==1 and shop.offset==0,"search resets page")
shop.controls[1].plus.click()
shop.controls[1].plus.click()
check(shop.qty==2 and shop.amount==2*shop.rows[1].price,"line total")
shop.toggle.click()
shop:prerender()
shop.sideRows[1].minus.click()
check(shop.qty==1 and #shop.rows==1,"decrement")
player.cash=shop.amount-1
shop.verify.click()
check(string.find(shop.status,"UI_ZBay_Short") and player.cash==shop.amount-1,"no charge")
player.cash=shop.amount
shop.verify.click()
check(string.find(shop.status,"UI_ZBay_Enough") and player.cash==shop.amount,"exact funds")
buttons.UI_ZBay_Desktop.click()
buttons[""].click()
shop=buttons.UI_ZBay_Search.target
check(shop.qty==1,"cart survives reopening")
local savedId
for id in pairs(shop.cart) do savedId=id end
check(player.data.ZBayCart[savedId]==1,"saved quantity")
buttons.UI_ZBay_Desktop.click()
buttons.UI_ZBay_Off.click()
action:perform()
menu(pc).on.click():perform()
buttons[""].click()
shop=buttons.UI_ZBay_Search.target
check(shop.qty==1 and shop.cart[savedId]==1,"cart after shutdown")
local other,far=computer(73)
far.x=9
here=far
tick()
menu(other).on.click():perform()
buttons[""].click()
shop=buttons.UI_ZBay_Search.target
check(shop.qty==1 and shop.cart[savedId]==1,"cart follows player to another computer")
far.grid=false
tick()
local original=player.data
player.data={}
here=sq
menu(pc).on.click():perform()
buttons[""].click()
check(buttons.UI_ZBay_Search.target.qty==0,"separate character cart")
sq.grid=false
tick()
player.data=original
player.data.ZBayCart={[savedId]=1,["Missing.Item"]=2,["Base.Food1"]=-3}
sq.grid=true
menu(pc).on.click():perform()
buttons[""].click()
shop=buttons.UI_ZBay_Search.target
check(shop.qty==1 and shop.cart[savedId]==1 and not shop.cart["Missing.Item"] and not shop.cart["Base.Food1"],"restored cart validation")
shop.toggle.click()
shop.sideRows[1].minus.click()
check(shop.amount==0 and #shop.cartRows==0 and not shop.verify.enabled,"remove final unit")
shop:prerender()
sq.grid=false
tick()
check(windows==0 and lights==0,"power loss in shop")
local O=ZBayOrders
local inv=inventory()
function player:getInventory() return inv end
local cart={["Base.Food1"]=2}
local _,total=ZBayCatalog.total(data,cart)
check(not O.place(player,cart,false),"no address")
local dest=point(5)
setPoint(dest)
check(not O.place(player,cart,false),"no money")
for i=1,500 do inv:AddItem("Base.Money") end
weight=11
check(not O.place(player,cart,false) and ZBayBank.cash(player)==500,"overweight")
weight=1
for i=2,500 do inv.items[i].locked=true end
check(not O.place(player,cart,false) and ZBayBank.cash(player)==500,"payment rollback")
for i=1,500 do inv.items[i].locked=false end
local order=O.place(player,cart,true)
check(order and order.eta=="01/01/2000 00:30" and ZBayBank.cash(player)==450-total,"payment and date")
check(not O.place(player,cart,true),"repeat charge")
check(O.cancel(player,order) and not O.cancel(player,order),"single cancel")
advance(0)
check(ZBayBank.cash(player)==500,"full refund")
cart["Base.Food1"]=2
order=O.place(player,cart,false)
local function copy(t)
    local a={}
    for k,v in pairs(t) do
        if type(v)=="table" then a[k]=copy(v)
        else check(type(v)~="function" and type(v)~="userdata","serialized value") a[k]=v end
    end
    return a
end
player.data=copy(player.data)
order=O.book(player).list[2]
advance(12)
check(O.state(order)=="Transit" and not O.cancel(player,order),"dispatch")
unloaded=true
advance(12)
check(order.state=="Waiting" and #parcels==0,"unloaded")
unloaded=false
dest.blocked=true
advance(1)
check(order.state=="Blocked","blocked")
setPoint(point(6))
check(O.redirect(player,order),"reroute")
advance(1)
advance(2)
check(#parcels==1 and #parcels[1].bag.items==2 and parcels[1].world==points[6],"single physical delivery")
cart["Base.Food1"]=1
local before=ZBayBank.cash(player)
order=O.place(player,cart,true)
missing="Base.Food1"
advance(1)
check(order.state=="Failed" and ZBayBank.cash(player)==before and #parcels==1,"missing mod refund")
missing=nil
SandboxVars={ZBay42={FeeKm=0,FeeKg=0,ExpressFee=7,ExpressHours=2,Refund=false}}
cart["Base.Food1"]=1
order=O.place(player,cart,true)
check(order.fee==7 and O.cancel(player,order),"configured fee")
advance(2)
check(ZBayBank.cash(player)==before-order.total,"refund disabled")
local pc2,sq2=computer(72)
here=sq2
menu(pc2).on.click():perform()
local desktop=buttons.UI_ZBay_Orders.target
buttons.UI_ZBay_Orders.click()
check(desktop.session.orders and not desktop.session.shop,"desktop orders launch")
desktop.session.orders:close()
buttons[""].click()
local shop2=buttons.UI_ZBay_Search.target
shop2:prerender()
check(shop2.cash==ZBayBank.cash(player) and shop2.bank==ZBayBank.account(player).balance,"visible funds")
shop2.controls[1].plus.click()
shop2.toggle.click()
shop2.checkout.click()
shop2.orderPanel:prerender()
for i=1,3 do
    shop2.orderPanel.action.click()
    shop2.orderPanel:prerender()
    check(shop2.orderPanel.step==i+1 and shop2.qty==1,"review before paying")
end
shop2.orderPanel.previous.click()
check(shop2.orderPanel.step==3,"return to payment")
shop2.orderPanel.action.click()
sq2.grid=false
local cashBefore=ZBayBank.cash(player)
shop2.orderPanel.action.click()
check(ZBayBank.cash(player)==cashBefore and shop2.amount>0,"outage before payment")
sq2.grid=true
shop2.orderPanel.action.click()
shop2:prerender()
check(shop2.cash==ZBayBank.cash(player),"updated cash")
check(shop2.orderPanel.order and shop2.amount==0 and ZBayCatalog.total(data,player.data.ZBayCart)==0,"checkout clears saved cart")
shop2.orderPanel:prerender()
shop2.orderPanel:close()
buttons.UI_ZBay_Orders.click()
shop2.orderPanel:prerender()
sq2.grid=false
tick()
check(windows==0 and lights==0,"power loss in history")
local B=ZBayBank
player.data={}
inv=inventory()
local a=B.account(player)
check(a.balance==0,"empty account")
local bag=inv:AddItem("Base.Parcel_ExtraLarge").bag
bag:AddItem("Base.MoneyBundle")
bag:AddItem("Base.MoneyBundle")
check(B.cash(player)==200 and B.move(player,135,false,false),"nested bundle deposit")
check(B.cash(player)==65 and a.balance==135,"exact change")
check(not B.move(player,100,true,true),"card required")
check(B.issue(player) and not B.issue(player),"issue once")
check(B.move(player,110,true,true) and B.cash(player)==175 and a.balance==25,"withdraw bundle")
check(not B.move(player,26,true,true) and not B.move(player,0,false,false)
    and not B.move(player,1.5,false,false) and not B.move(player,-1,false,false),"invalid amounts")
local old=inv:getAllTypeRecurse("Base.CreditCard"):get(0)
inv:Remove(old)
check(not B.pay(player,1,1),"card absent")
check(B.issue(player),"replacement")
local new=inv:getAllTypeRecurse("Base.CreditCard"):get(0)
inv:Remove(new)
inv:AddItem(old)
check(not B.hasCard(player),"old card revoked")
bag:AddItem(new)
check(B.hasCard(player),"nested card")
SandboxVars.ZBay42.ATMOnly=true
check(not B.move(player,175,false,false) and B.move(player,175,false,true),"ATM only")
SandboxVars.ZBay42.ATMOnly=false
player.data=copy(player.data)
a=B.account(player)
check(a.balance==200 and B.hasCard(player) and #a.entries>1,"ledger persistence")
local other={getModData=function() return {} end,isDead=function() return false end,getInventory=function() return inv end}
check(B.account(other).balance==0 and not B.hasCard(other),"other character")
SandboxVars.ZBay42.Refund=true
setPoint(point(9))
local cardCart={["Base.Food1"]=1}
local cardOrder=O.place(player,cardCart,true,true)
check(cardOrder and a.balance==200-cardOrder.total and B.cash(player)==0,"card incl shipping")
bag:Remove(new)
check(O.cancel(player,cardOrder),"cancel card order")
O.process(player)
O.process(player)
check(a.balance==200 and a.entries[1].kind=="Reversal" and B.cash(player)==0,"refund once without card")
inv:AddItem(new)
local atm,loc=computer(72)
atm.name="location_business_bank_01_64"
here=loc
local use=menu(atm).atm.click()
use:perform()
local bank=buttons.UI_ZBay_Deposit.target
bank:prerender()
bank.amount:setText("100")
bank.take.click()
check(a.balance==100 and B.cash(player)==100,"ATM withdrawal")
loc.grid=false
bank.put.click()
check(windows==0 and a.balance==100,"ATM outage")
local pc3,sq3=computer(74)
here=sq3
menu(pc3).on.click():perform()
buttons["Knox Bank"].click()
bank=buttons.UI_ZBay_Deposit.target
bank.amount:setText("100")
bank.put.click()
check(a.balance==200 and B.cash(player)==0,"desktop deposit")
bank:close()
buttons[""].click()
local store=buttons.UI_ZBay_Search.target
store.controls[1].plus.click()
store.toggle.click()
store.checkout.click()
store.orderPanel.action.click()
store.orderPanel.action.click()
store.orderPanel.method.click()
store.orderPanel.action.click()
store.orderPanel:prerender()
store.orderPanel.action.click()
check(store.orderPanel.order.card and a.balance==200-store.orderPanel.order.total,"checkout switch")
sq3.grid=false
tick()
check(windows==0,"desktop cleanup")
for _,n in ipairs({200,1000,10000}) do
    inv=inventory()
    for i=1,n do inv:AddItem("Base.Money") end
    local balance=a.balance
    check(B.move(player,n,false,true) and inv.batches==1,"batched deposit "..n)
    inv:AddItem(new)
    check(B.move(player,n,true,true) and B.cash(player)==n and a.balance==balance,"roundtrip "..n)
    check(inv:getItemCountRecurse("Base.MoneyBundle")==n/100,"bundled withdrawal")
end
SandboxVars.ZBay42.StatementSize=5
SandboxVars.ZBay42.OpeningBalance=45
SandboxVars.ZBay42.BankLimit=20
local fresh={data={},isDead=function() return false end,
    getInventory=function() return inv end,getModData=player.getModData}
check(B.account(fresh).balance==45 and B.account(fresh).balance==45,"initial credit once")
check(not B.move(player,21,false,true),"per-operation limit")
local original=a.balance
for i=1,6 do check(B.move(player,1,false,true),"statement transaction") end
check(#a.entries==5 and a.entries[1].balance==original+6,"bounded history")
advance(25)
check(a.balance==original+6,"successful card delivery stays debited")
local prev=a.balance
local failed=O.place(player,{["Base.Food1"]=1},false,true)
missing="Base.Food1"
advance(25)
missing=nil
check(failed.state=="Failed" and a.balance==prev and failed.owed==0,"failed delivery returned to bank")
local client=isClient
isClient=function() return true end
check(not B.move(player,1,false,true) and not B.issue(player) and not B.pay(player,1,9),"no client ledger")
isClient=client
inv=inventory()
inv:AddItem(new)
local M=ZBayMarket
local function request(a)
    local result=M.request(player,a)
    check(result~=nil,"market response")
    return result
end
local function materials(n)
    for i=1,n do
        local v=inv:AddItem("Base.Nails")
        v.hp=6
    end
end
materials(6)
local fav=inv:AddItem("Base.Nails")
fav.fav=true
local view=request({op="view",tab="sell"})
local key=view.rows[1].key
check(view.rows[1].n==6,"stock groups")
local start=a.balance
local sold=request({op="instant",quote=ZBayMarket.quote(view.rows[1],2,view.fee),tab="sell",seq=view.seq,n=2,key=key})
check(sold.msg=="Sold" and a.balance>start and sold.rows[1].n==4,"instant credit")
local posted=request({op="list",seq=sold.seq,n=1,price=99999,key=key,tab="mine"})
check(posted.msg=="Listed","publish")
player.data=copy(player.data)
a=B.account(player)
advance(12)
local offer=request({op="view",tab="mine"}).rows[1]
check(offer.offer and offer.hp==6,"persistent proposal")
local revised=request({op="counter",tab="mine",id=offer.id,price=9999,seq=posted.seq})
check(not revised.rows[1].offer,"counter")
advance(3)
offer=request({op="view",tab="mine"}).rows[1]
local accepted=request({op="accept",tab="mine",id=offer.id,price=offer.offer,seq=revised.seq})
check(accepted.msg=="Sold" and #accepted.rows==0,"accept proposal")
local listed=request({op="list",tab="mine",key=key,price=9999,n=2,seq=accepted.seq})
advance(170)
local expired=request({op="view",tab="mine"}).rows[1]
check(expired.expired,"expiry")
local returned=request({op="cancel",tab="mine",id=expired.id,seq=listed.seq})
check(returned.msg=="Returned" and inv.items[#inv.items].bag.items[1].hp==6,"recover condition")
local ad=request({op="view",tab="browse"}).rows[1]
local bought=request({op="buy",id=ad.id,price=ad.price,seq=returned.seq})
check(bought.msg=="Bought","simulated listing")
local marketPC,marketSq=computer(72)
here=marketSq
menu(marketPC).on.click():perform()
buttons.UI_ZBay_Market.click()
local market=buttons.UI_ZBay_browse.target
market:prerender()
local marketFrame=market.knoxFrame
local base=market.lines[1].width
marketFrame:toggle()
check(market.lines[1].width>base and market.tabs.browse.latched,"wider market")
marketFrame:toggle()
check(market.lines[1].width==base,"restore market")
buttons.UI_ZBay_sell.click()
market:prerender()
buttons.UI_ZBay_history.click()
check(market.current and market.current.kind and market.current.title,"history selected")
market.lines[1]:prerender()
market:prerender()
local savedLot=player.data.ZBayMarket.people.solo.history[1]
check(savedLot.id==market.current.id and savedLot~=market.current and not savedLot.title and not savedLot.icon,"no UI data in saved history")
market.confirm="pending"
market:choose(2)
check(market.current and market.current~=savedLot and not market.confirm,"changing selection clears confirmation")
market:send("view","mine",1)
market:prerender()
marketSq.grid=false
tick()
check(windows==0,"shutdown while trading")
return "PASS"
