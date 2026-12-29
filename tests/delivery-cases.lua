local function check(ok,m) if not ok then error(m) end end
local D,O=ZBayDelivery,ZBayOrders
do
    local prev=weight
    local function parcel(items)
        return D.pack({id=27,items=items})
    end
    for _,id in ipairs({"Base.Generator","Base.Generator_Yellow","Base.Generator_Old","Base.Generator_Blue"}) do
        weight=id=="Base.Generator_Blue" and 30 or 40
        local box=parcel({[id]=1})
        check(box and box:getFullType()=="ZBY.FreightCrate" and box:getInventory().items[1]:getFullType()==id,"dedicated generator crate")
    end
    weight=1
    check(not parcel({["Base.Generator"]=2}),"two generators")
    check(not parcel({["Base.Generator"]=1,["Base.Nails"]=1}),"no mixed generator crate")
    weight=41
    check(not parcel({["Base.Generator"]=1}),"crate hard cap")
    weight=21
    check(not parcel({["Base.Nails"]=1}),"normal cap")
    weight=20
    check(parcel({["Base.Nails"]=1}):getFullType()=="Base.Parcel_ExtraLarge","normal parcel")
    weight=prev
end
local cfg=SandboxVars.ZBay42
local offices=ZBayPostOffices
-- Open the list from every registered door, including distant map regions.
check(#offices>=9,"post office registry")
for _,door in ipairs(offices) do
    local visitor={getSquare=function() return {
        getX=function() return door.x end,getY=function() return door.y end,getZ=function() return door.z end
    } end}
    local list=D.branches(visitor)
    check(#list==#offices and list[1].office==door.office,"nearest office "..door.name)
    local previous=-1
    for _,a in ipairs(list) do
        local dx,dy=a.x-door.x,a.y-door.y
        local squared=dx*dx+dy*dy
        check(squared>=previous,"branch order from "..door.name)
        previous=squared
        local dest=D.destination({office=a.office})
        check(dest and dest.x==a.x and dest.y==a.y and dest.z==0,"registered destination")
        local _,cost=D.quote(visitor,dest,true,100)
        check(cost==0,"free pickup at "..a.name)
    end
end
ZBayPostOffices={{office="far",name="Test B",x=9000,y=0,z=0},{office="near",name="Test A",x=100,y=0,z=0}}
cfg.LimitedStock=false
cfg.FeeKm=2
cfg.FeeKg=1
cfg.NormalFee=4
cfg.ExpressFee=50
cfg.ExpressHours=1
cfg.PickupHours=2
cfg.DeliveryStoneChance=0
cfg.AddressLimit=2
local inv=inventory()
function player:getInventory() return inv end
inv:AddItems("Base.MoneyBundle",10)
here=point(10)
player.data={ZBayOrders={list={},address={x=10,y=0,z=0}}}
local book=O.book(player)
check(#book.addresses==1,"migrate existing save")
check(O.saveAddress(player,{x=2010,y=0,z=0},"Camp"),"unloaded address")
check(not O.saveAddress(player,{x=11,y=0,z=0},"Third"),"address cap")
check(O.saveAddress(player,book.address,"Base") and #book.addresses==2,"rename in place")
local _,fee=D.quote(player,book.address,false,2)
check(fee==10,"standard freight")
_,fee=D.quote(player,book.address,"EconomyShip",2)
check(fee==5,"economy freight")
_,fee=D.quote(player,book.address,true,2)
check(fee==56,"express freight")
check(O.removeAddress(player,book.address) and book.address.x==10,"remove selected")
check(not D.destination({office="bad"}),"unregistered pickup")
local near=D.branches(player)[1]
check(near.office=="near" and O.saveAddress(player,near),"nearest branch")
local id="Base.Food1"
local function order() return O.place(player,{[id]=1},true,false) end
local o=order()
check(o and o.fee==0 and o.mode=="Pickup","free pickup")
check(O.saveAddress(player,book.addresses[1]) and o.address.office=="near","snapshot")
advance(2)
check(o.state=="AwaitPickup","not collected remotely")
local oldMarkers=getWorldMarkers
local count=0
function getWorldMarkers()
    return {
        addGridSquareMarker=function(_,s)
            check(s==points[100],"correct door")
            count=count+1
            return {}
        end,
        removeGridSquareMarker=function() count=count-1 end
    }
end
local doorSquare=point(100)
local duplicate={state="AwaitPickup",address=o.address}
table.insert(book.list,duplicate)
O.refreshPickups(player)
O.refreshPickups(player)
check(count==1,"shared pickup marker")
table.remove(book.list)
O.refreshPickups(player)
check(count==1,"remaining pickup")
unloaded=true
O.refreshPickups(player)
check(count==0,"unloaded door")
unloaded=false
here=doorSquare
O.refreshPickups(player)
check(count==1,"restored pickup marker")
local n=#inv.items
O.process(player)
O.process(player)
check(#inv.items==n+1 and o.state=="Delivered","single claim")
check(count==0,"marker removed on collection")
getWorldMarkers=oldMarkers
here=points[10]
cfg.LossChance=100
cfg.LossRefund=true
cfg.DelayChance=100
cfg.DelayHours=1
local before=ZBayBank.cash(player)
o=order()
advance(1)
check(O.state(o)=="Delayed","delay")
advance(1)
O.process(player)
check(o.state=="Lost" and ZBayBank.cash(player)==before,"loss refund once")
cfg.LossChance=0
cfg.DelayChance=0
local session={player=player,sq=here,canUse=function() return true end,window=ISPanel:new(0,0,400,300)}
ZBayShop.open(session)
local shop=session.shop
shop.cart[id]=1
shop:showCart()
shop.checkout.click()
local panel=shop.orderPanel
panel.action.click()
check(panel.step==2 and panel.destinations.visible,"delivery step")
panel.mode.click()
panel.mode.click()
check(panel.fast=="EconomyShip","mode switch")
-- Simulate the map projection. The actual renderer is tested in-game.
local oldAdd=ISPanel.addChild
local zoomed=false
local function noop() end
local api={setMapItem=noop,setBoundsFromWorld=noop,setBoolean=noop,resetView=noop,setZoom=noop,
    getCenterWorldX=function() return 20 end,getCenterWorldY=function() return 20 end,
    getZoomF=function() return 18 end,centerOn=function(self,x,y) self.cx=x self.cy=y end,
    uiToWorldX=function(_,x,y) return x end,uiToWorldY=function(_,x,y) return y end,
    worldToUIX=function(_,x,y) return x end,worldToUIY=function(_,x,y) return y end,
    zoomAt=function() zoomed=true end}
UIWorldMap={new=function() return {setX=noop,setY=noop,setWidth=noop,setHeight=noop,getAPIv3=function() return api end} end}
MapItem={getSingleton=noop}
MapUtils={initDefaultMapData=noop,initDefaultStyleV3=noop}
function ISPanel:addChild(child)
    if child.instantiate and child.owner then child:instantiate() end
    oldAdd(self,child)
end
buttons.UI_ZBay_Destinations.click()
local view=panel.addressPanel
check(view.moveWithMouse,"movable addresses")
view:prerender()
local map=view.map
local spans={}
function map:drawRect(x,y,w,h)
    if x<=100 and x+w>100 and y<=21 and y+h>21 then spans.center=w end
    if x<=100 and x+w>100 and y<=27 and y+h>27 then spans.edge=w end
end
view.offices[#view.offices+1]={x=100,y=20,z=0,office="shape"}
map:render()
table.remove(view.offices)
check(spans.center and spans.edge and spans.center>spans.edge,"round map pin")
map:onMouseDown(123,60)
map:onMouseUp(123,60)
check(view.dest.x==123 and view.dest.y==60,"map selection")
view.focusDest.click()
check(api.cx==123.5 and api.cy==60.5,"center on destination")
view.locate.click()
check(api.cx==player:getSquare():getX()+0.5 and view.dest.x==123,"center on player without changing destination")
function map:getMouseX() return 80 end
function map:getMouseY() return 50 end
map:onMouseDown(100,60)
map:onMouseMove()
map:onMouseUp(80,50)
map:onMouseWheel(1)
check(api.cx==40 and view.dest.x==123 and zoomed,"pan without selection and zoom")
map:onMouseDown(100,1)
map:onMouseUp(100,1)
check(view.dest.office=="near","branch pin")
view:save()
check(panel.fee==0 and not panel.addressPanel,"pickup UI")
panel.action.click()
panel.action.click()
panel.action.click()
check(panel.order and panel.order.mode=="Pickup","pickup checkout")
panel.track.click()
panel.addressPanel:prerender()
panel.addressPanel:knoxResize(960,590)
check(panel.addressPanel.map.width==928 and panel.addressPanel.map.height==413,"tracking map maximizes")
check(panel.addressPanel.moveWithMouse and panel.addressPanel.tracking.office=="near","track immutable address")
shop:close()
ZBayShop.openOrders(session)
check(session.orders and not session.shop and session.orders.order==panel.order,"independent orders")
session.orders:prerender()
local history=session.orders
local savedBook=history.book
local fixture={list={}}
for i=1,12 do
    fixture.list[i]={id=i,state=i%2==0 and "Cancelled" or "AwaitPickup",address=panel.order.address,
        fee=0,total=10,owed=0,qty=1,items={[id]=1},eta="12:00"}
end
history.book=fixture
history:select(12)
check(history.picks[1].entry.id==12 and history.pageSize==5,"newest first")
history.prev.click()
check(history.order.id==7,"next group of orders")
history.picks[2].click()
check(history.order.id==6,"select visible order")
history.filterButton.click()
check(#history.matches==6 and history.order.id==11,"active orders")
history.picks[1]:prerender()
fixture.list[9].state="Delivered"
history.filterTick=1
history:prerender()
check(#history.matches==5 and history.order.id==11,"refresh background delivery")
fixture.list[9].state="AwaitPickup"
history.filterButton.click()
check(history.order.id==12 and #history.matches==6,"closed orders")
history:knoxResize(976,600)
check(history.pageSize>5 and not history.prev.enabled,"wide history")
history.filterButton.click()
history.book=savedBook
history:select(#savedBook.list)
session.orders:close()
check(not session.orders,"orders returns to desktop")
local prefs=O.preferences(player)
prefs.card=true
prefs.shipping="EconomyShip"
ZBayShop.open(session)
session.shop.cart[id]=1
session.shop:showCart()
session.shop.checkout.click()
check(session.shop.orderPanel.card and session.shop.orderPanel.fast=="EconomyShip","checkout defaults")
session.shop:close()
local machine,sq=computer(72)
here=sq
menu(machine).on.click():perform()
local desk=buttons[""].target
desk:finishBoot()
desk:launch(desk.icons[1].app)
local store=desk.session.shop
store:showCart()
store.checkout.click()
local checkout=store.orderPanel
checkout.action.click()
buttons.UI_ZBay_Destinations.click()
local mapView=checkout.addressPanel
local task=desk.front
check(task.body==mapView and #desk.frames==1,"nested map in store task")
mapView:choose({x=123,y=60,z=0},true)
task:minimize()
desk:launch(desk.icons[3].app)
check(desk.session.orders and #desk.frames==2,"independent order view with cart")
task.task.click()
check(desk.front==task and task.body==mapView and mapView.dest.x==123 and store.cart[id]==1,"map and cart restored")
mapView:close()
check(task.body==checkout,"back to checkout")
checkout:close()
check(task.body==store,"back to shop")
task:minimize()
sq.grid=false
Events.OnTick.run()
check(windows==0 and #desk.frames==0,"outage closes minimized and active tasks")
ISPanel.addChild=oldAdd
UIWorldMap=nil
ZBayPostOffices=offices
cfg.LimitedStock=true
return "DELIVERY SOLO PASS"
