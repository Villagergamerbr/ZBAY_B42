local function check(ok,msg) if not ok then error(msg) end end
local cfg=SandboxVars.ZBay42
cfg.ZombieCash=false
local B=ZBayBank
local inv=inventory()
function player:getInventory() return inv end
player.data={}
local personal=B.account(player)
personal.balance=1000
local corpse=inventory()
local zombie={getInventory=function() return corpse end}
local bag=corpse:AddItem("Base.Parcel_ExtraLarge")
local standard=bag.bag:AddItem("Base.CreditCard")
local stolen=corpse:AddItem("Base.CreditCard_Stolen")
local empty=corpse:AddItem("Base.CreditCard")
local issued=corpse:AddItem("Base.CreditCard")
issued:getModData().ZBayIssued=1
local original=ZombRand
local rolls={19,5,149,20,0,4,349}
function ZombRand(max)
    local n=table.remove(rolls,1)
    check(n and n<max,"unexpected roll")
    return n
end
Events.OnZombieDead.run(zombie)
Events.OnZombieDead.run(zombie)
local function ledger(card) return card:getModData().ZBayRecovered end
check(ledger(standard).balance==150 and ledger(stolen).balance==500 and ledger(empty).balance==0,"distribution bounds")
check(not ledger(issued) and #rolls==0,"no reroll or issued card")
cfg.LootCards=false
local extra=corpse:AddItem("Base.CreditCard")
Events.OnZombieDead.run(zombie)
check(not ledger(extra),"disabled")
cfg.LootCards=true
cfg.LootCardFunded=100
cfg.LootCardRare=100
cfg.LootCardCommon=7
cfg.LootCardMax=8
rolls={99,99,0}
Events.OnZombieDead.run(zombie)
check(ledger(extra).balance==8,"rare minimum")
cfg.LootCardMax=3
local capped=corpse:AddItem("Base.CreditCard")
rolls={99,2}
Events.OnZombieDead.run(zombie)
check(ledger(capped).balance==3,"sandbox hard cap")
cfg.LootCardFunded=0
local none=corpse:AddItem("Base.CreditCard")
rolls={0}
Events.OnZombieDead.run(zombie)
check(ledger(none).balance==0,"no funded cards")
ZombRand=original
local store=inv:AddItem("Base.CreditCard")
B.markStoreCard(store)
local revoked=inv:AddItem("Base.CreditCard")
revoked:getModData().ZBayIssued=2
check(#B.foundCards(player,true)==0,"purchased and revoked cards ignored")
local late=inv:AddItem("Base.CreditCard")
late:setName("Cartão de Crédito: Ana D'Ávila")
local machine,area=computer(72)
machine.name="location_business_bank_01_64"
here=area
cfg.LootCardFunded=100
cfg.LootCardCommon=7
cfg.LootCardMax=8
cfg.LootCardRare=100
rolls={99,99,0}
function ZombRand(max)
    local value=table.remove(rolls,1)
    check(value and value<max,"late card rerolled")
    return value
end
menu(machine).atm.click():perform()
local first=buttons.UI_ZBay_Deposit.target
check(first.found==late and first.account.balance==8 and first.selector.selected==2,"unmarked card auto-selected")
check(first.greeting=="Welcome, Ana D'Ávila." and first.selector.options[2]=="Ana D'Ávila","holder label")
first.presets[2].click()
check(first.amount:getText()=="50" and first.account.balance==8 and B.cash(player)==0,"preset only fills input")
first.amount:setText("8")
first.take.click()
check(ledger(late).balance==0 and B.cash(player)==8 and personal.balance==1000,"late withdrawal")
first:close()
menu(machine).atm.click():perform()
first=buttons.UI_ZBay_Deposit.target
check(first.found==late and first.account.balance==0,"empty card reopens without reroll")
first.amount:setText("8")
first.put.click()
check(ledger(late).balance==8 and B.cash(player)==0,"late deposit")
first.tabs[3].click()
check(#first.rows==1 and first.rows[1].delta==-8,"withdrawals filtered")
first.tabs[2].click()
for _,entry in ipairs(first.rows) do check(entry.delta>0,"deposits filtered") end
first:selectAccount(nil)
check(first.filter==1 and first.page==1 and first.amount:getText()=="","switch resets filter and amount")
check(first.greeting=="Welcome, Alex Silva.","personal greeting")
check(first.account==personal and first.selector.selected==1,"manual choice stays selected")
first:close()
ZombRand=original
inv:Remove(late)
inv:Remove(revoked)
inv:Remove(store)
for _,v in ipairs({bag,empty,stolen}) do corpse:Remove(v) inv:AddItem(v) end
check(#B.foundCards(player)==3 and not B.hasCard(player),"nested cards, no personal card")
check(not B.pay(player,1,4) and not B.marketPay(player,1,5) and not B.carPay(player,1,6),"no purchases")
check(not B.move(player,10,true,false,standard),"ATM required")
cfg.BankLimit=20
check(not B.move(player,21,true,true,standard),"bank limit")
cfg.BankLimit=10000
check(not B.move(player,151,true,true,standard),"insufficient")
standard:setName("Credit Card: Jamie Lee")
empty:setName("Credit Card: Jamie Lee")
stolen:setName("Credit Card")
local atm,loc=computer(72)
atm.name="location_business_bank_01_64"
here=loc
menu(atm).atm.click():perform()
local panel=buttons.UI_ZBay_Deposit.target
check(panel.selector and panel.account==personal,"default personal")
check(panel.selector.options[2]~=panel.selector.options[3],"same name, distinct options")
panel:selectAccount(stolen)
check(panel.greeting=="UI_ZBay_Welcome","unnamed card")
panel:selectAccount(standard)
check(panel.greeting=="Welcome, Jamie Lee.","duplicate holder greeting")
panel:prerender()
panel.amount:setText("125")
panel.take.click()
check(B.cash(player)==125 and ledger(standard).balance==25,"withdraw mixed")
panel:selectAccount(empty)
panel.amount:setText("90")
panel.put.click()
check(B.cash(player)==35 and ledger(empty).balance==90 and #ledger(empty).entries==2,"deposit and change")
check(personal.balance==1000 and ledger(stolen).balance==500,"isolated")
panel.amount:setText("5")
inv:Remove(empty)
panel.take.click()
check(panel.account==personal and ledger(empty).balance==90 and B.cash(player)==35 and personal.balance==1000,"missing card cancels")
inv:AddItem(empty)
panel:refresh()
panel:selectAccount(empty)
check(panel.account.balance==90,"return card")
panel:close()
local session={window=ISPanel:new(0,0,10,10)}
ZBayBankPanel.open(player,function() return true end,session)
local desktop=session.bank
desktop:selectAccount(empty)
check(desktop.greeting=="Welcome, Alex Silva.","desktop greeting")
check(not desktop.selector and desktop.account==personal,"no desktop access")
desktop:knoxResize(976,620)
check(desktop.lines>5 and desktop.take.x+desktop.take.width==962,"wide statement")
desktop:prerender()
desktop:close()
check(B.issue(player) and B.pay(player,10,7) and personal.balance==990 and ledger(empty).balance==90,"personal payments preserved")
local oldServer=isServer
function isServer() return true end
local network=corpse:AddItem("Base.CreditCard")
Events.OnZombieDead.run(zombie)
check(not ledger(network) and not B.move(player,1,true,true,empty),"solo only")
isServer=oldServer
cfg.LootCards=false
check(not B.move(player,1,true,true,empty) and #B.foundCards(player)==0,"disabled ATM")
return "LOOT CARDS SOLO PASS"
