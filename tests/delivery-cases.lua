local function check(ok,m) if not ok then error(m) end end
local D,O=ZBayDelivery,ZBayOrders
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
here=point(100)
local n=#inv.items
O.process(player)
O.process(player)
check(#inv.items==n+1 and o.state=="Delivered","single claim")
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
view:prerender()
local map=view.map
map:render()
map:onMouseDown(123,60)
map:onMouseUp(123,60)
check(view.dest.x==123 and view.dest.y==60,"map selection")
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
check(panel.order and panel.order.mode=="Pickup","pickup checkout")
panel.track.click()
check(panel.addressPanel.tracking.office=="near","track immutable address")
shop:close()
ISPanel.addChild=oldAdd
UIWorldMap=nil
ZBayPostOffices=offices
cfg.LimitedStock=true
return "DELIVERY SOLO PASS"
