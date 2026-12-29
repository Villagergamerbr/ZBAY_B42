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

local Desktop = ISPanel:derive("ZBayDesktop")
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

function Desktop:initialise()
    ISPanel.initialise(self)
    local function button(x, label, callback)
        local b = ISButton:new(x, self.height - 45, (self.width - 36) / 2, 32,
            getText(label), self, callback)
        b:initialise()
        self:addChild(b)
    end
    local editAllowed=ZBayEconomy.canEdit(self.session.player)
    local settings=ISButton:new(self.width-(editAllowed and 306 or 155),5,145,28,getText("UI_ZBay_DiagSettings"),self,function(panel)
        ZBayDiagnostics.open(panel.session)
    end)
    settings:initialise()
    self:addChild(settings)
    if editAllowed then
        local edit=ISButton:new(self.width-155,5,145,28,getText("UI_ZBay_Economy"),self,function(panel)
            ZBayEconomyPanel.open(panel.session)
        end)
        edit:initialise()
        self:addChild(edit)
    end
    local showOrders=not isClient() or ZBayEconomy.option("MPShipping",true)
    local count=SpiffosJackpot.enabled() and 5 or 4
    local step=math.floor((self.width-16)/(count+(showOrders and 1 or 0)))
    if showOrders then
        local orders=ISButton:new(12+count*step,self.height/2-70,step-8,108,getText("UI_ZBay_Orders"),self,function(panel)
            ZBayShop.openOrders(panel.session)
        end)
        orders:initialise()
        orders.backgroundColor={r=0.14,g=0.24,b=0.36,a=1}
        self:addChild(orders)
    end
    self.iconX=12+(step-8)/2
    local app = ISButton:new(12, self.height/2-70, step-8, 108, "", self, function(panel)
        ZBayShop.open(panel.session)
    end)
    app:initialise()
    app.backgroundColor = {r=0,g=0,b=0,a=0}
    app.backgroundColorMouseOver = {r=0.7,g=1,b=1,a=0.14}
    self:addChild(app)
    local bank=ISButton:new(12+step,self.height/2-70,step-8,108,"Knox Bank",self,function(panel)
        local s=panel.session
        ZBayBankPanel.open(s.player,s.canUse,s)
    end)
    bank:initialise()
    bank.backgroundColor={r=0.06,g=0.19,b=0.32,a=1}
    self:addChild(bank)
    local market=ISButton:new(12+2*step,self.height/2-70,step-8,108,getText("UI_ZBay_Market"),self,function(panel)
        ZBayMarketPanel.open(panel.session)
    end)
    market:initialise()
    market.backgroundColor={r=0.11,g=0.25,b=0.20,a=1}
    self:addChild(market)
    local motors=ISButton:new(12+3*step,self.height/2-70,step-8,108,"Muldraugh Motors",self,function(panel)
        ZBayMotorsPanel.open(panel.session)
    end)
    motors:initialise()
    motors.backgroundColor={r=0.32,g=0.19,b=0.13,a=1}
    self:addChild(motors)
    if SpiffosJackpot.enabled() then
        local jp=ISButton:new(12+4*step,self.height/2-70,step-8,108,"Spiffo's Jackpot",self,function(panel)
            SpiffosJackpotPanel.open(panel.session)
        end)
        jp:initialise()
        jp.backgroundColor={r=0.32,g=0.09,b=0.13,a=1}
        self:addChild(jp)
    end
    button(12, "UI_ZBay_Close", function(panel) hide(panel.session) end)
    button(self.width / 2 + 6, "UI_ZBay_Off", function(panel)
        local s = panel.session
        queue(s.player, s.obj, "off")
    end)
end

function Desktop:prerender()
    ISPanel.prerender(self)
    local w, h = self.width, self.height
    self:drawRect(3, 3, w - 6, 36, 1, 0.06, 0.15, 0.32)
    self:drawText("ZBAY  /  " .. getText("UI_ZBay_Desktop"), 14, 9, 1, 1, 1, 1, UIFont.Medium)
    self:drawRect(4, 42, w - 8, h - 100, 1, 0.02, 0.35, 0.35)
    local x, y = self.iconX, (h - 16) / 2
    self:drawRect(x - 38, y - 54, 76, 52, 1, 0.83, 0.83, 0.76)
    self:drawRect(x - 32, y - 49, 64, 38, 1, 0.05, 0.12, 0.15)
    self:drawTextCentre("ZBAY", x, y - 42, 0.5, 1, 0.78, 1, UIFont.Medium)
    self:drawRect(x - 16, y, 32, 5, 1, 0.83, 0.83, 0.76)
    self:drawTextCentre(getText("UI_ZBay_Launch"), x, y + 9, 1, 1, 1, 1, UIFont.Medium)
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
    local w, h = math.min(SpiffosJackpot.enabled() and 930 or 780, getPlayerScreenWidth(n)), math.min(310, getPlayerScreenHeight(n))
    local x = getPlayerScreenLeft(n) + (getPlayerScreenWidth(n) - w) / 2
    local y = getPlayerScreenTop(n) + (getPlayerScreenHeight(n) - h) / 2
    local panel = Desktop:new(x, y, w, h)
    panel.moveWithMouse = true
    panel.session = session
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
