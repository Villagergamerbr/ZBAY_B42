require "ZBayKnoxDesktop"
require "ZBayDiagnostics"
require "ZBayEconomyPanel"
require "SpiffosJackpotPanel"
require "ZBayMotorsPanel"
require "ZBayMarketPanel"
require "ZBayBankPanel"
require "ZBayOrders"
require "ZBayShop"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "TimedActions/ISBaseTimedAction"
require "TimedActions/ISTimedActionQueue"

local Desktop = ZBayKnoxDesktop
local Action = ISBaseTimedAction:derive("ZBayComputerAction")
local sessions = {}
local sprites = {}
local prefix = "appliances_com_01_"
for i = 72, 79 do sprites[prefix .. i] = i end

local function sprite(obj)
    local s = obj and obj:getSprite()
    return s and sprites[s:getName()]
end

local function atmSprite(obj)
    local s=obj and obj:getSprite()
    local name=s and s:getName()
    if name and string.find(name,"^location_business_bank_01_6[4-7]$") then return name end
end

local function powered(sq)
    return sq:haveElectricity() or (sq:hasGridPower() and not sq:isOutside())
end

local function reachable(player, sq)
    if not player or player:isDead() or player:getVehicle() then return false end
    local here = player:getSquare()
    return here and here:getZ() == sq:getZ()
        and math.abs(here:getX() - sq:getX()) <= 1
        and math.abs(here:getY() - sq:getY()) <= 1
        and (here == sq or here:canReachTo(sq))
end

local function hide(session)
    if session.orders then session.orders:close() end
    if session.settings then session.settings:close() end
    if session.economy then session.economy:close() end
    if session.jackpot then session.jackpot:close() end
    if session.motors then session.motors:close() end
    if session.market then session.market:close() end
    if session.bank then session.bank:close() end
    if session.shop then session.shop:close() end
    if session.window then
        session.window:release()
        session.window:setVisible(false)
        session.window:removeFromUIManager()
        session.window = nil
    end
end

local function shutdown(session)
    hide(session)
    if session.light then
        session.cell:removeLamppost(session.light)
        session.light = nil
    end
    local obj = session.obj
    if obj:getObjectIndex() >= 0 and sprite(obj) == session.lit then
        obj:setSpriteFromName(prefix .. (session.lit - 4))
    end
    sessions[obj] = nil
end

local function queue(player, obj, mode)
    local sq = obj:getSquare()
    if not sq or not (sprite(obj) or atmSprite(obj)) or player:getVehicle() then return end
    if reachable(player, sq) or luautils.walkAdj(player, sq) then
        ISTimedActionQueue.add(Action:new(player, obj, mode))
    end
end

