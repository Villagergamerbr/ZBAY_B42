-- Run in a standalone Kahlua environment after ISBaseObject and ISBaseTimedAction.
local function noop() end
require = noop
local function event()
    local e = {}
    e.Add = function(fn) e.run = fn end
    return e
end
local death=event()
local listeners={}
death.Add=function(fn) table.insert(listeners,fn) end
death.run=function(z) for _,fn in ipairs(listeners) do fn(z) end end
Events = {OnZombieDead=death, OnFillWorldObjectContextMenu=event(), OnTick=event(), OnGameStart=event()}
ISPanel = ISBaseObject:derive("Panel")
ISButton = ISBaseObject:derive("Button")
function ISPanel:addChild(button) if button.label then buttons[button.label]=button end end
buttons = {}
function ISButton:new(x,y,w,h,label,target,callback)
    local b = ISBaseObject.new(self)
    b.x,b.y,b.width,b.height=x,y,w,h
    b.label,b.click,b.target = label,function() callback(target,b) end,target
    return b
end
function ISPanel:setVisible(v) self.visible=v end
function ISPanel:removeChild(b) b.detached=true end
function ISPanel:bringToTop() self.raised=true end
function ISPanel:setWidth(w) self.width=w end
function ISPanel:setHeight(h) self.height=h end
ISButton.bringToTop=ISPanel.bringToTop
ISButton.setWidth=ISPanel.setWidth
ISButton.setHeight=ISPanel.setHeight
windows, lights, sounds = 0, 0, 0
function ISPanel:addToUIManager() windows = windows + 1 end
function ISPanel:removeFromUIManager() windows = windows - 1 end
function ISPanel:new(x,y,w,h)
    local p = ISBaseObject.new(self)
    p.width,p.height,p.x,p.y = w,h,x,y
    return p
end
function getText(key,arg)
    if key=="UI_ZBay_WelcomeHolder" then return "Welcome, "..arg.."." end
    return key
end
function getPlayerScreenWidth() return 1280 end
function getPlayerScreenHeight() return 720 end
function getPlayerScreenLeft() return 0 end
getPlayerScreenTop = getPlayerScreenLeft
function getSoundManager() return {getUIEmitter=noop,playUISound=function() sounds=sounds+1 end} end
function getCell() return {
    addLamppost=function() lights=lights+1 return {} end,
    removeLamppost=function() lights=lights-1 end
} end
ISWorldObjectContextMenu = {setTest=function() return true end, addToolTip=function() return {} end}
ISTimedActionQueue = {add=function(a) action=a end,
    getTimedActionQueue=function() return {onCompleted=noop,resetQueue=noop} end}
ISLogSystem = {logAction=noop}
player = {getPlayerNum=getPlayerScreenLeft, getVehicle=noop, isDead=noop,
    setIsFarming=noop, getSquare=function() return here end}
function getSpecificPlayer() return player end
function computer(n)
    local s = {grid=true,isFree=noop}
    function s:getX() return self.x or 0 end
    s.getY,s.getZ = getPlayerScreenLeft,getPlayerScreenLeft
    function s:canReachTo() return true end
    function s:hasGridPower() return self.grid end
    function s:isOutside() return self.outside end
    function s:haveElectricity() return self.generator end
    local o = {name="appliances_com_01_" .. n, index=0}
    function o:getSquare() return s end
    function o:getObjectIndex() return self.index end
    function o:getSprite() return self end
    function o:getName() return self.name end
    function o:setSpriteFromName(v) self.name=v end
    function s:getObjects() return {size=function() return 1 end,get=function() return o end} end
    return o,s
end
function menu(o,test)
    local c = {}
    function c:addOption(label,p,fn,obj,mode)
        self[mode]={click=function() fn(p,obj,mode) return action end}
        return self[mode]
    end
    return c,Events.OnFillWorldObjectContextMenu.run(0,c,{o,o},test)
end

function ISButton:setVisible(v) self.visible=v end
function ISButton:setX(x) self.x=x end
function ISButton:setY(y) self.y=y end
function ISButton:setCapture(v) self.captured=v end
ISPanel.setX=ISButton.setX
ISPanel.setY=ISButton.setY
ISPanel.setCapture=ISButton.setCapture
clockMS=0
function getTimestampMs() return clockMS end
function getTexture(path) return path end
function ISButton:setEnable(v) self.enabled=v end
function ISButton:setTitle(v) self.title=v end
ISComboBox = ISBaseObject:derive("Combo")
ISComboBox.setVisible = noop
function ISComboBox:addOption(label)
    self.options=self.options or {}
    table.insert(self.options,label)
