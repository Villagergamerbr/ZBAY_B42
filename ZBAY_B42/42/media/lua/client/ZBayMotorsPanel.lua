require "ZBayKnoxWindows"
require "ZBayMotors"
require "ZBayBank"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "Vehicles/ISUI/ISUI3DScene"
ZBayMotorsPanel=ISPanel:derive("ZBayMotorsPanel")
local P=ZBayMotorsPanel
local D=ZBayMotors
local active={}
local function tr(k) return getText("UI_ZBay_"..k) end
local function coords(a) return a.x..", "..a.y end
local function receive(p,r)
    if not r then return end
    if r.mark then
        p:Say(tr(r.msg)..(r.msg=="KeySelected" and " "..r.selected.model or r.msg=="CarMarked" and r.spot and " "..coords(r.spot) or ""))
        return
    end
    local panel=active[p]
    if not panel then return end
    panel.keyConfirm=false
    panel.data=r
    if not isClient() then panel.cash=ZBayBank.cash(p) end
    panel.pending=false
    panel.confirm=false
    panel.note=r.msg and tr(r.msg) or nil
    panel.buy:setEnable(panel.row~=nil and r.spot~=nil)
end
local function request(p,a)
    if isClient() then sendClientCommand(p,"ZBayMotors","request",a)
    else
        local r=D.request(p,a)
        if r then r.mark=a.op=="mark" or a.op=="selectKey" receive(p,r) end
    end
end
Events.OnServerCommand.Add(function(module,cmd,r)
    if module~="ZBayMotors" or cmd~="result" then return end
    for i=0,getNumActivePlayers()-1 do
        local p=getSpecificPlayer(i)
        if p and p:getOnlineID()==r.player then receive(p,r) end
    end
end)

function P.context(p,menu,test)
    local s=p:getSquare()
    local car=p.getNearVehicle and p:getNearVehicle()
    if car and D.catalog().byId[car:getScriptName()] then
        if test then return ISWorldObjectContextMenu.setTest() end
        local id=car:getId()
        menu:addOption(tr("KeySelect").." - "..car:getScriptName(),p,function(player)
            request(player,{op="selectKey",vehicle=id})
        end,nil,"selectKey")
    end
    if not s or s:getZ()~=0 or not s:isOutside() then return end
    if test then return ISWorldObjectContextMenu.setTest() end
    menu:addOption(tr("CarMark"),p,function(player) request(player,{op="mark"}) end,nil,"parking")
end
-- ISUI3DScene normally pans on left drag. Override only this preview.
local function setupOrbit(scene)
    local yaw,pitch,zoom=270,0,4
    local function apply()
        scene.javaObject:fromLua3("setViewRotation",pitch,yaw,0)
        -- Leave room for the length of the car when it points up the viewport.
        local vertical=math.abs(math.sin(pitch*math.pi/180)*math.cos(yaw*math.pi/180))
        local fit=math.max(1,zoom-math.floor(3*vertical+0.5))
        if scene.appliedZoom~=fit then
            scene.javaObject:fromLua1("setZoom",fit)
            scene.appliedZoom=fit
        end
    end
    function scene:onMouseDown(x,y)
        self.rotating=true
        self:setCapture(true)
        return true
    end
    function scene:onMouseMove(dx,dy)
        if not self.rotating then return false end
        yaw=yaw+dx*0.75
        yaw=yaw-360*math.floor(yaw/360)
        pitch=math.max(-90,math.min(90,pitch+dy*0.9))
        apply()
        return true
    end
    scene.onMouseMoveOutside=scene.onMouseMove
    function scene:onMouseUp(x,y)
        if not self.rotating then return false end
        self.rotating=false
        self:setCapture(false)
        return true
    end
    scene.onMouseUpOutside=scene.onMouseUp
    function scene:onMouseWheel(delta)
        -- Native "zoom" shifts the origin toward the cursor. setZoom keeps it fixed.
        zoom=math.max(1,math.min(6,zoom-delta))
        apply()
        return true
    end
    scene:setView("UserDefined")
    apply()
end

function P:close()
    if self.preview and self.preview.rotating then self.preview:onMouseUpOutside() end
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    active[self.session.player]=nil
    self.session.motors=nil
    if self.session.window then self.session.window:setVisible(true) end
end
function P:button(x,y,w,label,fn)
    local b=ISButton:new(x,y,w,32,label,self,fn)
    b:initialise()
    self:addChild(b)
    return b
end
function P:catalog()
    local db=ZBayEconomy.data()
    self.revision=db.revision
    self.rows={}
    for _,r in ipairs(D.catalog().rows) do
        if not db.cars[r.id] or not db.cars[r.id].blocked then table.insert(self.rows,r) end
    end
end
function P:select(i)
    self.keyConfirm=false
    local count=#self.rows
    if count==0 then
        self.row=nil
        self.confirm=false
        self.buy:setEnable(false)
        if self.preview then self.preview:setVisible(false) end
        return
    end
    -- Kahlua keeps the negative remainder when stepping back from index 1.
    if i<1 then i=count
    elseif i>count then i=1 end
    self.index=i
    self.row=self.rows[self.index]
    self.confirm=false
    self.note=nil
    if self.preview then
        local ok=pcall(function()
            self.preview.javaObject:fromLua2("setVehicleScript","vehicle",self.row.id)
        end)
        self.preview:setVisible(ok)
    end
