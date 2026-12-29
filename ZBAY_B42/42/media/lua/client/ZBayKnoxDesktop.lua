require "ZBayKnoxWindows"
require "ZBayKnoxUI"
require "ISUI/ISPanel"
ZBayKnoxDesktop=ISPanel:derive("ZBayKnoxDesktop")
local Desktop=ZBayKnoxDesktop
local U=ZBayKnoxUI
local C=U.colors
local function tr(k) return getText("UI_ZBay_Knox"..k) end
local function pad(n) return n<10 and "0"..n or tostring(n) end

function Desktop:layout()
    local order=type(self.prefs.iconSlots)=="table" and self.prefs.iconSlots or {}
    local occupied={}
    for _,b in ipairs(self.icons) do
        local pos=order[b.app.id]
        if type(pos)=="number" and pos>=1 and pos<=self.columns*4 and pos==math.floor(pos) and not occupied[pos] then
            occupied[pos]=b
            b.slot=pos
        else b.slot=nil end
    end
    local i=1
    for _,b in ipairs(self.icons) do
        if not b.slot then
            while occupied[i] do i=i+1 end
            occupied[i]=b
            b.slot=i
        end
        b:setX(self.sx+math.floor((b.slot-1)/4)*self.cellW)
        b:setY(self.sy+((b.slot-1)%4)*self.cellH)
    end
end

function Desktop:drop(b,x,y)
    local col=math.floor((x-self.sx)/self.cellW)
    local row=math.floor((y-self.sy)/self.cellH)
    if col<0 or col>=self.columns or row<0 or row>=4 then self:layout() return end
    local slot=col*4+row+1
    local slots={}
    for _,icon in ipairs(self.icons) do
        slots[icon.app.id]=icon.slot==slot and b.slot or icon.slot
    end
    slots[b.app.id]=slot
    self.prefs.iconSlots=slots
    self:layout()
end

function Desktop:menu(show)
    self.start.latched=show
    if show and self.front then ZBayKnoxWindows.blur(self.front.body) end
    ZBayKnoxWindows.show(self)
    for _,b in ipairs(self.menuButtons) do if b.titleFn then b.caption=b.titleFn() end end
    for _,b in ipairs(self.menuButtons) do b:setVisible(show) end
    for _,b in ipairs(self.icons) do b:setVisible(not show) end
    self.selected=nil
end

function Desktop:launch(app)
    if not self.session.canUse() then return end
    self:menu(false)
    local f=self.byApp[app.id]
    if f then f:focus() else app.open(self.session) end
end

local function paintIcon(b)
    local d=b.target
    local x=math.floor(b.width/2)
    local size=math.max(12,math.min(d.prefs.bigIcons and 64 or 48,b.height-29))
    local y=math.floor((b.height-size-22)/2)
    if d.selected==b or b.mouseOver then
        U.fill(b,3,2,b.width-6,b.height-4,C.navy,d.selected==b and 0.76 or 0.42)
        U.edge(b,3,2,b.width-6,b.height-4,C.cyan,C.cyan,1)
    end
    if not U.image(b,b.app.id,x-size/2,y,size,size) then U.mark(b,x-18,y+8,12) end
    local ty=y+size+2
    U.text(b,b.app.name,x-1,ty,C.black,d.prefs.largeText and UIFont.Medium or UIFont.Small,true)
    U.text(b,b.app.name,x+1,ty+1,C.black,d.prefs.largeText and UIFont.Medium or UIFont.Small,true)
    U.text(b,b.app.name,x,ty,C.white,d.prefs.largeText and UIFont.Medium or UIFont.Small,true)
end

