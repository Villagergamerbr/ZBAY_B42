require "ISUI/ISButton"
-- Components are local to KnoxOS controls. Never patch vanilla ISUI classes.
ZBayKnoxUI={}
local U=ZBayKnoxUI
local C={
    ink={0.055,0.09,0.13},shell={0.78,0.76,0.67},light={0.96,0.94,0.85},
    edge={0.42,0.41,0.36},rim={0.25,0.24,0.21},face={0.79,0.8,0.77},
    white={1,1,0.98},dark={0.33,0.36,0.39},navy={0.05,0.16,0.36},
    teal={0.02,0.42,0.42},mint={0.45,1,0.72},amber={1,0.73,0.26},
    cyan={0.12,0.76,0.8},red={0.91,0.32,0.2},black={0.02,0.04,0.06}
}
U.colors=C
local textures={}
function U.image(p,id,x,y,w,h)
    if textures[id]==nil then textures[id]=getTexture("media/ui/KnoxOS/"..id..".png") or false end
    if textures[id] then
        p:drawTextureScaled(textures[id],x,y,w,h,1,1,1,1)
        return true
    end
    return false
end
function U.fill(p,x,y,w,h,c,a)
    if w>0 and h>0 then p:drawRect(x,y,w,h,a or 1,c[1],c[2],c[3]) end
end
function U.text(p,t,x,y,c,font,center)
    local draw=center and p.drawTextCentre or p.drawText
    draw(p,tostring(t),x,y,c[1],c[2],c[3],1,font or UIFont.Small)
end
local fill=U.fill
function U.edge(p,x,y,w,h,top,bottom,d)
    fill(p,x,y,w,d,top)
    fill(p,x,y+d,d,h-d,top)
    fill(p,x+d,y+h-d,w-d,d,bottom)
    fill(p,x+w-d,y+d,d,h-d,bottom)
end
function U.bevel(p,x,y,w,h,down)
    fill(p,x,y,w,h,C.face)
    U.edge(p,x,y,w,h,down and C.ink or C.white,down and C.white or C.ink,1)
    U.edge(p,x+1,y+1,w-2,h-2,down and C.dark or C.face,down and C.face or C.dark,1)
end
function U.mark(p,x,y,s)
    -- Four offset tiles, also used on the monitor badge.
    fill(p,x,y+s,s,s,C.cyan)
    fill(p,x+s+1,y,s,s,C.amber)
    fill(p,x+s+1,y+s+1,s,s,C.red)
    fill(p,x+2*s+2,y+s,s,s,C.teal)
end
function U.progress(p,x,y,w,v)
    U.bevel(p,x,y,w,18,true)
    local n=math.floor((w-6)/9)
    for i=1,math.floor(n*math.max(0,math.min(1,v))) do
        fill(p,x+3+(i-1)*9,y+3,7,12,C.navy)
    end
end
function U.button(parent,x,y,w,h,label,fn,paint)
    local b=ISButton:new(x,y,w,h,label,parent,fn)
    b:initialise()
    b.caption=label
    function b:setTitle(t) self.caption=t end
    b.prerender=function(self)
        local down=self.pressed or self.latched
        if paint then paint(self,down) return end
        U.bevel(self,0,0,self.width,self.height,down)
        local d=down and 1 or 0
        if self.mouseOver then U.edge(self,3,3,self.width-6,self.height-6,C.navy,C.navy,1) end
        local y=math.floor((self.height-getTextManager():getFontHeight(UIFont.Small))/2)
        U.text(self,self.caption,self.width/2+d,y+d,self.enable==false and C.dark or C.ink,nil,true)
    end
    b.render=function() end
    parent:addChild(b)
    return b
end
function U.monitor(p,x,y,w,h)
    local W,H=p.width,p.height
    fill(p,0,0,W,H,C.rim)
    fill(p,3,2,W-6,H-6,C.shell)
    U.edge(p,3,2,W-6,H-6,C.light,C.edge,3)
    U.edge(p,7,6,W-14,H-14,C.shell,C.edge,1)
    fill(p,x-13,y-13,w+26,h+26,C.rim)
    U.edge(p,x-13,y-13,w+26,h+26,C.edge,C.light,5)
    U.edge(p,x-8,y-8,w+16,h+16,C.rim,C.edge,3)
    fill(p,x-5,y-5,w+10,h+10,C.black)
    local by=y+h+18
    fill(p,x,by,151,23,C.rim)
    U.edge(p,x,by,151,23,C.edge,C.light,1)
    U.mark(p,x+7,by+5,6)
    U.text(p,"KNOX SYSTEMS",x+34,by+3,C.light)
    for i=0,12 do
        local vx=x+w-150+i*7
        fill(p,vx,by+4,4,15,C.light)
        fill(p,vx,by+4,3,14,C.rim)
    end
    fill(p,x+w-40,by+6,29,11,C.rim)
    fill(p,x+w-37,by+8,23,6,C.mint)
    fill(p,x+w-36,by+8,21,2,C.white)
end

function U.clipped(p,text,x,y,width,color,font)
    if width<=0 then return end
    p:setStencilRect(x,y,width,26)
    U.text(p,text,x,y,color,font)
    p:clearStencilRect()
end

function U.place(b,x,y,w,h)
    b:setX(x)
    b:setY(y)
    b:setWidth(w)
    b:setHeight(h)
end

-- A pressed tab retains its application color until another tab is selected.
function U.appButton(p,x,y,w,h,label,callback,palette,primary)
    return U.button(p,x,y,w,h,label,callback,function(b,down)
        local bg,fg=palette.paper,palette.ink
        if b.enable==false then bg,fg=U.colors.face,U.colors.dark
        elseif down then bg,fg=palette.ink,U.colors.white
        elseif b.mouseOver then bg=palette.tint
        elseif primary then bg,fg=palette.action,U.colors.white end
        U.fill(b,0,0,b.width,b.height,bg)
        U.edge(b,0,0,b.width,b.height,down and palette.ink or U.colors.white,down and U.colors.white or palette.ink,1)
        local y=math.floor((b.height-getTextManager():getFontHeight(UIFont.Small))/2)
        U.text(b,b.caption,b.width/2,y,fg,nil,true)
    end)
end