local function apps(session)
    local list={}
    local function add(id,name,fn,label)
        list[#list+1]={id=id,name=name,open=fn,label=label}
    end
    add("Shop","ZBAY",ZBayShop.open,"")
    add("Bank","Knox Bank",function(s) ZBayBankPanel.open(s.player,s.canUse,s) end)
    if not isClient() or ZBayEconomy.option("MPShipping",true) then
        add("Orders",getText("UI_ZBay_Orders"),ZBayShop.openOrders)
    end
    add("Settings",getText("UI_ZBay_DiagSettings"),ZBayDiagnostics.open)
    add("Market",getText("UI_ZBay_Market"),ZBayMarketPanel.open)
    add("Motors","Muldraugh Motors",ZBayMotorsPanel.open)
    if SpiffosJackpot.enabled() then add("Jackpot","Spiffo's Jackpot",SpiffosJackpotPanel.open) end
    if ZBayEconomy.canEdit(session.player) then add("Economy",getText("UI_ZBay_Economy"),ZBayEconomyPanel.open) end
    return list
end

local function open(session)
    if session.orders then (session.orders.addressPanel or session.orders):bringToTop() return end
    if session.settings then session.settings:bringToTop() return end
    if session.economy then session.economy:bringToTop() return end
    if isClient() then ZBayEconomyPanel.sync(session) end
    if session.shop and session.shop.orderPanel then session.shop.orderPanel:bringToTop() return end
    if session.jackpot then session.jackpot:bringToTop() return end
    if session.motors then session.motors:bringToTop() return end
    if session.market then session.market:bringToTop() return end
    if session.bank then session.bank:bringToTop() return end
    if session.shop then session.shop:bringToTop() return end
    if session.window then session.window:bringToTop() return end
    local n = session.player:getPlayerNum()
    local w, h = math.min(936,getPlayerScreenWidth(n)),math.min(594,getPlayerScreenHeight(n))
    local x = getPlayerScreenLeft(n) + (getPlayerScreenWidth(n) - w) / 2
    local y = getPlayerScreenTop(n) + (getPlayerScreenHeight(n) - h) / 2
    local panel = Desktop:new(x, y, w, h)
    panel.moveWithMouse = true
    panel.session = session
    panel.apps=apps(session)
    panel.leave=function() hide(session) end
    panel.powerOff=function() queue(session.player,session.obj,"off") end
    panel:initialise()
    panel:addToUIManager()
    session.window = panel
end

function Action:new(player, obj, mode)
    local o = ISBaseTimedAction.new(self, player)
    o.obj, o.sq, o.mode = obj, obj:getSquare(), mode
    o.initial = sprite(obj) or atmSprite(obj)
    o.maxTime = mode == "on" and 75 or 20
    return o
end

function Action:isValid()
    if self.mode=="atm" then
        return self.initial and self.obj:getObjectIndex()>=0 and self.obj:getSquare()==self.sq
            and atmSprite(self.obj)==self.initial and reachable(self.character,self.sq)
            and powered(self.sq) and ZBayOrders.localGame()
    end
    local s = sessions[self.obj]
    return self.initial ~= nil and self.obj:getObjectIndex() >= 0
        and self.obj:getSquare() == self.sq and sprite(self.obj) == self.initial
        and (self.initial < 76) == (self.mode == "on")
        and (not s or s.player == self.character)
        and reachable(self.character, self.sq)
        and (self.mode == "off" or powered(self.sq))
end

function Action:waitToStart()
    if not self:isValid() then return false end
    self.character:faceThisObject(self.obj)
    return self.character:shouldBeTurning()
end

function Action:start()
    if self:isValid() then getSoundManager():playUISound("RadioButton") end
end

-- Only one-shot audio before completion. Cancelling never changes the world.
function Action:perform()
    if self:isValid() then
        local obj, sq = self.obj, self.sq
        local s = sessions[obj]
        if self.mode=="atm" then
            ZBayBankPanel.open(self.character,function() return self:isValid() end)
        elseif self.mode == "off" then
            shutdown(s or {obj = obj, lit = self.initial})
            getSoundManager():playUISound("TelevisionOff")
        else
            if not s then
                local lit = self.mode == "on" and self.initial + 4 or self.initial
                s = {obj = obj, player = self.character, sq = sq, lit = lit, cell = getCell()}
                s.canUse = function()
                    return sessions[obj]==s and obj:getObjectIndex()>=0 and obj:getSquare()==sq
                        and sprite(obj)==lit and reachable(s.player,sq) and powered(sq)
                end
                sessions[obj] = s
                obj:setSpriteFromName(prefix .. lit)
                s.light = s.cell:addLamppost(sq:getX(), sq:getY(), sq:getZ(), 0.3, 0.7, 1, 3)
                getSoundManager():playUISound("TelevisionOn")
            end
            open(s)
        end
    end
    ISBaseTimedAction.perform(self)
end

local function fill(index, context, objects, test)
    local player = getSpecificPlayer(index)
    if not player or player:getVehicle() then return end
    if ZBayMotorsPanel.context(player,context,test) then return true end
    if ZBayOrders.context(index, context, test) then return true end
    local seen = {}
    for _, target in ipairs(objects) do
        local sq = target:getSquare()
        if sq and not seen[sq] then
            seen[sq] = true
            local list = sq:getObjects()
            for i = 0, list:size() - 1 do
                local obj = list:get(i)
                if atmSprite(obj) and ZBayOrders.localGame() then
                    if test then return ISWorldObjectContextMenu.setTest() end
                    local option=context:addOption(getText("UI_ZBay_UseATM"),player,queue,obj,"atm")
                    if not powered(sq) then
                        option.notAvailable=true
                        option.toolTip=ISWorldObjectContextMenu.addToolTip()
                        option.toolTip.description=getText("UI_ZBay_NoPower")
                    end
                    return
                end
                local id = sprite(obj)
                if id and (not sessions[obj] or sessions[obj].player == player) then
                    if test then return ISWorldObjectContextMenu.setTest() end
                    local lit = id >= 76
                    local label = lit and "UI_ZBay_Open" or "UI_ZBay_On"
                    local option = context:addOption(getText(label), player, queue, obj, lit and "open" or "on")
                    if not powered(sq) then
                        option.notAvailable = true
                        option.toolTip = ISWorldObjectContextMenu.addToolTip()
                        option.toolTip.description = getText("UI_ZBay_NoPower")
                    end
                    if lit then context:addOption(getText("UI_ZBay_Off"), player, queue, obj, "off") end
                    return
                end
            end
        end
    end
end

local function tick()
    ZBayBankPanel.tick()
    for obj, s in pairs(sessions) do
        if obj:getObjectIndex() < 0 or obj:getSquare() ~= s.sq or sprite(obj) ~= s.lit
            or not reachable(s.player, s.sq) or not powered(s.sq) then
            shutdown(s)
        end
    end
end

Events.OnFillWorldObjectContextMenu.Add(fill)
Events.OnTick.Add(tick)
Events.OnGameStart.Add(function() sessions = {} end)
