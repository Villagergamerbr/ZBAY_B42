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
return "PASS"
