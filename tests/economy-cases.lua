local function check(v,msg) if not v then error(msg) end end
local E=ZBayEconomy
local cfg=SandboxVars.ZBay42
local id="Base.Food1"
check(not E.canEdit(player) and E.price("Base.Avocado","Food")==3,"defaults")
cfg.ItemMin=30
cfg.ItemMax=20
check(E.price(id,"Food")==30,"reversed limits")
cfg.ItemMin=1
cfg.ItemMax=100
cfg.Variation=50
local oldTime=getGameTime
local day=27
function getGameTime()
    local t=oldTime()
    t.getDay=function() return day end
    return t
end
local stamp=E.stamp()
local price=E.price("Base.Axe","Weapon")
check(E.price("Base.Axe","Weapon")==price,"same day")
day=28
check(E.stamp()~=stamp and price~=E.price("Base.Axe","Weapon"),"midnight")
cfg.EconomyEditor=true
local pc,sq=computer(72)
menu(pc).on.click():perform()
buttons.UI_ZBay_Economy.click()
local panel=buttons.UI_ZBay_SaveRule.target
panel.search:setText(id)
panel:filter()
panel:prerender()
check(panel.row.id==id,"filter")
panel.price:setText("72")
panel.stock:setText("6")
panel.sale.click()
panel.buy.click()
panel:save(false)
check(not E.sellable(id) and E.price(id)==72,"manual override")
local db=E.data()
check(db.stock[id] and db.stock[id].left==6,"editor sets stock")
check(db.version==1 and db.revision==1,"revision")
check(not ZBayCatalog.total(ZBayCatalog.load(),{[id]=1}),"blocked checkout")
check(#ZBayCatalog.filter(ZBayCatalog.load(),nil,nil,"",{[id]=1})==0,"hidden")
worldEconomy={}
check(E.sellable(id) and E.price(id,"Food")<10,"other world")
worldEconomy=db
check(E.price(id)==72,"restored")
panel:save(true)
check(E.sellable(id) and not db.items[id] and not db.stock[id],"reset")
buttons.UI_ZBay_SwapGroup.click()
panel.price:setText("400")
panel:save(false)
local row=panel.row
check(ZBayMotors.price(row,false)==400 and ZBayMotors.price(row,true)==240,"used discount")
panel.buy.click()
panel:save(false)
panel:close()
buttons["Muldraugh Motors"].click()
local motor=buttons["Muldraugh Motors"].target.session.motors
check(#motor.rows==0 and not motor.row,"empty dealer")
motor:prerender()
motor:close()
ZBayShop.open(panel.session)
local shop=panel.session.shop
shop.controls[1].plus.click()
shop.checkout.click()
local before=ZBayBank.cash(player)
day=29
shop.orderPanel:submit()
check(not shop.orderPanel and shop.status=="UI_ZBay_Reprice" and ZBayBank.cash(player)==before,"stale checkout")
shop:close()
local inv=inventory()
function player:getInventory() return inv end
inv:AddItem("Base.Nails")
local M=ZBayMarket
local v=M.request(player,{op="view",tab="sell"})
local l=M.request(player,{op="list",tab="mine",n=1,key=v.rows[1].key,price=80,seq=v.seq})
db.items["Base.Nails"]={noSale=true}
local mine=M.request(player,{op="view",tab="mine"})
check(mine.rows[1].expired,"blocked listing")
local refunded=M.request(player,{op="cancel",id=l.rows[1].id,tab="mine",seq=mine.seq})
check(refunded.msg=="Returned" and #inv.items==1,"recover blocked listing")
db.items["Base.Nails"]=nil
cfg.Variation=0
cfg.Resale=50
check(ZBayMarket.quote({item="Base.Nails",hp=10,max=10},10,0)==5,"resale")
sq.grid=false
Events.OnTick.run()
getGameTime=oldTime
return "ECONOMY SOLO PASS"
