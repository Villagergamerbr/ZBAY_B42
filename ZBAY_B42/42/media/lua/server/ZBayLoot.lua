-- Solo and server only. The game transfers the death inventory to the corpse.
require "ZBayEconomy"
if isClient() then return end
local option=ZBayEconomy.option

local function onDeath(zombie)
    if not zombie or not option("ZombieCash",true) then return end
    local chance=option("ZombieCashChance",20)
    if chance<=0 then return end
    local data=zombie:getModData()
    if data.ZBayCashRolled then return end
    data.ZBayCashRolled=true
    if ZombRand(100)>=chance then return end

    local inv=zombie:getInventory()
    if not inv then return end
    -- Preserve money placed by the game or other mods, including wallets.
    if inv:getItemCountRecurse("Base.Money")>0 or inv:getItemCountRecurse("Base.MoneyBundle")>0 then return end
    local lo=option("ZombieCashMin",1)
    local hi=math.max(lo,option("ZombieCashMax",150))
    local amount=lo+ZombRand(hi-lo+1)
    local packs=0
    if amount>=100 and option("ZombieBundles",true) and ZombRand(100)<option("ZombieBundleChance",100) then
        packs=math.floor(amount/100)
    end
    -- Batch creation avoids one Lua/Java call per note.
    if packs>0 then inv:AddItems("Base.MoneyBundle",packs) end
    local notes=amount-100*packs
    if notes>0 then inv:AddItems("Base.Money",notes) end
end

Events.OnZombieDead.Add(onDeath)
