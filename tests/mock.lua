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
function ISPanel:addChild(button) buttons[button.label]=button end
buttons = {}
function ISButton:new(x,y,w,h,label,target,callback)
    local b = ISBaseObject.new(self)
    b.label,b.click = label,function() callback(target) end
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
