IsoDirections={E=1}
function getScriptManager()
    local function script(n)
        return {getName=function() return n end,getFullName=function() return "Base."..n end,
            getMechanicType=function() return 1 end,getWheelCount=function() return 4 end,
            getPassengerCount=function() return 4 end,getEngineForce=function() return 4000 end,
            getModel=function() return {} end,
            getExtents=function() return {x=function() return 1.8 end,z=function() return 4.7 end} end}
    end
    local a={script("CarNormal"),script("CarNormalBurnt"),script("Trailer")}
    return {getItem=function(self,id)
        if id=="Base.Food1" then return product(id,"Food") end
        if id=="Base.Secret" then return product(id,"Food",true) end
        if id=="Not.AnItem" then return nil end
        return {getActualWeight=function() return 1 end,getDisplayCategory=function() return "Material" end}
    end,getAllVehicleScripts=function()
        return {size=function() return #a end,get=function(_,i) return a[i+1] end}
    end}
end
cars=0
local vehicles={}
function getVehicleById(i) return vehicles[i] end
function player:getNearVehicle() return self.nearCar end
function addVehicleDebug(id,dir,skin,s)
    if noSpawn then return nil end
    cars=cars+1
    local part={condition=100}
    function part:getCondition() return self.condition end
    function part:setCondition(n) self.condition=n end
    function part:getContainerCapacity() return 40 end
    function part:setContainerContentAmount(n) self.fuel=n end
    local car={part=part,vid=cars,key=500+cars}
    vehicles[cars]=car
    function car:getScriptName() return id end
    function car:getKeyId() return self.key end
    function car:getId() return self.vid end
    function car:getSquare() return s end
    function car:repair() end
    function car:getPartCount() return 1 end
    function car:getPartByIndex() return part end
    function car:getPartById() return part end
    function car:updatePartStats() end
    function car:transmitPartCondition() end
    function car:transmitPartModData() end
    function car:createVehicleKey()
        if noKey then return end
        local k=instanceItem("Base.Key")
        k.key=self.key
        function k:getKeyId() return self.key end
        return k
    end
    function car:permanentlyRemove() vehicles[self.vid]=nil cars=cars-1 s.auto=nil end
    s.auto=car
    return car
end
function parking()
    for i=16,24 do
        local s=point(i)
        function s:getVehicleContainer() return self.auto end
    end
    return points[20]
end
