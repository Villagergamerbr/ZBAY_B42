local function check(v,msg) if not v then error(msg) end end
local cfg=SandboxVars.ZBay42
local oldRandom=ZombRand
local rolls={}
function ZombRand(max)
    local value=table.remove(rolls,1)
    check(value and value>=0 and value<max,"unexpected loot roll")
    return value
end
local function zombie()
    local z={data={},inv=inventory()}
    function z:getInventory() return self.inv end
    function z:getModData() return self.data end
    return z
end
local function kill(z,values)
    rolls=values
    Events.OnZombieDead.run(z)
    check(#rolls==0,"roll count")
    return z.inv
end
local function count(inv,notes,packs)
    check(inv:getItemCountRecurse("Base.Money")==notes and inv:getItemCountRecurse("Base.MoneyBundle")==packs,"cash totals")
end
cfg.LootCards=false
cfg.ZombieCash=false
count(kill(zombie(),{}),0,0)
cfg.ZombieCash=true
cfg.ZombieCashChance=0
count(kill(zombie(),{}),0,0)
cfg.ZombieCashChance=20
local missed=zombie()
count(kill(missed,{20}),0,0)
count(kill(missed,{}),0,0)
count(kill(zombie(),{19,0}),1,0)
local z=zombie()
count(kill(z,{0,149,99}),50,1)
count(kill(z,{}),50,1)
local native=zombie()
native.inv:AddItem("Base.Parcel_ExtraLarge").bag:AddItem("Base.Money")
count(kill(native,{0}),1,0)
cfg.ZombieCashChance=100
cfg.ZombieCashMin=250
cfg.ZombieCashMax=20
cfg.ZombieBundles=false
count(kill(zombie(),{99,0}),250,0)
cfg.ZombieBundles=true
cfg.ZombieBundleChance=25
count(kill(zombie(),{0,0,25}),250,0)
count(kill(zombie(),{0,0,24}),50,2)
cfg.ZombieBundleChance=100
cfg.ZombieCashMin=500
cfg.ZombieCashMax=500
for i=1,1000 do
    local inv=kill(zombie(),{99,0,99})
    count(inv,0,5)
    check(inv.calls==1,"one batch per zombie")
end
cfg.LootCards=true
cfg.LootCardFunded=0
local both=zombie()
local card=both.inv:AddItem("Base.CreditCard")
count(kill(both,{0,0,0,0}),0,5)
check(card:getModData().ZBayRecovered.balance==0,"cards and money")
cfg.LootCards=false
local O=ZBayOrders
local inv=inventory()
function player:getInventory() return inv end
player.data={}
inv:AddItems("Base.MoneyBundle",10)
local previousSound,previousHalo=getSoundManager,player.setHaloNote
local sound,notice,vol=0,0,0
function getSoundManager()
    return {playUISound=function(_,name)
        check(name=="UIObjectMenuObjectPlace","parcel sound")
        sound=sound+1
        return 77
    end,getUIEmitter=function() return {setVolume=function(_,id,v) vol=v end} end}
end
function player:setHaloNote(msg) notice=notice+1 self.lastNote=msg end
local s=point(81)
setPoint(s)
local function order()
    local o=O.place(player,{["Base.Food1"]=1},false)
    check(o~=nil,"order")
    o.due=0
    return o
end
cfg.DeliveryVolume=35
local a=order()
points[81]=nil
O.process(player)
O.process(player)
check(notice==1 and sound==0 and a.state=="Waiting","waiting once")
points[81]=s
s.blocked=true
O.process(player)
O.process(player)
check(notice==2 and sound==0,"blocked once")
s.blocked=false
O.process(player)
O.process(player)
check(a.state=="Delivered" and notice==3 and sound==1 and vol==0.35,"delivered once")
cfg.DeliveryNotice=false
local b=order()
O.process(player)
check(sound==2 and notice==3,"sound without text")
cfg.DeliverySound=false
cfg.DeliveryNotice=true
cfg.DeliveryStoneChance=100
rolls={99}
local bad=order()
cfg.DeliveryStoneChance=0
s.blocked=true
O.process(player)
s.blocked=false
O.process(player)
O.process(player)
check(bad.stone and bad.state=="Delivered" and sound==2 and notice==5,"stone persists")
check(parcels[#parcels].bag.items[1].id=="Base.Stone2" and string.find(player.lastNote,"StoneReceived"),"stone parcel")
cfg.DeliverySound=true
cfg.DeliveryVolume=0
local good=order()
O.process(player)
check(not good.stone and sound==2 and notice==6,"zero volume")
local before=ZBayBank.cash(player)
local failed=order()
missing="Base.Food1"
O.process(player)
O.process(player)
missing=nil
check(failed.state=="Failed" and ZBayBank.cash(player)==before and notice==7,"failed notice and refund")
cfg.DeliveryVolume=50
local prefs=O.preferences(player)
prefs.muteNotice=true
prefs.muteSound=true
O.notify(player,good)
check(sound==2 and notice==7,"personal mute")
getSoundManager=previousSound
player.setHaloNote=previousHalo
ZombRand=oldRandom
return "LOOT AND DELIVERY PASS"
