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
function P:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.backgroundColor={r=0.055,g=0.09,b=0.12,a=1}
    local function add(c) c:initialise() self:addChild(c) return c end
    local w,h=self.width,self.height
    local half=math.floor((w-44)/2)
    self.offices=D.branches(self.player)
    self.saved=add(ISComboBox:new(16,53,half,30,self,function(p,c) p:choose(p.book.addresses[c.selected-1],true) end))
    self.post=add(ISComboBox:new(28+half,53,half,30,self,function(p,c) p:choose(p.offices[c.selected-1],true) end))
    self:reload()
    self.nameBox=add(ISTextEntryBox:new("",16,h-53,w-380,34))
    self.nameBox:setMaxTextLength(30)
    self.remove=add(ISButton:new(w-352,h-53,116,34,tr("DeleteAddress"),self,P.delete))
    self.use=add(ISButton:new(w-224,h-53,208,34,tr("SaveDestination"),self,P.save))
    add(ISButton:new(w-135,8,119,30,tr("Back"),self,P.close))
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
    end
    self:choose(self.tracking or self.book.address,true)
    if self.map and not self.dest then
        local s=self.player:getSquare()
        self.map.mapAPI:centerOn(s:getX(),s:getY())
    end
end
function P:prerender()
    ISPanel.prerender(self)
    local function line(y,t) self:drawText(t,16,y,0.82,0.96,1,1,UIFont.Small) end
    line(15,tr(self.tracking and "Track" or "Destinations"))
    if self.tracking then
        local o=self.panel.order
        line(54,"ZBAY-"..o.id.."   /   "..tr(O.state(o)).."   /   "..O.location(self.dest))
        line(73,tr("PlacedAt").." "..(o.placed or "--").."   /   "..tr("ETA").." "..o.eta
            ..(o.delay and "   /   +"..o.delay.." h" or ""))
    end
    if not self.map and not self.tracking then line(114,tr("MarkHelp")) end
    local h=self.height
    line(h-105,self.note or (self.map and tr("MapHint") or tr("SavedAddresses")))
    if self.tracking then
        local o=self.panel.order
        local dist=math.floor(D.distance(self.player,self.dest))
        line(h-80,tr("Destination").."   "..dist.." m   /   "..tr(o.mode or (o.fast and "Fast" or "Normal"))
            .."   /   "..tr("Fee").." $"..o.fee..(o.received and "   /   "..tr("Delivered").." "..o.received or ""))
    else line(h-82,O.location(self.dest)..(self.dest and self.dest.office and "   /   "..tr("FreePickup") or "   "..tr("NameHint"))) end
end
function P.open(panel,tracking)
    if panel.addressPanel then return end
    local n=panel.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=ZBayKnoxWindows.bounds(panel.shop.session,math.min(820,sw),math.min(610,sh))
    local p=P:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    p.player,p.panel,p.book,p.tracking=panel.player,panel,panel.book,tracking
    p:initialise()
    ZBayKnoxWindows.mount(p,panel.shop.session,"Orders", panel)
    panel.addressPanel=p
    panel:setVisible(false)
end
