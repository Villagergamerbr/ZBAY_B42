-- Run in a standalone Kahlua environment after ISBaseObject and ISBaseTimedAction.
local function noop() end
require = noop
local function event()
    local e = {}
    e.Add = function(fn) e.run = fn end
    return e
end
Events = {OnFillWorldObjectContextMenu=event(), OnTick=event(), OnGameStart=event()}
ISPanel = ISBaseObject:derive("Panel")
ISButton = ISBaseObject:derive("Button")
function ISPanel:addChild(button) if button.label then buttons[button.label]=button end end
buttons = {}
function ISButton:new(x,y,w,h,label,target,callback)
    local b = ISBaseObject.new(self)
    b.label,b.click,b.target = label,function() callback(target) end,target
    return b
end
ISPanel.setVisible = noop
windows, lights, sounds = 0, 0, 0
function ISPanel:addToUIManager() windows = windows + 1 end
function ISPanel:removeFromUIManager() windows = windows - 1 end
function ISPanel:new(x,y,w,h)
    local p = ISBaseObject.new(self)
    p.width,p.height = w,h
    return p
end
function getText(key) return key end
function getPlayerScreenWidth() return 1280 end
function getPlayerScreenHeight() return 720 end
function getPlayerScreenLeft() return 0 end
getPlayerScreenTop = getPlayerScreenLeft
function getSoundManager() return {playUISound=function() sounds=sounds+1 end} end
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
    local s = {grid=true}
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

ISButton.setVisible = noop
function ISButton:setEnable(v) self.enabled=v end
function ISButton:setTitle(v) self.title=v end
ISComboBox = ISBaseObject:derive("Combo")
ISComboBox.setVisible = noop
ISComboBox.addOption = noop
ISComboBox.clear = noop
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
function player:getInventory()
    return {getItemCountRecurse=function(_,id)
        if id=="Base.Money" then return self.cash end
    end}
end
function product(id,category,hidden,obsolete)
    return {getFullName=function() return id end, getModuleName=function() return "Base" end,
        getDisplayName=function() return "Item "..id end, getDisplayCategory=function() return category end,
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
ISPanel.drawText=noop
ISPanel.drawTextCentre=noop
ISPanel.drawTextRight=noop
ISPanel.setStencilRect=noop
ISPanel.clearStencilRect=noop
