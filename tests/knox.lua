local function check(ok,msg) if not ok then error(msg) end end
local obj,s=computer(72)
here=s
local oldData=player.data
player.data={}
SandboxVars={ZBay42={EconomyEditor=true}}
local function start()
    menu(obj).on.click():perform()
    return buttons[""].target
end
local function stop()
    buttons.UI_ZBay_Off.click()
    action:perform()
    check(windows==0 and lights==0,"desktop shutdown")
end
local d=start()
d:prerender()
check(d.boot and d.cover,"boot on cold start")
d.cover:prerender()
clockMS=1400
d.cover:prerender()
clockMS=2500
d.cover:prerender()
check(not d.boot and not d.cover.visible,"startup completed")
for _,b in ipairs(d.icons) do b:prerender() end
d.start.click()
d:prerender()
for _,b in ipairs(d.menuButtons) do b:prerender() end
check(d.start.latched and not d.icons[1].visible,"start menu")
buttons.Knox_plain.click()
buttons.Knox_skipBoot.click()
check(d.prefs.plain and d.prefs.skipBoot,"personal desktop preferences")
d.start.click()
local icon=d.icons[1]
function d:getMouseX() return self.sx+self.cellW+40 end
function d:getMouseY() return self.sy+35 end
icon:onMouseDown(30,30)
icon:onMouseMove(1,0)
icon:onMouseUp(30,30)
check(icon.slot==5 and not icon.captured and not d.session.shop,"drag without opening")
icon:onMouseDown(20,20)
icon:onMouseUp(20,20)
check(not d.session.shop,"first click selects")
clockMS=2700
icon:onMouseDoubleClick(20,20)
icon:onMouseUp(20,20)
check(d.session.shop~=nil,"second click opens")
local shop=d.session.shop
local sf=d.front
local count=#shop.rows
check(shop.basket==false and shop.checkout.visible==false and shop.up.visible==false,"cart starts hidden with booleans")
check(shop.width==720 and shop.height==490,"compact shop")
local activeColor=shop.go.color
local width=shop.controls[1].open.width
shop.go.click()
check(shop.go.color~=activeColor and shop.go.hoverColor~=activeColor and not shop.filtersOpen and not shop.flags.favorite.visible and shop.controls[1].open.width>width,"collapse search")
shop.go.click()
check(shop.go.color==activeColor and shop.filtersOpen and shop.flags.favorite.visible and shop.controls[1].open.width==width,"restore search")
check(count>4900,"large catalog")
shop:onMouseWheel(count)
check(shop.controls[shop.capacity].row==shop.rows[count],"last item reachable")
shop:onMouseWheel(-count)
local id=shop.rows[1].id
shop.controls[1].mark.click()
shop.flags.favorite.click()
check(#shop.rows==1 and shop.rows[1].id==id,"favorite filter")
shop.controls[1].open.click()
shop.controls[1].open:prerender()
check(shop.detail.id==id and shop.saved.recent[1]==id,"view product")
shop.quantity:setText("1000")
shop.apply.click()
check(shop.qty==0,"invalid quantity")
shop.quantity:setText("1")
shop.apply.click()
check(shop.qty==1 and shop.weight==1,"typed quantity")
check(shop.checkout.visible==false and shop.clear.visible==false,"no floating cart buttons after apply")
local testId="Base.Generator"
local old=shop.data.byId[testId]
shop.data.byId[testId]={id=testId,name="Generator",weight=40,price=100,regular=100,left=2}
shop.cart[testId]=1
shop:sync()
check(not shop.checkout.enabled and shop.parcelError=="GeneratorAlone","mixed cart rejected")
shop.cart[id]=nil
shop:sync()
check(shop.checkout.enabled and shop.parcelLimit==40 and shop.weight==40,"generator checkout enabled")
shop.data.byId[testId]=old
shop.cart[testId]=nil
shop.cart[id]=1
shop:sync()
check(shop.parcelLimit==20,"ordinary limit restored")
shop.back.click()
shop.toggle.click()
shop.controls[1].open:prerender()
shop.controls[1].open.click()
check(shop.apply.x+shop.apply.width<shop.back.x and shop.back.x+shop.back.width<shop.sideRows[1].open.x,"compact details fit")
shop.back.click()
shop.sideRows[1].open:prerender()
shop.view.click()
shop.controls[1].open:prerender()
check(shop.grid and shop.sideRows[1].row.id==id,"grid with cart")
sf:toggle()
check(shop.width==d.sw-8 and shop.height==d.sh-74,"maximize shop")
sf:toggle()
check(shop.width==shop.restWidth and shop.height==shop.restHeight,"restore shop")
shop.clear.click()
check(shop.qty==1,"confirm clear")
shop.clear.click()
check(shop.qty==0,"clear cart")
shop.home.click()
shop.minimum:setText("999999")
shop:prerender()
check(#shop.rows==0,"minimum filter")
shop.home.click()
shop.recent.click()
check(#shop.rows==1 and shop.rows[1].id==id,"recent")
shop.home.click()
shop.view.click()
shop.search.text="paper"
shop:prerender()
check(#shop.rows==0,"live search")
sf:minimize()
check(sf.minimized and not d.front,"minimized")
d:launch(d.icons[4].app)
local settings=d.session.settings
local cf=d.front
check(settings and #d.frames==2 and cf.id=="Settings","second window")
cf:prerender()
cf.task:prerender()
settings:prerender()
buttons.UI_ZBay_PrefAccent.click()
buttons.UI_ZBay_PrefRemember.click()
buttons.UI_ZBay_PrefSize.click()
check(d.prefs.accent==2 and d.prefs.remember,"customization")
cf:onMouseDown(50,10)
cf:onMouseMove(5,5)
cf:onMouseUp()
check(cf.x>=d.sx and cf.y>=d.sy and d.prefs.positions.Settings,"clamped movement")
cf.maxBtn.click()
check(cf.width==d.sw and cf.height==d.sh-40,"maximized")
cf.maxBtn.click()
check(cf.width==settings.width+8,"restored size")
sf.task.click()
check(d.front==sf and not sf.minimized and shop.search.text=="paper","state restored")
d:launch(d.icons[1].app)
check(#d.frames==2 and d.session.shop==shop,"single instance")
cf.exitBtn.click()
check(#d.frames==1 and d.front==sf,"close background window")
shop:close()
stop()
d=start()
check(d.width==936 and not d.boot and d.icons[1].slot==5,"saved layout and skip")
d.start.click()
buttons.UI_ZBay_KnoxArrange.click()
check(d.icons[1].slot==1,"restore layout")
d.start.click()
buttons.Knox_skipBoot.click()
buttons.Knox_singleClick.click()
buttons.Knox_Settings.click()
check(d.session.settings and not d.start.latched,"launch settings from start")
d.session.settings:close()
buttons.UI_ZBay_Close.click()
menu(obj).open.click():perform()
d=buttons[""].target
check(not d.boot,"warm reopen")
d.icons[1]:onMouseDown(10,10)
d.icons[1]:onMouseUp(10,10)
check(d.session.shop,"single click option")
check(d.session.shop.saved.favorites[id],"favorites survive reopening")
d.session.shop:close()
d:launch(d.icons[2].app)
local bank=d.session.bank
bank.presets[3].click()
d.front:toggle()
check(bank.width==d.sw-8 and bank.amount:getText()=="100","bank input on maximize")
d.front:toggle()
check(bank.width==bank.restWidth and bank.amount:getText()=="100","bank input on restore")
bank:close()
d.prefs.sort=2
d:launch(d.icons[1].app)
local items=d.session.shop.rows
for i=2,#items do check(items[i-1].price<=items[i].price,"ascending price") end
d.prefs.sort=3
d.session.shop:refresh(true)
items=d.session.shop.rows
for i=2,#items do check(items[i-1].price>=items[i].price,"descending price") end
stop()
player.data={}
d=start()
check(d.boot and not d.prefs.plain,"new character defaults")
d.cover.click()
check(not d.boot,"manual skip")
stop()
d=start()
s.grid=false
Events.OnTick.run()
check(windows==0 and lights==0,"power loss during boot")
player.data=oldData
return "KNOXOS PASS"