function Desktop:addIcon(app)
    local b=U.button(self,self.sx,self.sy,self.cellW,self.cellH,app.label or app.name,
        function(d) d:launch(app) end,paintIcon)
    b.app=app
    self.icons[#self.icons+1]=b
    function b:onMouseDown(x,y)
        self.grab={x=x,y=y}
        self:setCapture(true)
        return true
    end
    b.onMouseDoubleClick=b.onMouseDown
    function b:onMouseMove(dx,dy)
        local d=self.target
        self.mouseOver=true
        local start=self.grab
        if not start then return true end
        local x,y=d:getMouseX()-start.x,d:getMouseY()-start.y
        if not self.dragging and math.abs(x-self.x)+math.abs(y-self.y)<5 then return true end
        self.dragging=true
        self:setX(math.max(d.sx,math.min(d.sx+d.sw-self.width,x)))
        self:setY(math.max(d.sy,math.min(d.sy+d.sh-44-self.height,y)))
        return true
    end
    function b:onMouseMoveOutside(dx,dy)
        if self.grab then return self:onMouseMove(dx,dy) end
        self.mouseOver=false
    end
    function b:onMouseUp(x,y)
        if not self.grab then return true end
        local d=self.target
        self.grab=nil
        self:setCapture(false)
        if self.dragging then
            self.dragging=false
            d.selected=nil
            d:drop(self,d:getMouseX(),d:getMouseY())
        elseif x>=0 and x<self.width and y>=0 and y<self.height then
            local now=getTimestampMs()
            if d.prefs.singleClick or (d.selected==self and now-d.lastClick<=500) then
                if not d.prefs.quiet then getSoundManager():playUISound("UIActivatePlayButton") end
                d:launch(self.app)
            else d.selected=self d.lastClick=now end
        end
        return true
    end
    b.onMouseUpOutside=b.onMouseUp
end

function Desktop:onMouseDown(x,y)
    self.selected=nil
    if self.start.latched then self:menu(false) return true end
    return ISPanel.onMouseDown(self,x,y)
end

function Desktop:release()
    for _,b in ipairs(self.icons) do
        if b.grab then b:setCapture(false) b.grab=nil b.dragging=false end
    end
end

function Desktop:addMenu()
    local x,y=self.sx+4,self.sy+self.sh-40
    local h=math.min(32,math.floor((self.sh-94)/(#self.icons+4)))
    self.menuButtons={}
    self.menuY=y-h*(#self.icons+4)-34
    local function entry(label,fn,icon)
        local b=U.button(self,x+3,self.menuY+31+h*#self.menuButtons,264,h,label,fn,function(btn)
            U.fill(btn,0,0,btn.width,h,btn.mouseOver and C.navy or C.face)
            if icon then U.image(btn,icon,5,2,h-4,h-4) end
            U.text(btn,btn.caption,icon and h+7 or 10,math.floor((h-16)/2),btn.mouseOver and C.white or C.ink)
        end)
        self.menuButtons[#self.menuButtons+1]=b
        return b
    end
    for _,b in ipairs(self.icons) do
        local app=b.app
        entry("Knox_"..app.id,function(d) d:launch(app) end,app.id).caption=app.name
    end
    local function preference(key,field,yes,no)
        local function title() return tr(key).."   /   "..tr(self.prefs[field] and yes or no) end
        local b=entry("Knox_"..field,function(d,btn)
            d.prefs[field]=not d.prefs[field]
            btn.caption=title()
        end)
        b.titleFn=title
        b.caption=title()
    end
    preference("Wallpaper","plain","Solid","Dusk")
    preference("Click","singleClick","Single","Double")
    preference("Startup","skipBoot","Disabled","Enabled")
    entry(tr("Arrange"),function(d) d.prefs.iconSlots=nil d:layout() d:menu(false) end)
    self:menu(false)
end

function Desktop:finishBoot()
    if not self.boot then return end
    self.boot=nil
    self.cover:setVisible(false)
    if not self.prefs.quiet then getSoundManager():playUISound("UIActivatePlayButton") end
    self.session.started=true
end

function Desktop:initialise()
    ISPanel.initialise(self)
    self.prefs=ZBayOrders.preferences(self.session.player)
    self.icons={}
    self.frames,self.byApp,self.serial={},{},0
    self.sx,self.sy=36,30
    self.sw,self.sh=self.width-72,self.height-82
    self.columns=math.max(2,math.floor(self.sw/136))
    self.cellW=math.floor(self.sw/self.columns)
    self.cellH=math.floor((self.sh-44)/4)
    for _,app in ipairs(self.apps) do self:addIcon(app) end
    self:layout()
    local x,y=self.sx,self.sy+self.sh-36
    self.start=U.button(self,x+4,y,115,32,tr("Start"),function(d) d:menu(not d.start.latched) end,
        function(btn,down)
            U.bevel(btn,0,0,115,32,down)
            U.mark(btn,9,7,8)
            U.text(btn,tr("Start"),43,5,C.ink,UIFont.Medium)
        end)
    U.button(self,x+self.sw-349,y,91,32,getText("UI_ZBay_Close"),self.leave)
    U.button(self,x+self.sw-252,y,157,32,getText("UI_ZBay_Off"),self.powerOff)
    self:addMenu()
    if not self.session.started and not self.prefs.skipBoot then
        self.boot=getTimestampMs()
        self.cover=U.button(self,x,self.sy,self.sw,self.sh,"KnoxBoot",Desktop.finishBoot,function(btn)
            btn.target:bootScreen(btn)
        end)
    else self.session.started=true end
end

function Desktop:bootScreen(p)
    if not self.boot then return end
    local elapsed=getTimestampMs()-self.boot
    if elapsed>=2400 then self:finishBoot() return end
    local w,h=p.width,p.height
    U.fill(p,0,0,w,h,C.black)
    if elapsed<740 then
        U.text(p,"KNOX SYSTEMS    /    BIOS  1.93",28,28,C.mint,UIFont.Medium)
        if elapsed>160 then U.text(p,"640 KB    OK",28,68,C.mint) end
        if elapsed>380 then U.text(p,"C:\\KNOX\\SYSTEM    ...    OK",28,92,C.mint) end
    else
        local x,y=math.floor(w/2),math.floor(h/2)
        U.mark(p,x-46,y-100,30)
        U.text(p,"K n o x O S   9 3",x,y-13,C.white,UIFont.Medium,true)
        U.progress(p,x-126,y+37,252,(elapsed-740)/1600)
        U.text(p,tr("Loading"),x,y+70,C.mint,nil,true)
    end
    U.text(p,tr("Skip"),w/2,h-35,C.white,nil,true)
end

function Desktop:prerender()
    ISPanel.prerender(self)
    local x,y,w,h=self.sx,self.sy,self.sw,self.sh
    U.monitor(self,x,y,w,h)
    U.fill(self,x,y,w,h,C.teal)
    if not self.prefs.plain then U.image(self,"Dusk",x,y,w,h-40) end
    local bar=y+h-40
    U.bevel(self,x,bar,w,40,false)
    if w>=650 and #self.frames==0 then U.text(self,"KnoxOS 93",x+135,bar+10,C.dark,UIFont.Medium) end
    U.bevel(self,x+w-89,bar+4,84,32,true)
    local minutes=math.floor(getGameTime():getTimeOfDay()*60)
    U.text(self,pad(math.floor(minutes/60)%24)..":"..pad(minutes%60),x+w-47,bar+10,C.ink,nil,true)
    if self.start.latched then
        U.bevel(self,x+4,self.menuY,270,bar-self.menuY,false)
        U.fill(self,x+7,self.menuY+3,264,28,ZBayKnoxWindows.color(self))
        U.text(self,"KnoxOS 93",x+15,self.menuY+6,C.white,UIFont.Medium)
    end
end
