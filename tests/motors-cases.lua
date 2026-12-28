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
here=parking()
mark()
local pc,s=computer(72)
here=s
menu(pc).on.click():perform()
buttons.Motors.click()
local panel=buttons.UI_ZBay_BuyCar.target
panel:prerender()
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
panel.preview=nil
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
s.grid=false
Events.OnTick.run()
check(windows==0,"cleanup")
return "MOTORS SOLO PASS"
