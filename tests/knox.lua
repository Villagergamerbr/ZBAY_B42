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
d.session.shop:close()
stop()
d=start()
check(not d.boot and d.icons[1].slot==5,"saved layout and skip")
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
d.session.shop:close()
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
