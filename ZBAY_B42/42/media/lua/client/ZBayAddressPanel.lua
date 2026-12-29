require "ZBayKnoxWindows"
require "ISUI/ISPanel"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "ISUI/ISButton"
require "ISUI/Maps/ISMapDefinitions"
require "ZBayOrders"
ZBayAddressPanel=ISPanel:derive("ZBayAddressPanel")
local P=ZBayAddressPanel
local Map=ISPanel:derive("ZBayAddressMap")
local O,D=ZBayOrders,ZBayDelivery
local function tr(k) return getText("UI_ZBay_"..k) end

function Map:instantiate()
    self.javaObject=UIWorldMap.new(self)
    self.javaObject:setX(self.x)
    self.javaObject:setY(self.y)
    self.javaObject:setWidth(self.width)
    self.javaObject:setHeight(self.height)
    self.mapAPI=self.javaObject:getAPIv3()
    self.mapAPI:setMapItem(MapItem.getSingleton())
    MapUtils.initDefaultMapData(self)
    self.mapAPI:setBoundsFromWorld()
    MapUtils.initDefaultStyleV3(self)
    self.mapAPI:setBoolean("Isometric",false)
    self.mapAPI:setBoolean("HideUnvisited",true)
    self.mapAPI:setBoolean("Players",false)
    self.mapAPI:resetView()
    self.mapAPI:setZoom(18)
end
function Map:prerender() end
function Map:onMouseWheel(delta)
    self.mapAPI:zoomAt(self:getMouseX(),self:getMouseY(),delta)
    return true
end
function Map:onMouseDown(x,y)
    local a=self.mapAPI
    self.drag={x=x,y=y,cx=a:getCenterWorldX(),cy=a:getCenterWorldY(),zoom=a:getZoomF(),
        wx=a:uiToWorldX(x,y),wy=a:uiToWorldY(x,y)}
    return true
end
function Map:onMouseMove()
    local d,a=self.drag,self.mapAPI
    if not d then return end
    local x,y=self:getMouseX(),self:getMouseY()
    if not d.moved and math.abs(x-d.x)+math.abs(y-d.y)<5 then return true end
    d.moved=true
    a:centerOn(d.cx+d.wx-a:uiToWorldX(x,y,d.zoom,d.cx,d.cy),d.cy+d.wy-a:uiToWorldY(x,y,d.zoom,d.cx,d.cy))
    return true
end
function Map:onMouseUpOutside() self.drag=nil end
function Map:onMouseUp(x,y)
    local d,a=self.drag,self.mapAPI
    self.drag=nil
    if not d or d.moved or self.owner.tracking then return true end
    local closest,best=nil,64
    for _,v in ipairs(self.owner.offices) do
        local dx=a:worldToUIX(v.x+0.5,v.y+0.5)-x
        local dy=a:worldToUIY(v.x+0.5,v.y+0.5)-y
        local dist=dx*dx+dy*dy
        if dist<=best then closest,best=v,dist end
    end
    if closest then self.owner:choose(closest,false) return true end
    self.owner:choose({x=math.floor(a:uiToWorldX(x,y)),y=math.floor(a:uiToWorldY(x,y)),z=0},false)
    return true