end
function P:send(op)
    if self.pending or not self.session.canUse() then return end
    local s=self.session.sq
    local a={op=op,x=s:getX(),y=s:getY(),z=s:getZ()}
    if op=="duplicate" then
        self.confirm=false
        local v=self.data.selected
        if not v then self.note=tr("KeyHelp") return end
        if not self.keyConfirm then
            self.keyConfirm=true
            self.note=tr("KeyConfirm").." "..v.model.." ("..coords(v)..")  /  $"..self.data.keyPrice.."  /  "..tr(isClient() and "Wallet" or self.card and "Card" or "Cash")
            return
        end
        self.keyConfirm=false
        a.vehicle,a.price,a.seq,a.card=v.vehicle,self.data.keyPrice,self.data.seq,self.card
    elseif op=="buy" then
        self.keyConfirm=false
        if self.revision~=ZBayEconomy.data().revision or not self.row or not self.data.spot then return end
        if not self.confirm then
            self.confirm=true
            self.note=tr("CarConfirm").." $"..D.price(self.row,self.used).."  /  "..coords(self.data.spot)
            return
        end
        a.id=self.row.id
        a.seq=self.data.seq
        a.used=self.used
        a.price=D.price(self.row,self.used)
        a.card=self.card
    end
    self.pending=true
    self.buy:setEnable(false)
    self.note=tr("Loading")
    request(self.session.player,a)
end
function P:initialise()
    ISPanel.initialise(self)
    local w=self.width
    self.moveWithMouse=true
    self.backgroundColor={r=0.065,g=0.10,b=0.13,a=1}
    self.data={}
    self.used=false
    self.card=false
    self:catalog()
    self:button(w-334,8,188,tr("KeyCopy"),function(p) p:send("duplicate") end)
    self:button(w-136,8,120,tr("Back"),P.close)
    self:button(14,60,44,"<",function(p) if not p.pending then p:select(p.index-1) end end)
    self:button(w-58,60,44,">",function(p) if not p.pending then p:select(p.index+1) end end)
    self:button(14,353,162,tr("ShowUsed"),function(p,b)
        if p.pending then return end
        p.used=not p.used
        p.note=nil
        p.keyConfirm=false
        p.confirm=false
        b:setTitle(tr(p.used and "ShowNew" or "ShowUsed"))
    end)
    if not isClient() then
        self:button(184,353,145,tr("UseCard"),function(p,b)
            if p.pending then return end
            p.card=not p.card
            p.note=nil
            p.keyConfirm=false p.confirm=false
            b:setTitle(tr(p.card and "UseCash" or "UseCard"))
        end)
    end
    self:button(w-342,353,115,tr("Refresh"),function(p) p:send("view") end)
    self.buy=self:button(w-219,353,205,tr("BuyCar"),function(p) p:send("buy") end)
    self.buy:setEnable(false)
    self.index=1
    local ok=pcall(function()
        local scene=ISUI3DScene:new(14,107,w-352,225)
        scene:initialise()
        scene:instantiate()
        setupOrbit(scene)
        scene.javaObject:fromLua1("setDrawGrid",false)
        scene.javaObject:fromLua1("createVehicle","vehicle")
        self:addChild(scene)
        self.preview=scene
    end)
    self:select(1)
end
function P:prerender()
    if self.revision~=ZBayEconomy.data().revision then
        self:catalog()
        self:select(1)
        self.buy:setEnable(self.row~=nil and self.data.spot~=nil)
    end
    ISPanel.prerender(self)
    local w,r=self.width,self.row
    local function line(x,y,str,bright)
        self:drawText(str,x,y,bright and 0.57 or 0.9,1,0.92,1,bright and UIFont.Medium or UIFont.Small)
    end
    self:drawRect(1,1,w-2,46,1,0.06,0.19,0.32)
    line(16,11,"ZBAY   /   Muldraugh Motors",true)
    if not r then line(20,115,self.note or tr("None")) return end
    self:drawTextCentre(self.index.." / "..#self.rows.."     "..(getTextOrNull("IGUI_VehicleName"..r.name) or r.name),w/2,65,1,1,1,1,UIFont.Medium)
    local x=w-318
    line(x,108,tr(self.used and "UsedCar" or "NewCar"),true)
    line(x,141,tr("Class"..r.kind).."   /   "..tr("Seats").." "..r.seats)
    line(x,169,tr("Trunk").." "..(r.capacity or "--"))
    line(x,197,tr("Space").." "..(r.rx*2+1).." x "..(r.ry*2+1))
    line(x,225,tr("CarFuel"))
    line(x,254,tr("Total").." $"..D.price(r,self.used),true)
    local method=isClient() and "Wallet" or (self.card and "Card" or "Cash")
    line(x,292,tr(method).." $"..(method=="Cash" and self.cash or self.data.balance or 0))
    if not self.preview then line(30,170,r.id) end
    line(14,397,self.data.spot and (tr("Destination").." "..coords(self.data.spot)) or tr("CarMarkHelp"))
    line(14,429,self.note or tr("CarHelp"))
    local last=self.data.last
    if last then line(14,461,tr("CarLast").." "..last.id.."   /   $"..last.price.."   /   "..coords(last)) end
end
function P.open(session)
    if session.motors then session.motors:bringToTop() return end
    local n=session.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=math.min(784,sw),500
    local panel=P:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    panel.session=session
    panel:initialise()
    ZBayKnoxWindows.mount(panel,session,"Motors")
    session.motors=panel
    active[session.player]=panel

    panel:send("view")
end
