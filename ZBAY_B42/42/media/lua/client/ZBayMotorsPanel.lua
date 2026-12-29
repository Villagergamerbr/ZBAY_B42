require "ZBayKnoxWindows"
require "ZBayMotors"
require "ZBayBank"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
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
    function scene:resetCamera()
        if self.rotating then self:onMouseUpOutside() end
        yaw,pitch,zoom=270,0,4
        apply()
    end
    scene:setView("UserDefined")
    apply()
end

function P:close()
    self.search:unfocus()
    if self.preview and self.preview.rotating then self.preview:onMouseUpOutside() end
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    active[self.session.player]=nil
    self.session.motors=nil
    if self.session.window then self.session.window:setVisible(true) end
end
local theme={ink={0.145,0.14,0.16},paper={1,0.976,0.90},action={0.65,0.14,0.075},tint={1,0.75,0.31}}
local sand={0.91,0.88,0.8}
local sortKeys={"CarDefault","ShopSort1","ShopSort2","ShopSort3"}
local function name(r)
    return getTextOrNull("IGUI_VehicleName"..r.name) or r.name
end

function P:button(x,y,w,label,fn,primary)
    return ZBayKnoxUI.appButton(self,x,y,w,30,label,fn,theme,primary)
end
function P:catalog(keep)
    local db=ZBayEconomy.data()
    self.revision=db.revision
    self.query=self.search:getText()
    local needle=string.lower(self.query)
    self.rows={}
    local labels,prices={},{}
    for _,r in ipairs(D.catalog().rows) do
        if (not db.cars[r.id] or not db.cars[r.id].blocked) and (self.kind==0 or self.kind==r.kind) then
            local label=name(r)
            if needle=="" or string.find(string.lower(label.." "..r.id),needle,1,true) then
                self.rows[#self.rows+1]=r
                labels[r.id]=label
                if self.sortMode>2 then prices[r.id]=D.price(r,self.used) end
            end
        end
    end
    if self.sortMode>1 then
        table.sort(self.rows,function(a,b)
            local x,y=a.id,b.id
            if prices[x]~=prices[y] then
                if self.sortMode==3 then return prices[x]<prices[y] end
                return prices[x]>prices[y]
            end
            if labels[x]~=labels[y] then return labels[x]<labels[y] end
            return x<y
        end)
    end
    self.classButton:setTitle(tr(self.kind==0 and "CarClasses" or "Class"..self.kind))
    self.sortButton:setTitle(tr(sortKeys[self.sortMode]))
    local index=1
    if keep and self.row then
        for i,v in ipairs(self.rows) do if v.id==self.row.id then index=i break end end
    end
    self:select(index)
end
function P:select(i)
    self.keyConfirm=false
    local count=#self.rows
    self.previous:setEnable(count>0)
    self.forward:setEnable(count>0)
    self.note=nil
    if count==0 then
        self.row=nil
        self.index=1
        self.reset:setEnable(false)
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
    self.buy:setEnable(not self.pending and self.data.spot~=nil)
    self.confirm=false
    self.note=nil
    if self.preview then
        local ok=pcall(function()
            self.preview.javaObject:fromLua2("setVehicleScript","vehicle",self.row.id)
        end)
        self.preview:setVisible(ok)
        self.hasModel=ok
        self.reset:setEnable(ok)
    end
end
function P:send(op)
    if self.pending or not self.session.canUse() then return end
    if self.search:getText()~=self.query then self:catalog() end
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
function P:knoxResize(w,h)
    self:setWidth(w)
    self:setHeight(h)
    local pos=ZBayKnoxUI.place
    pos(self.key,w-312,8,186,30)
    pos(self.back,w-116,8,103,30)
    pos(self.search,104,54,w-526,29)
    pos(self.classButton,w-414,54,145,29)
    pos(self.sortButton,w-262,54,151,29)
    pos(self.clear,w-104,54,91,29)
    pos(self.forward,w-57,91,44,30)
    if self.preview then pos(self.preview,14,131,w-292,h-269) end
    pos(self.reset,w-397,h-132,119,27)
    pos(self.wear,13,h-99,142,31)
    if self.payment then pos(self.payment,162,h-99,144,31) end
    pos(self.reload,w-328,h-99,113,31)
    pos(self.buy,w-208,h-99,195,31)
end

function P:initialise()
    ISPanel.initialise(self)
    local w,h=self.width,self.height
    self.restWidth,self.restHeight=w,h
    self.moveWithMouse=true
    self.data={}
    self.used=false
    self.card=false
    self.kind,self.sortMode=0,1
    self.key=self:button(0,0,188,tr("KeyCopy"),function(p) p:send("duplicate") end)
    self.back=self:button(0,0,120,tr("Back"),P.close)
    self.search=ISTextEntryBox:new("",104,54,w-526,29)
    self.search:initialise()
    self:addChild(self.search)
    self.search:setMaxTextLength(80)
    self.search.backgroundColor={r=0.145,g=0.14,b=0.16,a=1}
    self.search.onCommandEntered=function() self.search:unfocus() end
    self.classButton=self:button(0,0,145,tr("CarClasses"),function(p)
        if p.pending then return end
        p.kind=(p.kind+1)%4
        p:catalog()
    end)
    self.sortButton=self:button(0,0,151,tr("CarDefault"),function(p)
        if p.pending then return end
        p.sortMode=p.sortMode%#sortKeys+1
        p:catalog()
    end)
    self.clear=self:button(0,0,91,tr("CarReset"),function(p)
        if p.pending then return end
        p.search:setText("")
        p.kind,p.sortMode=0,1
        p:catalog()
    end)
    self.previous=self:button(13,91,44,"<",function(p) if not p.pending then p:select(p.index-1) end end)
    self.forward=self:button(0,0,44,">",function(p) if not p.pending then p:select(p.index+1) end end)
    self.reset=self:button(0,0,119,tr("CarCamera"),function(p)
        if p.preview then p.preview:resetCamera() end
    end)
    self.reset:setEnable(false)
    self.wear=self:button(0,0,142,tr("ShowUsed"),function(p,b)
        if p.pending then return end
        p.used=not p.used
        p.note=nil
        p.keyConfirm=false
        p.confirm=false
        if p.sortMode>2 then p:catalog(true) end
        b:setTitle(tr(p.used and "ShowNew" or "ShowUsed"))
    end)
    if not isClient() then
        self.payment=self:button(0,0,144,tr("UseCard"),function(p,b)
            if p.pending then return end
            p.card=not p.card
            p.note=nil
            p.keyConfirm=false p.confirm=false
            b:setTitle(tr(p.card and "UseCash" or "UseCard"))
        end)
    end
    self.reload=self:button(0,0,115,tr("Refresh"),function(p) p:send("view") end)
    self.buy=self:button(0,0,195,tr("BuyCar"),function(p) p:send("buy") end,true)
    self.buy:setEnable(false)
    pcall(function()
        local scene=ISUI3DScene:new(14,131,w-292,h-269)
        scene:initialise()
        scene:instantiate()
        setupOrbit(scene)
        scene.javaObject:fromLua1("setDrawGrid",false)
        scene.javaObject:fromLua1("createVehicle","vehicle")
        self:addChild(scene)
        self.preview=scene
    end)
    self:knoxResize(w,h)
    self:catalog()
end

function P:prerender()
    if not self.pending and (self.revision~=ZBayEconomy.data().revision or self.search:getText()~=self.query) then
        self:catalog()
    end
    ISPanel.prerender(self)
    local U,w,h,r=ZBayKnoxUI,self.width,self.height,self.row
    local ink,cream,red,gold=theme.ink,theme.paper,theme.action,theme.tint
    local function line(y,str,color) U.clipped(self,str,14,y,w-28,color or ink) end
    U.fill(self,0,0,w,h,cream)
    U.fill(self,0,0,w,45,ink)
    U.fill(self,0,45,w,3,red)
    U.image(self,"Motors",12,4,40,37)
    U.text(self,"Muldraugh Motors",61,10,cream,UIFont.Medium)
    for i=1,3 do U.fill(self,255+i*9,12,5,21,i==3 and gold or red) end
    U.text(self,tr("Search"),15,60,ink)
    U.fill(self,0,87,w,38,sand)
    U.fill(self,12,129,w-288,h-265,ink)
    U.fill(self,0,h-103,w,39,sand)
    if not r then
        U.text(self,tr("None"),w/2,96,ink,UIFont.Medium,true)
    else
        U.text(self,self.index.." / "..#self.rows,69,98,ink)
        U.clipped(self,name(r),168,95,w-236,ink,UIFont.Medium)
        local x=w-263
        local function spec(y,t,c,font) U.clipped(self,t,x,y,250,c or ink,font) end
        spec(132,tr(self.used and "UsedCar" or "NewCar"),red,UIFont.Medium)
        spec(163,tr("Class"..r.kind).."    /    "..tr("Seats").." "..r.seats)
        spec(188,tr("Trunk").." "..(r.capacity or "--"))
        spec(213,tr("Space").." "..(r.rx*2+1).." x "..(r.ry*2+1))
        spec(238,tr("CarFuel"))
        U.fill(self,x,266,246,1,sand)
        spec(276,tr("Total").."  $"..D.price(r,self.used),red,UIFont.Medium)
        local method=isClient() and "Wallet" or (self.card and "Card" or "Cash")
        local balance=method=="Cash" and self.cash or self.data.balance
        spec(308,tr(method).." $"..(balance or 0))
        if balance then
            local left=balance-D.price(r,self.used)
            spec(333,tr(left<0 and "MissingFunds" or "ShopAfter").." $"..math.abs(left),left<0 and red or ink)
        end
        if not self.hasModel then U.clipped(self,r.id,32,210,w-341,cream) end
    end
    U.clipped(self,tr("CarOrbit"),15,h-128,w-414,ink)
    line(h-61,self.data.spot and (tr("Destination").." "..coords(self.data.spot)) or tr("CarMarkHelp"))
    line(h-41,self.note or tr("CarHelp"),red)
    local last=self.data.last
    if last then
        local previous=D.catalog().byId[last.id]
        line(h-21,tr("CarLast").."  "..(previous and name(previous) or last.id).."   /   $"..last.price.."   /   "..coords(last))
    end
end

function P.open(session)
    if session.motors then session.motors:bringToTop() return end
    local n=session.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=ZBayKnoxWindows.bounds(session,math.min(736,sw),math.min(490,sh))
    local panel=P:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    panel.session=session
    panel:initialise()
    ZBayKnoxWindows.mount(panel,session,"Motors")
    session.motors=panel
    active[session.player]=panel

    panel:send("view")
end