end
function ISComboBox:clear() self.options={} end
ISComboBox.setEnabled = noop
ISTextEntryBox = ISBaseObject:derive("Search")
ISTextEntryBox.setVisible = noop
ISTextEntryBox.unfocus = noop
ISTextEntryBox.setMaxTextLength = noop
function ISTextEntryBox:getText() return self.text or "" end
UIFont = {Small=1,Medium=2}
function getTextManager() return {getFontHeight=function() return 16 end} end
getTextOrNull = noop
tryGetTexture = noop
function player:getDescriptor()
    return {getFullname=function() return "Alex Silva" end}
end
function player:getInventory()
    return {getItemCountRecurse=function(_,id)
        if id=="Base.Money" then return self.cash or 0 end return 0
    end}
end
function product(id,category,hidden,obsolete)
    return {getFullName=function() return id end, getModuleName=function() return "Base" end,
        getActualWeight=function() return 1 end,getDisplayName=function() return "Item "..id end, getDisplayCategory=function() return category end,
        isHidden=function() return hidden end, getObsolete=function() return obsolete end,
        getIcon=noop,getIconsForTexture=noop,
        getItemType=function() return {getTranslationName=function() return "Kind" end,
            toString=function() return "Normal" end} end}
end
function getAllItems()
    local items={product("Example.Mod[1]","Tools"),product("Base.Money","Junk"),
        product("Base.Secret","Tools",true),product("Base.Old","Tools",false,true),
        product("Example.Mod[1]","Tools")}
    for i=1,5000 do table.insert(items,product("Base.Food"..i,"Food")) end
    return {size=function() return #items end,get=function(_,i) return items[i+1] end}
end

ISPanel.prerender=noop
ISPanel.drawRect=noop
function ISPanel:drawText(str,x,y,r,g,b,a,font)
    if type(str)~="string" or type(x)~="number" or type(y)~="number" then
        error("drawText expects text, x, y")
    end
end
ISPanel.drawTextCentre=noop
ISPanel.drawTextRight=noop
ISButton.drawRect=ISPanel.drawRect
ISButton.drawText=ISPanel.drawText
ISButton.drawTextCentre=ISPanel.drawTextCentre
ISPanel.drawTextureScaled=noop
ISButton.drawTextureScaled=noop
ISPanel.setStencilRect=noop
ISPanel.clearStencilRect=noop
function isClient() return false end
function isServer() return false end
Events.EveryTenMinutes=event()
function getNumActivePlayers() return 1 end
local time=0
function advance(n) time=time+n Events.EveryTenMinutes.run() end
function getGameTime()
    return {getWorldAgeHours=function() return time end,getYear=function() return 1999 end,
        getMonth=function() return 11 end,getDay=function() return 30 end,getTimeOfDay=function() return 23.5 end}
end
local oldCell=getCell
function getCell()
    local c=oldCell()
    function c:getGridSquare(x,y,z)
        if not unloaded then return points[x] end
    end
    return c
end
player.Say=noop
player.setHaloNote=noop
function player:getModData() return self.data end
player.data={}
function getWorldMarkers()
    return {addGridSquareMarker=function() return {} end,removeGridSquareMarker=noop}
end
local nextID=0
function instanceItem(id)
    if id==missing then return nil end
    nextID=nextID+1
    local item={id=id,num=nextID,meta={}}
    function item:getID() return self.num end
    function item:getModData() return self.meta end
    function item:getActualWeight() return weight or 1 end
    function item:getFullType() return self.id end
    function item:getWorldItem() return self.world end
    function item:getContainer() return self.owner end
    function item:getName() return self.name end
    function item:setName(name) self.name=name end
    function item:getInventory() return self.bag end
    if id=="Base.Parcel_ExtraLarge" or id=="ZBY.FreightCrate" then item.bag=inventory() end
    return item
end
function inventory()
    local inv={items={}}
    function inv:AddItem(item)
        if type(item)=="string" then item=instanceItem(item) end
        table.insert(self.items,item)
        item.owner=self
        return item
    end
    function inv:AddItems(id,n)
        self.calls=(self.calls or 0)+1
        for i=1,n do self:AddItem(id) end
    end
    function inv:Remove(item)
        if item.locked then return end
        for i,v in ipairs(self.items) do
            if v==item then table.remove(self.items,i) item.owner=nil return end
        end
    end
    function inv:RemoveAll(id,n)
        local keep,batch={},{}
        for _,v in ipairs(self.items) do
            if v.id==id and not v.locked and #batch<n then
                batch[#batch+1]=v
                v.owner=nil
            else keep[#keep+1]=v end
        end
        self.items=keep
        self.batches=(self.batches or 0)+1
        return {size=function() return #batch end,get=function(_,i) return batch[i+1] end}
    end
    function inv:contains(item) return item.owner==self end
    function inv:getItemCountRecurse(id) return self:getAllTypeRecurse(id):size() end
    function inv:getAllTypeRecurse(id)
        local a={}
        for i,v in ipairs(self.items) do
            if v.id==id then a[#a+1]=v end
            if v.bag then
                local nested=v.bag:getAllTypeRecurse(id)
                for j=0,nested:size()-1 do a[#a+1]=nested:get(j) end
            end
        end
        return {size=function() return #a end,get=function(_,i) return a[i+1] end}
    end
    return inv
end
points={}
parcels={}
function point(x)
    local _,s=computer(72)
    s.x=x
    s.outside=true
    s.getVehicleContainer=noop
    function s:isFree() return not self.blocked end
    function s:AddWorldInventoryItem(box)
        if string.find(box:getFullType(),".Generator",1,true) then return box end
        table.insert(parcels,box)
        box.world=self
        return box
    end
    points[x]=s
    return s
end
function setPoint(s)
    here=s
    local c={}
    function c:addOption(label,p,fn) self[label]=function() fn(p) end end
    ZBayOrders.context(0,c,false)
    c.UI_ZBay_Mark()
    ZBayOrders.context(0,c,false)
    c["UI_ZBay_ConfirmMark "..s.x..", 0, 0"]()
end

ISTextEntryBox.setOnlyNumbers=noop
function ISTextEntryBox:setText(text) self.text=text end

local serverListeners={}
Events.OnServerCommand={
    Add=function(fn) table.insert(serverListeners,fn) end,
    run=function(module,cmd,data)
        for _,fn in ipairs(serverListeners) do fn(module,cmd,data) end
    end
}
Events.OnClientCommand=event()
function getItemNameFromFullType(id) return id end
local create=instanceItem
function instanceItem(id)
    local item=create(id)
    if not item then return end
    function item:getScriptItem() return {getDisplayCategory=function() return "Material" end} end
    function item:getCondition() return self.hp or 10 end
    function item:setCondition(n) self.hp=n end
    function item:getConditionMax() return 10 end
    function item:getCategory() return self.id=="Base.Nails" and "Item" or "Other" end
    function item:getUses() return 1 end
    function item:isFavorite() return self.fav end
    for _,key in ipairs({"isEquipped","isCustomName","isCustomWeight","isCustomColor","hasModData","isFluidContainer","IsDrainable","IsWeapon","isWet","haveExtraItems","isInfected","isBloody","isBroken"}) do
        item[key]=noop
    end
    return item
end
local oldInventory=inventory
function inventory()
    local inv=oldInventory()
    function inv:getItems()
        return {size=function() return #self.items end,get=function(_,i) return self.items[i+1] end}
    end
    return inv
end

worldEconomy={}
ModData={get=function() return worldEconomy end,getOrCreate=function() return worldEconomy end}

function ZombRand(max) return math.min(7,max-1) end

for _,cls in ipairs({ISComboBox,ISTextEntryBox}) do
    cls.setX,cls.setY=ISPanel.setX,ISPanel.setY
    cls.setWidth,cls.setHeight=ISPanel.setWidth,ISPanel.setHeight
end
ISButton.drawTextureScaledAspect2=noop
ISButton.setStencilRect=noop
ISButton.clearStencilRect=noop

ISTextEntryBox.bringToTop=ISPanel.bringToTop
