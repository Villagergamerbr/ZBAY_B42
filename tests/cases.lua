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
check(shop.pages>1 and shop.qty==0,"launch")
shop:prerender()
shop.nextPage.click()
check(shop.page==2,"pagination")
shop.search.text="EXAMPLE."
buttons.UI_ZBay_Search.click()
check(#shop.rows==1 and shop.page==1,"search resets page")
shop.controls[1].plus.click()
shop.controls[1].plus.click()
check(shop.qty==2 and shop.amount==2*shop.rows[1].price,"line total")
shop.toggle.click()
shop:prerender()
shop.controls[1].minus.click()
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
shop.toggle.click()
shop.controls[1].minus.click()
check(shop.amount==0 and #shop.rows==0 and not shop.verify.enabled,"remove final unit")
shop:prerender()
sq.grid=false
tick()
check(windows==0 and lights==0,"power loss in shop")
return "PASS"
