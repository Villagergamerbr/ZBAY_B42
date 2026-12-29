local function check(ok,m) if not ok then error(m) end end
local D=ZBayMotors
local row=D.catalog().rows[1]
check(#D.catalog().rows==1 and row.capacity==55,"catalog")
SandboxVars.ZBay42.CarStandard=200
local inv=inventory()
player.data={}
function player:getInventory() return inv end
local function request(t) return D.request(player,t) end
local a={op="buy",id="Base.CarNormal",price=200,seq=0,used=false}
check(request(a).msg=="CarMarkHelp","missing parking")
here=parking()
local function mark() a.seq=request({op="mark"}).seq end
mark()
check(request(a).msg=="Short","no funds")
for i=1,4 do inv:AddItem("Base.MoneyBundle") end
mark()
points[19].blocked=true
check(request(a).msg=="CarBlocked","obstruction")
points[19].blocked=false
mark()
noKey=true
check(request(a).msg=="CarFailed" and cars==0,"rollback")
noKey=false
mark()
noSpawn=true
check(request(a).msg=="CarBlocked" and ZBayBank.cash(player)==400,"spawn failed")
noSpawn=false
mark()
check(request(a).msg=="CarDelivered" and cars==1 and ZBayBank.cash(player)==200,"cash purchase")
check(request(a).msg=="CarQuote" and cars==1,"duplicate")
check(inv:getItemCountRecurse("Base.Key")==1,"key")
local car=here.auto
player.nearCar=car
local oldSay=player.Say
function player:Say(msg) self.message=msg end
menu((computer(72))).selectKey.click()
local sel=request({op="view"})
check(sel.selected and sel.selected.vehicle==car:getId() and string.find(player.message,"KeySelected"),"identify car")
player.nearCar=nil
player.Say=oldSay
local buyKey={op="duplicate",seq=sel.seq,vehicle=car:getId(),price=1}
check(request(buyKey).msg=="KeyInvalid","reject altered price")
buyKey.price=50
car.key=1000
check(request(buyKey).msg=="KeyInvalid","changed vehicle")
car.key=501
noKey=true
check(request(buyKey).msg=="CarFailed" and ZBayBank.cash(player)==200,"key failure no charge")
noKey=false
check(request(buyKey).msg=="KeyIssued" and ZBayBank.cash(player)==150,"replacement key")
check(request(buyKey).msg=="KeyInvalid" and ZBayBank.cash(player)==150,"one charge")
check(inv:getItemCountRecurse("Base.Key")==2,"two matching keys")
here=parking()
mark()
local pc,s=computer(72)
here=s
menu(pc).on.click():perform()
local camera={}
ISUI3DScene={}
function ISUI3DScene:new()
    local s={javaObject={}}
    s.setX,s.setY=ISPanel.setX,ISPanel.setY
    s.setWidth,s.setHeight=ISPanel.setWidth,ISPanel.setHeight
    function s:initialise() end
    function s:instantiate() end
    function s:setCapture(on) camera.capture=on end
    function s:setView(mode) camera.mode=mode end
    function s:setVisible(on) camera.visible=on end
    function s.javaObject:fromLua1(op,v)
        if op=="setZoom" then camera.zoom=v end
        if op=="zoom" then error("cursor-relative zoom") end
    end
    function s.javaObject:fromLua2(op,obj,id)
        if op=="dragView" then error("preview panned") end
        if op=="setVehicleScript" then camera.model=id end
    end
    function s.javaObject:fromLua3(op,x,y,z)
        if op=="setViewRotation" then camera.pitch=x camera.yaw=y camera.roll=z end
    end
    return s
end
buttons["Muldraugh Motors"].click()
local panel=buttons.UI_ZBay_BuyCar.target
panel:prerender()
local scene=panel.preview
check(scene and camera.mode=="UserDefined" and camera.yaw==270 and camera.pitch==0,"left view")
check(camera.visible and camera.model==row.id and camera.zoom==4,"model loaded")
check(not scene:onMouseMove(120,90) and camera.yaw==270,"hover")
check(scene:onMouseDown(100,90) and camera.capture,"capture left drag")
scene:onMouseMove(120,0)
check(camera.yaw==0,"front")
scene:onMouseMove(120,0)
check(camera.yaw==90,"right")
scene:onMouseMove(120,0)
check(camera.yaw==180,"back")
scene:onMouseMove(0,200)
check(camera.pitch==90 and camera.zoom<4,"roof")
scene:onMouseMoveOutside(0,-300)
check(camera.pitch==-90 and camera.roll==0,"underside")
scene:onMouseUpOutside()
check(not camera.capture and not scene:onMouseMove(1,1),"release outside")
scene:onMouseDown(20,30)
scene:onMouseMove(-840,100)
scene:onMouseUp()
check(camera.pitch==0 and camera.yaw==270 and not camera.capture,"reverse wrap")
scene:onMouseWheel(-1)
check(camera.zoom==5,"centered wheel zoom")
panel.reset.click()
check(camera.zoom==4 and camera.yaw==270 and camera.pitch==0,"reset camera")
local frame=panel.knoxFrame
local initial=scene.width
frame:toggle()
check(scene.width>initial and scene.height>220,"maximize preview")
frame:toggle()
check(scene.width==initial,"restore preview")
panel.confirm=true
panel.search:setText("no such car")
panel:prerender()
check(not panel.row and not panel.buy.enabled and not panel.confirm and not camera.visible,"empty filter clears purchase")
panel.search:setText("carnorm")
panel:prerender()
check(panel.row and panel.row.id==row.id and camera.visible,"live model search")
panel.classButton.click()
check(panel.kind==1 and #panel.rows==1,"standard class")
panel.classButton.click()
check(panel.kind==2 and not panel.row,"heavy class")
panel.clear.click()
check(panel.row and panel.kind==0 and panel.search:getText()=="","reset filters")
panel.sortButton.click()
panel.sortButton.click()
check(panel.sortMode==3 and panel.row,"price sorting")
panel.clear.click()
-- Exercise the real arrow callbacks, including the preview update.
local original=panel.rows
local shown
panel.preview={
    javaObject={fromLua2=function(_,op,object,id) shown=id end},
    setVisible=function(self,v) self.visible=v end
}
panel.rows={}
for i=1,152 do panel.rows[i]={id="Base.Test"..i} end
panel:select(1)
local function arrow(key,index)
    buttons[key].click()
    check(panel.index==index and panel.row==panel.rows[index],
        "expected vehicle "..index..", got "..tostring(panel.index))
    check(panel.preview.visible and shown==panel.row.id,"preview follows selection")
end
panel.confirm=true
arrow("<",152)
check(not panel.confirm,"clear confirmation when changing vehicle")
arrow("<",151)
arrow(">",152)
arrow(">",1)
panel.rows=original
panel:select(1)
arrow("<",1)
arrow(">",1)
panel.preview=scene
buttons.UI_ZBay_ShowUsed.click()
buttons.UI_ZBay_UseCard.click()
local acc=ZBayBank.account(player)
acc.balance=500
panel.buy.click()
panel.buy.click()
check(panel.note=="UI_ZBay_NeedCard" and cars==1,"card required")
ZBayBank.issue(player)
panel.buy.click()
panel.buy.click()
check(acc.balance==380 and cars==2 and points[20].auto.part.condition==70,"card and wear")
check(points[20].auto.part.fuel==10 and acc.entries[1].kind=="CarPayment","fuel receipt")
local saved=here
here=points[20]
request({op="selectKey",vehicle=here.auto:getId()})
here=saved
panel:send("view")
panel:send("duplicate")
check(panel.keyConfirm and acc.balance==380,"price before confirmation")
panel:send("duplicate")
check(acc.balance==330 and acc.entries[1].kind=="KeyPayment","key card payment")
scene:onMouseDown(10,10)
s.grid=false
Events.OnTick.run()
check(not camera.capture,"release capture on shutdown")
check(windows==0,"cleanup")
return "MOTORS SOLO PASS"
