local function check(ok,m) if not ok then error(m) end end
local R=ZBayDiagnostics
local oldData,oldGet,oldHere=player.data,ModData.get,here
local db={}
ModData.get=function() return db end
player.data={}
check(#R.scan(player)==0 and not player.data.ZBayBank and not player.data.ZBayOrders,"read-only scan")
player.data.ZBayOrders={list={false,{state="Preparing"}},address={x=-5}}
ZBayOrders.process(player)
check(#R.scan(player)==3,"malformed orders")
check(R.apply(player,R.scan(player)[1]) and not player.data.ZBayOrders.address,"archive invalid active destination")
local book={addresses={{x=-1,y=5,z=0},{x=10,y=0,z=0}},list={}}
local bank={balance=10,entries={{balance=10,delta=5},{balance=5,delta=5}}}
player.data={ZBayOrders=book,ZBayBank=bank}
local function find(code)
    for _,v in ipairs(R.scan(player)) do if v.code==code then return v end end
end
local windowsBefore=windows
local session={player=player,window=ISPanel:new(0,0,500,300),canUse=function() return true end}
R.open(session)
local panel=session.settings
check(panel.moveWithMouse,"movable settings")
panel:tab("Shop")
buttons.UI_ZBay_DiagPayment.click()
buttons.UI_ZBay_DiagShipping.click()
buttons.UI_ZBay_DiagNotice.click()
buttons.UI_ZBay_DiagSound.click()
local prefs=ZBayOrders.preferences(player)
check(prefs.card and prefs.shipping=="Fast" and prefs.muteNotice and prefs.muteSound,"personal preferences")
panel:prerender()
panel:tab("Report")
panel.fix.click()
check(#book.addresses==2 and panel.confirm,"preview only")
panel.fix.click()
check(#book.addresses==1 and book.addresses[1].x==10 and book.invalidAddresses[1].x==-1,"archive invalid only")
panel:prerender()
panel:close()
check(windows==windowsBefore and not session.settings,"close settings")
bank.balance=20
check(not R.apply(player,find("Ledger")) and bank.balance==20,"no financial changes")
bank.balance=10
local door=ZBayPostOffices[1]
book.address={office=door.office,x=0,y=0,z=0}
check(R.apply(player,find("Door")) and book.address.x==door.x,"repair office")
db.stock={["Base.Food1"]={left=8,cap=6,sold=-1,period=0}}
local stale=find("Stock")
local stock=db.stock["Base.Food1"]
stock.left=6
check(not R.apply(player,stale),"reject stale preview")
stock.left=8
local oldClient=isClient
isClient=function() return true end
check(not R.apply(player,stale) and stock.left==8,"MP read only")
isClient=oldClient
check(R.apply(player,find("Stock")) and stock.left==6 and stock.sold==0 and db.stockRev==1,"clamp")
local o={id=1,qty=1,total=10,due=0,state="Blocked",address={x=451,y=0,z=0},items={["Not.AnItem"]=1}}
book.list[1]=o
check(find("Missing") and not find("Late"),"removed mod")
o.items={["Base.Food1"]=1}
check(find("Away"),"unloaded")
here=point(451)
here.blocked=true
check(find("Blocked"),"blocked")
here.blocked=false
local retry=find("Late")
local before=#parcels
check(R.apply(player,retry) and o.state=="Delivered","recover pending order")
check(not R.apply(player,retry) and #parcels==before+1 and bank.balance==10,"no duplication")
o.state="Waiting"
ZBayOrders.process(player)
check(#parcels==before+1 and find("Format"),"received flag prevents replay")
o.state="Failed"
check(find("Failed") and not R.apply(player,retry),"never replay closed orders")
-- A saved order from the old crate must recover once, without a second payment.
local generator={id=2,qty=1,total=100,due=0,state="Blocked",address=o.address,items={["Base.Generator"]=1}}
book.list[2]=generator
local pending=find("Late")
local oldWeight=weight
weight=40
check(pending and R.apply(player,pending) and generator.state=="Delivered","retry generator delivery")
local crate=parcels[before+2]
check(crate and crate:getFullType()=="ZBY.FreightCrate" and crate:getName()=="ZBAY #2","numbered freight crate")
check(crate:getInventory().items[1]:getFullType()=="Base.Generator","generator inside")
ZBayOrders.process(player)
check(not R.apply(player,pending) and #parcels==before+2 and bank.balance==10,"no duplicate or charge")
local timed={id=3,qty=1,total=100,due=0,state="Transit",address=o.address,items={["Base.Generator_Yellow"]=1}}
book.list[3]=timed
ZBayOrders.process(player)
check(timed.state=="Delivered" and timed.received and parcels[before+3]:getWorldItem()==here,"scheduled crate reaches ground")
check(parcels[before+3]:getInventory().items[1]:getFullType()=="Base.Generator_Yellow","ordered variant preserved")
weight=oldWeight
player.data,ModData.get,here=oldData,oldGet,oldHere
return "DIAGNOSTICS PASS"
