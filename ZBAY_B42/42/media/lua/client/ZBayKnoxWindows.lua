require "ISUI/ISPanel"
require "ZBayKnoxUI"
ZBayKnoxWindows={}
local W,U=ZBayKnoxWindows,ZBayKnoxUI
local C=U.colors
local Frame=ISPanel:derive("KnoxFrame")
local function clamp(x,a,b) return math.max(a,math.min(x,b)) end
local function blur(p)
    for _,name in ipairs({"search","minimum","maximum","quantity","qty","price","stock","amount","stake","nameBox"}) do
        local field=p[name]
        if type(field)=="table" and field.unfocus then field:unfocus() end
    end
    if p.map then p.map.drag=nil end
    if p.preview and p.preview.rotating then p.preview:onMouseUpOutside() end
end
W.blur=blur
local function tasks(d)
    local width=math.min(158,math.floor((d.sw-478)/math.max(1,#d.frames)))
    for i,f in ipairs(d.frames) do
        local b=f.task
        b:setX(d.sx+124+(i-1)*width)
        b:setWidth(width-3)
        b.latched=f==d.front
    end
end
function W.color(d)
    return d.prefs.accent==2 and C.teal or d.prefs.accent==3 and {0.36,0.12,0.34} or C.navy
end
function W.show(d)
    for _,f in ipairs(d.frames) do f:setVisible(not d.start.latched and not f.minimized) end
end
local function foreground(d,f)
    if d.front and d.front~=f then
        blur(d.front.body)
        d.front.shield:setVisible(true)
    end
    d.front=f
    if f then
        f.minimized=false
        f:setVisible(not d.start.latched)
        f:bringToTop()
        f.shield:setVisible(false)
    end
    tasks(d)
end
function Frame:focus()
    local d=self.desk
    d:menu(false)
    d.serial=d.serial+1
    self.rank=d.serial
    foreground(d,self)
    if self.id=="Bank" then self.body:refresh() end
    if self.id=="Shop" then self.root.fundsTick=0 end
    if self.id=="Settings" and self.body.section=="Report" then self.body:refresh() end
    local p=self.body
    if p.shop and p.book and not p.checkout then
        local index=p.index==0 and #p.book.list or math.min(p.index,#p.book.list)
        if p.order~=p.book.list[index] then p:select(index) else p:updateAction() end
    end
    if p.checkout==true then
        p.cash=isClient() and 0 or ZBayBank.cash(p.player)
        p:quote()
    end
end
local function nextWindow(d)
    local best=nil
    for _,f in ipairs(d.frames) do
        if not f.minimized and (not best or f.rank>best.rank) then best=f end
    end
    if best then best:focus() else foreground(d,nil) end
end
function Frame:minimize()
    self.minimized=true
    self:setVisible(false)
    nextWindow(self.desk)
end
function Frame:position(x,y)
    local d=self.desk
    self:setX(clamp(x,d.sx,d.sx+d.sw-self.width))
    self:setY(clamp(y,d.sy,d.sy+d.sh-40-self.height))
end
function Frame:fit()
    local d,p=self.desk,self.body
    if p.knoxResize then
        p:knoxResize(self.maximized and d.sw-8 or p.restWidth,self.maximized and d.sh-74 or p.restHeight)
    end
    local w=self.maximized and d.sw or p.width+8
    local h=self.maximized and d.sh-40 or p.height+34
    self:setWidth(w)
    self:setHeight(h)
    self:position(self.maximized and d.sx or self.homeX,self.maximized and d.sy or self.homeY)
    p:setX(math.floor((w-p.width)/2))
    p:setY(30+math.floor((h-34-p.height)/2))
    self.minBtn:setX(w-86)
    self.maxBtn:setX(w-59)
    self.exitBtn:setX(w-32)
    self.shield:setWidth(w)
    self.shield:setHeight(h)
    self.shield:bringToTop()
end
function Frame:toggle()
    self.maximized=not self.maximized
    self:fit()
end
function Frame:onMouseDown(x,y)
    if y<29 and not self.maximized then
        self.drag={x=x,y=y}
        self:setCapture(true)
    end
    return true
end
function Frame:onMouseMove(dx,dy)
    if self.drag then
        self:position(self.desk:getMouseX()-self.drag.x,self.desk:getMouseY()-self.drag.y)
        self.homeX,self.homeY=self.x,self.y
    end
    return true
end
Frame.onMouseMoveOutside=Frame.onMouseMove
function Frame:onMouseUp()
    if self.drag then
        self:setCapture(false)
        self.drag=nil
        local d=self.desk
        if d.prefs.remember then
            d.prefs.positions=d.prefs.positions or {}
            d.prefs.positions[self.id]={x=self.x-d.sx,y=self.y-d.sy}
        end
    end
    return true
end
Frame.onMouseUpOutside=Frame.onMouseUp
function Frame:prerender()
    local w,h=self.width,self.height
    U.bevel(self,0,0,w,h,false)
    U.fill(self,3,3,w-6,25,self.desk.front==self and W.color(self.desk) or C.dark)
    U.image(self,self.id,7,5,21,21)
    U.text(self,self.title,34,6,C.white,self.desk.prefs.largeText and UIFont.Medium or UIFont.Small)
    U.fill(self,4,30,w-8,h-34,C.ink)
end
local function newFrame(d,app,p)
    local f=Frame:new(0,0,p.width+8,p.height+34)
    f:initialise()
    f.desk,f.id,f.title,f.root=d,app.id,app.name,p
    f.maximized=d.prefs.maxWindows
    local pos=d.prefs.remember and d.prefs.positions and d.prefs.positions[f.id]
    local shift=(#d.frames%4)*18
    f.homeX=d.sx+(pos and pos.x or math.floor((d.sw-f.width)/2)+shift)
    f.homeY=d.sy+(pos and pos.y or math.floor((d.sh-40-f.height)/2)+shift)
    d:addChild(f)
    f.minBtn=U.button(f,0,5,25,21,"_",Frame.minimize)
    f.maxBtn=U.button(f,0,5,25,21,"+",Frame.toggle,function(btn,pressed)
        U.bevel(btn,0,0,25,21,pressed)
        if f.maximized then U.edge(btn,9,4,11,9,C.ink,C.ink,1) end
        U.fill(btn,6,7,12,9,C.face)
        U.edge(btn,6,7,12,9,C.ink,C.ink,1)
        U.fill(btn,6,7,12,2,C.ink)
    end)
    f.exitBtn=U.button(f,0,5,25,21,"X",function(frame) frame.root:close() end)
    f.shield=U.button(f,0,0,f.width,f.height,"KnoxFocus",Frame.focus,function() end)
    f.task=U.button(d,0,d.sy+d.sh-36,40,32,"Task",function()
        if d.front==f and not d.start.latched then f:minimize() else f:focus() end
    end,function(btn,down)
        U.bevel(btn,0,0,btn.width,32,down)
        local sz=math.min(24,btn.width-6)
        U.image(btn,f.id,math.min(6,(btn.width-sz)/2),(32-sz)/2,sz,sz)
        if btn.width>=144 then
            local name=f.id=="Motors" and "Motors" or f.id=="Jackpot" and "Jackpot" or f.title
            U.text(btn,name,33,7,C.ink)
        end
        if d.front==f then U.fill(btn,3,27,btn.width-6,3,W.color(d)) end
    end)
    d.frames[#d.frames+1]=f
    d.byApp[app.id]=f
    return f
end

-- Child dialogs share their owner's task. Only the current view is visible.
function W.mount(p,session,id,parent)
    local d=session and session.window
    if not d or not d.byApp or p.width+8>d.sw or p.height+34>d.sh-40 then
        p:addToUIManager()
        if d and not parent then d:setVisible(false) end
        return
    end
    local f=parent and parent.knoxFrame
    if parent and not f then p:addToUIManager() return end
    if not f then
        for _,app in ipairs(d.apps) do
            if app.id==id then f=newFrame(d,app,p) break end
        end
    end
    if not f then p:addToUIManager() return end
    p.knoxFrame,p.knoxParent=f,parent
    p.moveWithMouse=false
    f.body=p
    f:addChild(p)
    f:fit()
    f:focus()
end
function W.remove(p)
    local f=p.knoxFrame
    if not f then p:removeFromUIManager() return end
    local d=f.desk
    f:onMouseUp()
    f:removeChild(p)
    p.knoxFrame=nil
    if p.knoxParent then
        f.body=p.knoxParent
        f:fit()
        p.knoxParent=nil
        return
    end
    d:removeChild(f.task)
    d:removeChild(f)
    d.byApp[f.id]=nil
    for i,v in ipairs(d.frames) do if v==f then table.remove(d.frames,i) break end end
    if d.closing then return end
    if d.front==f then d.front=nil nextWindow(d) else tasks(d) end
end
function W.bounds(session,w,h)
    local d=session and session.window
    if d and d.byApp then return math.min(w,d.sw-8),math.min(h,d.sh-74) end
    return w,h
end