end
-- Precompute horizontal runs for the three pin sizes and their dark rims.
local disks={}
for radius=3,7 do
    local runs={}
    for y=-radius,radius-1 do
        local x=math.floor(math.sqrt(radius*radius-(y+0.5)*(y+0.5))+0.5)
        local prev=runs[#runs]
        if prev and prev.x==x then prev.h=prev.h+1
        else runs[#runs+1]={x=x,y=y,h=1} end
    end
    disks[radius]=runs
end
local function disk(map,x,y,radius,r,g,b)
    for _,row in ipairs(disks[radius]) do
        map:drawRect(x-row.x,y+row.y,2*row.x,row.h,1,r,g,b)
    end
end
function Map:render()
    local a=self.mapAPI
    local function pin(v,r,g,b,size)
        if not v then return end
        local x=a:worldToUIX(v.x+0.5,v.y+0.5)
        local y=a:worldToUIY(v.x+0.5,v.y+0.5)
        if x<size or y<size or x>=self.width-size or y>=self.height-size then return end
        x,y=math.floor(x+0.5),math.floor(y+0.5)
        disk(self,x,y,size,0.05,0.1,0.15)
        disk(self,x,y,size-2,r,g,b)
    end
    for _,v in ipairs(self.owner.book.addresses) do pin(v,0.1,0.75,1,5) end
    for _,v in ipairs(self.owner.offices) do pin(v,1,0.72,0.12,7) end
    local s=self.owner.player:getSquare()
    if s then pin({x=s:getX(),y=s:getY()},0.2,1,0.4,6) end
    pin(self.owner.dest,1,0.24,0.24,7)
end

function P:close()
    self.nameBox:unfocus()
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    self.panel.addressPanel=nil
    self.panel:setVisible(true)
end
function P:choose(a,center)
    self.dest=D.copy(a)
    self.note=nil
    self.deleting=false
    self.nameBox:setText(a and not a.office and a.name or "")
    self.nameBox:setVisible(not self.tracking and not (a and a.office))
    self.remove:setVisible(not self.tracking and a~=nil and not a.office)
    self.use:setEnable(a~=nil)
    if self.focusDest then self.focusDest:setEnable(a~=nil) end
    self.use:setTitle(tr(a and a.office and "FreePickup" or "SaveDestination"))
    self.saved.selected=1
    self.post.selected=1
    if not a then return end
    local list=a.office and self.offices or self.book.addresses
    for i,v in ipairs(list) do
        if a.x==v.x and a.y==v.y and a.office==v.office then
            if a.office then self.post.selected=i+1 else self.saved.selected=i+1 end
        end
    end
    if center and self.map then self.map.mapAPI:centerOn(a.x+0.5,a.y+0.5) end
end
function P:save()
    if not self.dest or self.tracking then return end
    local ok,err=O.saveAddress(self.player,self.dest,self.nameBox:getText())
    if not ok then self.note=tr(err) return end
    self.panel.note=nil
    self.panel:quote()
    self:close()
end
function P:delete()
    if not self.dest or self.tracking then return end
    if not self.deleting then self.deleting=true self.note=tr("DeleteConfirm") return end
    O.removeAddress(self.player,self.dest)
    self:reload()
    self:choose(self.book.address,true)
    self.panel:quote()
end
function P:reload()
    self.saved:clear()
    self.saved:addOption(tr("SavedAddresses"))
    for _,v in ipairs(self.book.addresses) do self.saved:addOption(O.location(v)) end
    self.post:clear()
    self.post:addOption(tr(#self.offices>0 and "PostOffices" or "NoBranch"))
    for _,v in ipairs(self.offices) do
        self.post:addOption(v.name.."  /  "..math.floor(D.distance(self.player,v)).." m")
    end
    self.post:setEnabled(#self.offices>0)
end
function P:center(player)
    if not self.map then return end
    local a=self.dest
    if player then a=self.player:getSquare() end
    if not a then return end
    self.map.drag=nil
    if player then self.map.mapAPI:centerOn(a:getX()+0.5,a:getY()+0.5)
    else self.map.mapAPI:centerOn(a.x+0.5,a.y+0.5) end
end

function P:knoxResize(w,h)
    self:setWidth(w)
    self:setHeight(h)
    local half=math.floor((w-44)/2)
    self.saved:setWidth(half)
    self.post:setX(28+half)
    self.post:setWidth(half)
    self.back:setX(w-135)
    self.nameBox:setWidth(w-380)
    self.nameBox:setY(h-53)
    self.remove:setX(w-352)
    self.remove:setY(h-53)
    self.use:setX(w-224)
    self.use:setY(h-53)
    if self.map then
        self.map:setWidth(w-32)
        self.map:setHeight(h-(self.tracking and 177 or 218))
        self.locate:setX(w-248)
        self.locate:setY(h-(self.tracking and 75 or 116))
        self.focusDest:setX(w-129)
        self.focusDest:setY(self.locate.y)
    end
end

function P:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.backgroundColor={r=0.055,g=0.09,b=0.12,a=1}
    local function add(c) c:initialise() self:addChild(c) return c end
    local w,h=self.width,self.height
    local half=math.floor((w-44)/2)
    self.restWidth,self.restHeight=w,h
    self.offices=D.branches(self.player)
    self.saved=add(ISComboBox:new(16,53,half,30,self,function(p,c) p:choose(p.book.addresses[c.selected-1],true) end))
    self.post=add(ISComboBox:new(28+half,53,half,30,self,function(p,c) p:choose(p.offices[c.selected-1],true) end))
    self:reload()
    self.nameBox=add(ISTextEntryBox:new("",16,h-53,w-380,34))
    self.nameBox:setMaxTextLength(30)
    local button=ZBayKnoxUI.button
    self.remove=button(self,w-352,h-53,116,34,tr("DeleteAddress"),P.delete)
    self.use=button(self,w-224,h-53,208,34,tr("SaveDestination"),P.save)
    self.back=button(self,w-135,8,119,30,tr("Back"),P.close)
    self.nameBox.backgroundColor={r=0.04,g=0.18,b=0.32,a=1}
    if self.tracking then
        self.saved:setVisible(false)
        self.post:setVisible(false)
        self.use:setVisible(false)
    end
    if ZBayEconomy.option("DeliveryMap",true) and UIWorldMap then
        local map=Map:new(16,93,w-32,h-206)
        map.owner=self
        add(map)
        self.map=map
        self.locate=button(self,0,0,113,27,tr("MapMe"),function(p) p:center(true) end)
        self.focusDest=button(self,0,0,113,27,tr("Destination"),function(p) p:center(false) end)
    end
    self:knoxResize(w,h)
    self:choose(self.tracking or self.book.address,true)
    if self.map and not self.dest then
        local s=self.player:getSquare()
        self.map.mapAPI:centerOn(s:getX(),s:getY())
    end
end
function P:prerender()
    ISPanel.prerender(self)
    local U,w,h=ZBayKnoxUI,self.width,self.height
    local blue,ink=U.colors.navy,U.colors.ink
    local function line(y,t,c)
        self:setStencilRect(15,y,w-30,23)
        U.text(self,t,16,y,c or ink)
        self:clearStencilRect()
    end
    U.fill(self,0,0,w,h,{0.9,0.93,0.96})
    U.fill(self,0,0,w,43,blue)
    U.fill(self,0,43,w,3,U.colors.amber)
    U.image(self,"Orders",13,5,32,32)
    U.text(self,tr(self.tracking and "Track" or "Destinations"),56,9,U.colors.white,UIFont.Medium)
    if self.map then
        U.text(self,tr(self.tracking and "MapPan" or "MapChoose"),205,14,U.colors.white)
    end
    if self.tracking then
        local o=self.trackedOrder
        if self.panel.order and self.panel.order.id==o.id then o=self.panel.order end
        line(51,"ZBAY #"..o.id.."   /   "..tr(O.state(o)).."   /   "..O.location(self.dest),blue)
        line(72,tr("PlacedAt").." "..(o.placed or "--").."   /   "..tr("ETA").." "..o.eta
            ..(o.delay and "   /   +"..o.delay.." h" or ""))
        local dist=math.floor(D.distance(self.player,self.dest))
        line(h-36,tr("Destination").."   "..dist.." m   /   "..tr(o.mode or (o.fast and "Fast" or "Normal"))
            .."   /   "..tr("Fee").." $"..o.fee..(o.received and "   /   "..tr("Delivered").." "..o.received or ""),blue)
    else
        line(h-82,self.note or O.location(self.dest)..(self.dest and self.dest.office and "   /   "..tr("FreePickup") or "   "..tr("NameHint")),blue)
    end
    if not self.map then
        line(121,tr("MapOff"))
        if not self.tracking then line(150,tr("MarkHelp")) end
        return
    end
    U.edge(self,14,91,w-28,self.map.height+4,ink,U.colors.white,2)
    local y=self.locate.y+5
    local function legend(x,r,g,b,key)
        disk(self,x,y+9,6,0.06,0.12,0.2)
        disk(self,x,y+9,4,r,g,b)
        U.text(self,tr(key),x+10,y,ink)
    end
    legend(22,0.2,1,0.4,"MapPlayer")
    legend(106,1,0.24,0.24,"Destination")
    legend(217,1,0.72,0.12,"MapMail")
    legend(330,0.1,0.75,1,"MapSaved")
end
function P.open(panel,tracking)
    if panel.addressPanel then return end
    local n=panel.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=ZBayKnoxWindows.bounds(panel.shop.session,math.min(720,sw),math.min(486,sh))
    local p=P:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    p.player,p.panel,p.book,p.tracking=panel.player,panel,panel.book,tracking
    p.trackedOrder=tracking and panel.order or nil
    p:initialise()
    ZBayKnoxWindows.mount(p,panel.shop.session,"Orders", panel)
    panel.addressPanel=p
    panel:setVisible(false)
end
