require "ZBayKnoxWindows"
require "ZBayOrderPanel"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "ZBayCatalog"

ZBayShop = ISPanel:derive("ZBayShop")
local Shop = ZBayShop
local C = ZBayCatalog
local S,E=ZBayStock,ZBayEconomy
local active,history={},{}
local function syncPeer(peer,reply)
    if not peer then return end
    peer.balance=reply.balance
    if reply.seq then peer.seq=reply.seq end
    local panel=peer.orderPanel
    if panel and not panel.checkout then
        local n=#panel.book.list
        panel:select(panel.index==0 and n or math.min(panel.index,n))
    end
end
local submitted={}
Events.OnGameStart.Add(function() submitted={} end)

-- Store only quantities by full item type. Prices and availability come from the live catalog.
local function playerCart(player)
    local data=player:getModData()
    if type(data.ZBayCart)~="table" then data.ZBayCart={} end
    return data.ZBayCart
end
local function tr(key) return getText("UI_ZBay_" .. key) end

local function add(panel, child)
    child:initialise()
    panel:addChild(child)
    return child
end

local U,paint
function Shop:button(x,y,w,label,callback)
    return U.button(self,x,y,w,30,label,callback,paint)
end

function Shop:network(op,panel)
    if self.pending or not self.session.canUse() then return end
    local p,s=self.session.player,self.session.sq
    local db=E.data()
    local a={op=op,fromOrders=self.standalone==true,x=s:getX(),y=s:getY(),z=s:getZ(),revision=db.revision,stockRev=db.stockRev}
    if panel then
        a.address=panel.book.address
        a.fee=panel.fee
        a.mode=ZBayDelivery.mode(panel.fast)
        a.orderId=panel.order and panel.order.id or nil
    end
    if op=="buy" then
        if not self.seq or self.stamp~=S.stamp() or not self.basket or self.qty==0 then
            self.status=tr("Reprice")
            self:refresh(true)
            return
        end
        if not panel and not self.confirm then
            self.confirm=true
            self.status=tr("StockConfirm").." $"..self.amount
            return
        end
        a.cart={}
        for id,n in pairs(self.cart) do a.cart[id]=n end
        submitted[p:getOnlineID()]={cart=self.cart,items=a.cart,seq=self.seq}
        a.seq=self.seq
        a.stamp=self.stamp
        a.total=self.amount
    end
    self.confirm=false
    self.pending=true
    self.status=tr("Loading")
    sendClientCommand(p,"ZBayStock","request",a)
end
Events.OnServerCommand.Add(function(module,command,r)
    if module~="ZBayStock" then return end
    local p,peer=active[r.player],history[r.player]
    if r.fromOrders then p,peer=peer,p end
    if command=="arrival" then
        for i=0,getNumActivePlayers()-1 do
            local pl=getSpecificPlayer(i)
            if pl and pl:getOnlineID()==r.player then
                local book=ZBayOrders.book(pl)
                local index=#book.list+1
                for k,v in ipairs(book.list) do
                    if v.id==r.order.id then index=k break end
                end
                book.list[index]=r.order
                ZBayOrders.refreshPickups(pl)
                ZBayOrders.notify(pl,r.order)
                syncPeer(peer,r)
                if p then
                    p.balance=r.balance
                    if p.orderPanel and not p.orderPanel.checkout then p.orderPanel:select(p.orderPanel.index) end
                end
                break
            end
        end
        return
    end
    if command~="result" then return end
    -- A purchase can finish after the computer window has already closed.
    local sent=submitted[r.player]
    if sent and r.op=="buy" then
        submitted[r.player]=nil
        if (r.msg=="StockBought" or r.msg=="Placed") and r.seq==sent.seq+1 then
            for id,n in pairs(sent.items) do
                local left=(sent.cart[id] or 0)-n
                sent.cart[id]=left>0 and left or nil
            end
        end
    end
    if not p and not peer then return end
    if p then p.pending=false end
    local owner=(p or peer).session.player
    local book=ZBayOrders.book(owner)
    if r.orders then book.list=r.orders elseif r.op=="view" then book.list={} end
    ZBayOrders.refreshPickups(owner)
    syncPeer(peer,r)
    if not p then return end
    p.balance=r.balance
    p.seq=r.seq
    p.status=tr(r.msg)..(r.balance and "   $"..r.balance or "")
    if not p.standalone then p:refresh(false) end
    local panel=p.orderPanel
    if panel then
        if r.msg=="Placed" then panel.checkout=false panel:select(#book.list)
        elseif not panel.checkout then panel:select(panel.index==0 and #book.list or math.min(panel.index,#book.list)) end
        panel.note=tr(r.msg)
    end
end)

function Shop:refresh(reset)
    self.confirm=false
    self.fundsTick=0
    self.data=C.load()
    self.stamp=self.data.stamp
    for id,n in pairs(self.cart) do
        if type(n)~="number" or n<1 or n>999 or n~=math.floor(n) or not self.data.byId[id] or self.data.byId[id].blocked then
            self.cart[id]=nil
            self.status=tr("Reprice")
        elseif self.cart[id]>self.data.byId[id].left then
            local left=self.data.byId[id].left
            self.cart[id]=left>0 and left or nil
            self.status=tr("StockChanged")
        end
    end
    self.lastQuery=self.search:getText()
    self.lowText,self.highText=self.minimum:getText(),self.maximum:getText()
    local cat=self.data.categories[self.category.selected-1]
    local sub=cat and self.data.types[cat][self.sub.selected-1]
    local query=string.lower(self.lastQuery)
    local low,high=tonumber(self.lowText) or 0,tonumber(self.highText) or 1000000000
    local result={}
    local recent=self.section=="Recent"
    local function include(r)
        if r and not r.blocked and (self.section~="Feature" or (r.left>0 and (r.discount>0 or r.rare or r.demand>0))) and (not cat or r.cat==cat) and (not sub or r.sub==sub)
            and (query=="" or string.find(r.search,query,1,true))
            and r.price>=low and r.price<=high
            and (not self.onlyDeals or r.discount>0)
            and (not self.available or r.left>0)
            and (not self.rare or r.rare) and (not self.mods or r.modded)
            and (not self.favorite or self.saved.favorites[r.id]) then
            result[#result+1]=r
        end
    end
    if recent then
        for _,id in ipairs(self.saved.recent) do include(self.data.byId[id]) end
    else
        for _,r in ipairs(self.data.items) do include(r) end
    end
    local sort=self.sortOverride or self.prefs.sort or 1
    self.sort.selected=sort
    if sort>1 and not (recent and not self.sortOverride) then result=C.sortRows(result,sort) end
    self.rows=result
    if reset then self.offset=0 end
    if self.detail and (self.detail.blocked or self.data.byId[self.detail.id]~=self.detail) then self.detail=nil end
    self:sync()
end

local blue={0.04,0.23,0.49}
local link={0.05,0.29,0.62}
local gold={1,0.79,0.16}
local paper={1,1,0.99}
local pale={0.91,0.94,0.98}
local border={0.69,0.76,0.85}
local ink={0.06,0.13,0.23}
local green={0.01,0.39,0.24}
local red={0.71,0.14,0.09}
local function clipped(p,s,x,y,w,c,font)
    p:setStencilRect(x,y,w,26)
    U.text(p,s,x,y,c,font)
    p:clearStencilRect()
end
paint=function(b,down)
    local on=b.latched or down
    local bg=on and blue or b.mouseOver and (b.hoverColor or gold) or b.color or pale
    if b.enable==false then bg=pale end
    U.fill(b,0,0,b.width,b.height,bg)
    U.edge(b,0,0,b.width,b.height,border,blue,1)
    U.text(b,b.caption,b.width/2,math.floor((b.height-getTextManager():getFontHeight(UIFont.Small))/2),
        b.enable==false and {0.4,0.45,0.5} or bg==blue and paper or ink,nil,true)
end
local function pos(b,x,y,w,h)
    b:setX(x)
    b:setY(y)
    b:setWidth(w)
    b:setHeight(h)
end
local function texture(r)
    if r.texture==nil then
        local icons=r.script:getIconsForTexture()
        local icon=icons and not icons:isEmpty() and icons:get(0) or r.script:getIcon()
        r.texture=(icon and tryGetTexture("Item_"..icon)) or false
    end
    return r.texture
end
local function icon(p,r,x,y,size)
    if texture(r) then p:drawTextureScaledAspect2(r.texture,x,y,size,size,1,1,1,1) end
end
local function stock(r)
    if not E.option("LimitedStock",true) then return "" end
    return r.left==0 and tr("SoldOut") or tr(r.rare and "Rare" or "Stock").." "..r.left
end
local function priceNote(r)
    if r.discount>0 then return "-"..r.discount.."%  ($"..r.regular..")" end
    if r.demand>0 then return tr("Demand").." +"..r.demand.."%" end
    return ""
end
local function kg(n) return math.floor(n*100+0.5)/100 .." kg" end
local function product(p,c,b)
    local r=c.row
    if not r then return end
    if b.mouseOver then p.hoverId=r.id end
    local w=b.width
    local n=p.cart[r.id] or 0
    local grid=p.grid and not c.side and not p.detail
    U.fill(b,0,0,w,b.height,b.mouseOver and {1,0.97,0.8} or n>0 and {0.9,0.97,0.94} or paper)
    U.edge(b,0,0,w,b.height,border,border,1)
    if c.side then
        icon(b,r,5,7,30)
        clipped(b,r.name,40,4,w-72,blue)
        U.text(b,n.." x $"..r.price.."  =  $"..n*r.price,40,24,ink)
    elseif p.detail then
        icon(b,r,14,16,72)
        clipped(b,r.name,100,13,w-140,blue,UIFont.Medium)
        clipped(b,r.cat.."  /  "..r.sub.."     "..kg(r.weight),100,48,w-110,ink)
        clipped(b,"$"..r.price.."    "..priceNote(r).."    "..stock(r),100,75,w-110,green)
        local s=r.script
        local key=s.getTooltip and s:getTooltip()
        local desc=key and getTextOrNull(key)
        clipped(b,desc or r.name.."  /  "..r.cat,14,112,w-28,ink)
        if s.getHungerChange and (s:getHungerChange()~=0 or s:getThirstChange()~=0) then
            U.text(b,tr("ShopHunger").." "..s:getHungerChange().."     "..tr("ShopThirst").." "..s:getThirstChange(),14,144,ink)
        elseif s.getMaxDamage and s:getMaxDamage()>0 then
            U.text(b,tr("ShopDamage").." "..s:getMinDamage().." - "..s:getMaxDamage().."     "..tr("ShopRange").." "..s:getMaxRange(),14,144,ink)
        end
        U.text(b,tr("ShopQty").."   /   "..kg(n*r.weight).."   /   $"..n*r.price,14,b.height-78,blue)
    elseif grid then
        icon(b,r,9,8,42)
        U.text(b,"$"..r.price,59,6,blue,UIFont.Medium)
        U.text(b,priceNote(r),59,31,green)
        clipped(b,r.name,8,57,w-16,link)
        clipped(b,kg(r.weight).."    "..stock(r),8,80,w-16,r.left==0 and red or ink)
    else
        if w<406 then
            icon(b,r,6,6,34)
            clipped(b,r.name,46,4,w-78,link)
            clipped(b,kg(r.weight).."   "..stock(r),46,25,w-52,r.left==0 and red or ink)
            clipped(b,"$"..r.price.."   "..priceNote(r),8,51,w-119,green)
            return
        end
        icon(b,r,6,10,36)
        clipped(b,r.name,48,5,w-205,link)
        clipped(b,kg(r.weight).."   "..stock(r).."   "..priceNote(r),48,29,w-162,r.left==0 and red or ink)
        U.text(b,"$"..r.price,w-143,5,green)
    end
end

function Shop:assign(c,n)
    if self.pending or not c.row then return end
    if self.stamp~=S.stamp() then self:refresh(false) return end
    local r=c.row
    if not n or n<0 or n>math.min(999,r.left) or n~=math.floor(n) then
        self.status=tr("ShopInvalid").." "..math.min(999,r.left)
        return
    end
    self.cart[r.id]=n>0 and n or nil
    self.status=nil
    self:sync()
end

function Shop:inspect(r)
    if self.detail then self.quantity:unfocus() end
    self.detail=r
    if r then
        local t=self.saved.recent
        for i=#t,1,-1 do if t[i]==r.id then table.remove(t,i) end end
        table.insert(t,1,r.id)
        if #t>24 then table.remove(t) end
    end
    self:sync()
end

local function makeCell(p,side)
    local c={side=side}
    c.open=U.button(p,0,0,1,1,"Product",function()
        if c.row and (side or not p.detail) then p:inspect(c.row) end
    end,function(b) product(p,c,b) end)
    local function adjust(delta)
        return function() if c.row then p:assign(c,(p.cart[c.row.id] or 0)+delta) end end
    end
    c.minus=p:button(0,0,25,"-",adjust(-1))
    c.plus=p:button(0,0,25,"+",adjust(1))
    c.mark=p:button(0,0,25,side and "X" or "*",function()
        if not c.row then return end
        if side then p:assign(c,0) return end
        local f,id=p.saved.favorites,c.row.id
        f[id]=not f[id] or nil
        if p.favorite and not f[id] then p.detail=nil end
        p:refresh(false)
    end)
    c.count=p:button(0,0,43,"0",function() if c.row then p:inspect(c.row) end end)
    return c
end

local function bind(p,list,i,r,x,y,w,h,side)
    local c=list[i]
    if not c and not r then return end
    if not c then c=makeCell(p,side) list[i]=c end
    c.row=r
    local detail=not side and p.detail
    for _,b in ipairs({c.open,c.minus,c.plus,c.mark,c.count}) do b:setVisible(r~=nil) end
    if not r then return end
    local n=p.cart[r.id] or 0
    pos(c.open,x,y,w,h)
    local right=x+w-5
    local by=y+h-30
    pos(c.mark,right-24,y+3,24,23)
    c.mark.color=not side and p.saved.favorites[r.id] and gold or pale
    c.minus:setEnable(n>0)
    c.plus:setEnable(n<math.min(999,r.left))
    c.count:setVisible(not detail)
    c.count:setTitle(tostring(n))
    if detail then
        pos(c.minus,x+12,by-6,30,28)
        pos(c.plus,x+109,by-6,30,28)
        pos(p.quantity,x+46,by-6,59,28)
        pos(p.apply,x+144,by-6,w<360 and 74 or 100,28)
        local backWidth=w<360 and 72 or 96
        pos(p.back,right-backWidth,by-6,backWidth,28)
        p.quantity:setText(tostring(n))
    else
        pos(c.minus,right-101,by,26,25)
        pos(c.count,right-73,by,45,25)
        pos(c.plus,right-26,by,26,25)
    end
end

function Shop:layoutRows()
    local w,h=self.width,self.height
    local pane=self.basket and 228 or 0
    local left=self.filtersOpen and 168 or 6
    local width=w-left-14-pane
    local area=h-129
    local cols=self.grid and math.max(1,math.floor(width/201)) or 1
    local line=self.grid and 144 or (width<410 and 82 or 62)
    local lines=math.max(1,math.floor(area/line))
    self.columns,self.capacity=cols,cols*lines
    self.limit=math.max(0,math.ceil(#self.rows/cols)-lines)
    self.offset=math.min(self.offset,self.limit)
    local cw=math.floor(width/cols)
    for i=1,math.max(#self.controls,self.capacity) do
        if self.detail then
            bind(self,self.controls,i,i==1 and self.detail or nil,left,99,width-4,area-3)
        else
            local index=self.offset*cols+i
            bind(self,self.controls,i,i<=self.capacity and self.rows[index] or nil,
                left+((i-1)%cols)*cw,99+math.floor((i-1)/cols)*line,cw-4,line-4)
        end
    end
    if self.detail then
        self.apply:bringToTop()
        self.back:bringToTop()
        self.quantity:bringToTop()
    end
    self.apply:setVisible(self.detail~=nil)
    self.back:setVisible(self.detail~=nil)
    self.quantity:setVisible(self.detail~=nil)
    local slots=math.max(1,math.floor((h-249)/79))
    self.sideLimit=math.max(0,#self.cartRows-slots)
    self.scrollCart=math.min(self.scrollCart,self.sideLimit)
    for i=1,math.max(#self.sideRows,slots) do
        bind(self,self.sideRows,i,self.basket and i<=slots and self.cartRows[self.scrollCart+i] or nil,
            w-222,102+(i-1)*79,215,76,true)
    end
    self.up:setEnable(self.scrollCart>0)
    self.down:setEnable(self.scrollCart<self.sideLimit)
    self.rail:setVisible(not self.detail and self.limit>0)
    pos(self.rail,w-pane-16,99,13,area-3)
end

function Shop:sync()
    self.confirm=false
    self.qty,self.amount=C.total(self.data,self.cart)
    if not self.qty then self.qty,self.amount=0,0 self.status=tr("StockChanged") end
    self.weight,self.savings=0,0
    local rows={}
    for id,n in pairs(self.cart) do
        local r=self.data.byId[id]
        if r then
            rows[#rows+1]=r
            self.weight=self.weight+n*r.weight
            self.savings=self.savings+n*(r.regular-r.price)
        end
    end
    self.parcelLimit,self.parcelError=ZBayDelivery.parcelLimit(self.cart)
    if not self.parcelError and self.weight>self.parcelLimit+0.0001 then self.parcelError="Heavy" end
    self.cartRows=C.sortRows(rows)
    self.toggle:setTitle(tr("Cart").." ("..self.qty..")")
    self.toggle.latched=self.basket
    for _,b in ipairs({self.up,self.down,self.clear,self.verify,self.checkout}) do b:setVisible(self.basket) end
    self.clear:setEnable(self.qty>0)
    self.checkout:setEnable(self.qty>0 and not self.parcelError and not self.pending)
    self.verify:setEnable(isClient() or self.qty>0)
    for k,b in pairs(self.flags) do b.latched=self[k] end
    self.recent.latched=self.section=="Recent"
    self.feature.latched=self.section=="Feature"
    self.view:setTitle(tr(self.grid and "ShopList" or "ShopGrid"))
    self:layoutRows()
end

function Shop:onMouseWheel(delta)
    if self.basket and self:getMouseX()>self.width-228 then
        self.scrollCart=math.max(0,math.min(self.sideLimit,self.scrollCart+delta))
    elseif not self.detail then
        self.offset=math.max(0,math.min(self.limit,self.offset+delta))
    end
    self:layoutRows()
    return true
end

function Shop:selectCategory()
    self.sub:clear()
    self.sub:addOption(tr("Types"))
    local cat=self.data.categories[self.category.selected-1]
    if cat then
        for _,name in ipairs(self.data.types[cat]) do self.sub:addOption(name) end
    end
    self.sub.selected=1
    self.sub:setEnabled(cat~=nil)
    self.detail=nil
    self:refresh(true)
end

function Shop:showCart()
    ZBayKnoxWindows.blur(self)
    self.basket=not self.basket
    self:refresh(false)
end

function Shop:knoxResize(w,h)
    self:setWidth(w)
    self:setHeight(h)
    pos(self.search,113,9,w-474,29)
    pos(self.go,w-356,9,68,29)
    pos(self.orders,w-282,9,111,29)
    pos(self.toggle,w-165,9,123,29)
    pos(self.exit,w-36,9,28,29)
    pos(self.view,w-108,49,100,25)
    pos(self.up,w-68,79,28,21)
    pos(self.down,w-37,79,28,21)
    pos(self.clear,w-222,h-96,78,28)
    pos(self.verify,w-140,h-96,133,28)
    pos(self.checkout,w-222,h-63,215,30)
    self:layoutRows()
end

local function reset(p)
    p.detail,p.section,p.sortOverride=nil,nil,nil
    p.search:setText("")
    p.minimum:setText("")
    p.maximum:setText("")
    for k in pairs(p.flags) do p[k]=false end
    p.category.selected=1
    p:selectCategory()
end

function Shop:initialise()
    ISPanel.initialise(self)
    U=ZBayKnoxUI
    local w,h=self.width,self.height
    self.restWidth,self.restHeight=w,h
    self.moveWithMouse=true
    self.data=C.load()
    local player=self.session.player
    self.cart=playerCart(player)
    self.prefs=ZBayOrders.preferences(player)
    local data=player:getModData()
    if type(data.ZBayBrowse)~="table" then data.ZBayBrowse={} end
    self.saved=data.ZBayBrowse
    for _,k in ipairs({"favorites","recent"}) do
        if type(self.saved[k])~="table" then self.saved[k]={} end
    end
    self.grid=self.saved.grid==true
    self.basket,self.filtersOpen=false,true
    self.offset,self.scrollCart=0,0
    self.controls,self.sideRows,self.flags={},{},{}
    self.onlyDeals=self.prefs.deals==true
    self.available=self.prefs.inStock==true
    self.home=self:button(7,8,99,"ZBAY",reset)
    self.home.prerender=function(b)
        U.image(b,"Shop",1,0,31,31)
        U.text(b,"ZBAY",37,3,gold,UIFont.Medium)
    end
    local function entry(x,y,width,len)
        local box=add(self,ISTextEntryBox:new("",x,y,width,28))
        box.backgroundColor={r=0.06,g=0.13,b=0.23,a=1}
        box:setMaxTextLength(len)
        if len<80 then box:setOnlyNumbers(true) end
        return box
    end
    local function find()
        self.quantity:unfocus()
        self.detail=nil
        self:refresh(true)
    end
    self.search=entry(113,9,200,80)
    self.search.onCommandEntered=find
    self.go=self:button(0,0,68,tr("Search"),function(p)
        ZBayKnoxWindows.blur(p)
        p.filtersOpen=not p.filtersOpen
        p.go.color=p.filtersOpen and gold or pale
        p.go.hoverColor=p.filtersOpen and gold or border
        for _,b in ipairs(p.filterControls) do b:setVisible(p.filtersOpen) end
        for _,b in pairs(p.flags) do b:setVisible(p.filtersOpen) end
        find()
    end)
    self.go.hoverColor=gold
    self.go.color=self.filtersOpen and gold or pale
    self.instant=isClient() and not E.option("MPShipping",true)
    self.orders=self:button(0,0,111,tr("Orders"),function(p) ZBayOrderPanel.open(p,false) end)
    self.orders:setVisible(not self.instant)
    self.toggle=self:button(0,0,123,tr("Cart"),Shop.showCart)
    self.exit=self:button(0,0,28,tr("Desktop"),Shop.close)
    self.exit:setTitle("X")
    self.view=self:button(0,0,100,tr("ShopGrid"),function(p)
        p.grid=not p.grid
        p.saved.grid=p.grid
        p.detail=nil
        p.offset=0
        p:sync()
    end)
    self.category=add(self,ISComboBox:new(7,103,150,27,self,Shop.selectCategory))
    self.category:addOption(tr("Categories"))
    for _,name in ipairs(self.data.categories) do self.category:addOption(name) end
    self.category.selected=1
    self.sub=add(self,ISComboBox:new(7,134,150,27,self,find))
    self.sort=add(self,ISComboBox:new(7,166,150,27,self,function(p)
        p.sortOverride=p.sort.selected
        find()
    end))
    for _,box in ipairs({self.category,self.sub,self.sort}) do
        box.backgroundColor={r=0.04,g=0.23,b=0.49,a=1}
    end
    for i=1,7 do self.sort:addOption(tr("ShopSort"..i)) end
    self.minimum=entry(7,216,72,7)
    self.maximum=entry(85,216,72,7)
    self.minimum.onCommandEntered=find
    self.maximum.onCommandEntered=find
    local function flag(key,label,y)
        local b=self:button(7,y,150,tr(label),function(p)
            p[key]=not p[key]
            find()
        end)
        self.flags[key]=b
    end
    flag("onlyDeals","Deals",250)
    flag("favorite","ShopFavorites",282)
    flag("available","ShopAvailable",314)
    flag("rare","ShopRare",346)
    flag("mods","ShopMods",378)
    local clearFilters=self:button(7,413,150,tr("ShopReset"),reset)
    self.filterControls={self.category,self.sub,self.sort,self.minimum,self.maximum,clearFilters}
    self.recent=self:button(116,49,110,tr("ShopRecent"),function(p)
        p.section=p.section~="Recent" and "Recent" or nil
        p.sortOverride=nil
        find()
    end)
    self.feature=self:button(7,49,105,tr("ShopFeatured"),function(p)
        p.section=p.section~="Feature" and "Feature" or nil
        find()
    end)
    self.quantity=entry(0,0,60,3)
    local function apply() self:assign(self.controls[1],tonumber(self.quantity:getText())) end
    self.quantity.onCommandEntered=apply
    self.apply=self:button(0,0,100,tr("ShopApply"),apply)
    self.back=self:button(0,0,100,tr("Back"),function(p) p:inspect(nil) end)
    self.up=self:button(0,0,28,"<",function(p) p.scrollCart=math.max(0,p.scrollCart-1) p:layoutRows() end)
    self.down=self:button(0,0,28,">",function(p) p.scrollCart=p.scrollCart+1 p:layoutRows() end)
    self.clear=self:button(0,0,78,tr("ShopClear"),function(p)
        if p.pending then return end
        if p.status~=tr("ShopClearHelp") then p.status=tr("ShopClearHelp") return end
        for id in pairs(p.cart) do p.cart[id]=nil end
        p.status=nil
        p:sync()
    end)
    self.rail=U.button(self,0,0,13,200,"Scroll",function() end,function(b)
        U.fill(b,0,0,b.width,b.height,pale)
        U.fill(b,1,math.floor((b.height-28)*self.offset/math.max(1,self.limit)),11,28,link)
    end)
    local function scroll(y)
        self.offset=math.max(0,math.min(self.limit,math.floor((y-14)*self.limit/(self.rail.height-28)+0.5)))
        self:layoutRows()
    end
    function self.rail:onMouseDown(x,y) self.drag=true self:setCapture(true) scroll(y) return true end
    function self.rail:onMouseMove() if self.drag then scroll(self:getMouseY()) end return true end
    self.rail.onMouseMoveOutside=self.rail.onMouseMove
    function self.rail:onMouseUp() self.drag=nil self:setCapture(false) return true end
    self.rail.onMouseUpOutside=self.rail.onMouseUp
    self.verify = self:button(w-180,h-98,168,tr("Check"),function(p)
        if isClient() then p:network("view") return end
        local ok,cash = C.checkFunds(p.data,p.cart,p.session.player)
        if cash then
            local a=ZBayBank.account(p.session.player)
            p.status=tr("Cash").." $"..cash.." / "..tr(ok and "Enough" or "Short")
            if not ok then p.status=p.status.."   "..tr("MissingFunds").." $"..(p.amount-cash) end
            if a then p.status=p.status.."   |   "..tr("Balance").." $"..a.balance end
        end
    end)
    local instant=self.instant
    self.checkout=self:button(w-180,h-57,168,tr(instant and "StockBuy" or "ReviewOrder"),function(p)
        if instant then p:network("buy") elseif not p.pending then ZBayOrderPanel.open(p,true) end
    end)
    self.checkout.color=gold
    self:selectCategory()
    self:knoxResize(w,h)
end

function Shop:funds()
    if isClient() then return tr("Wallet").." "..(self.balance and "$"..self.balance or "...") end
    if not self.fundsTick or self.fundsTick<=0 then
        local p=self.session.player
        self.cash=ZBayBank.cash(p)
        local a=ZBayBank.account(p)
        self.bank=a and a.balance or 0
        self.fundsTick=45
    end
    self.fundsTick=self.fundsTick-1
    return tr("Cash").." $"..self.cash.."      /      Knox Bank $"..self.bank
end

function Shop:prerender()
    if self.stamp~=S.stamp() then
        if isClient() and E.data().saleDay~=E.day() then ZBayEconomyPanel.sync(self.session) end
        self.status=tr("Reprice")
        self:refresh(true)
    end
    ISPanel.prerender(self)
    local w,h = self.width,self.height
    if self.search:getText()~=self.lastQuery or self.minimum:getText()~=self.lowText or self.maximum:getText()~=self.highText then
        if self.detail then self.quantity:unfocus() end
        self.detail=nil
        self:refresh(true)
    end
    U.fill(self,0,0,w,h,paper)
    U.fill(self,0,0,w,46,blue)
    U.fill(self,0,45,w,3,gold)
    U.fill(self,0,48,w,29,pale)
    if self.filtersOpen then U.fill(self,0,77,163,h-77,pale) end
    clipped(self,self:funds(),238,54,w-351,blue)
    if self.filtersOpen then
        U.text(self,tr("ShopFilter"),8,80,blue)
        U.text(self,tr("ShopPrices"),8,196,ink)
    end
    local left=self.filtersOpen and 170 or 8
    U.text(self,self.detail and tr("ShopDetail") or tr("Catalog").."   /   "..#self.rows,left,79,blue)
    if #self.rows==0 and not self.detail then U.text(self,tr("None"),left+10,125,ink) end
    if self.basket then
        local x=w-222
        U.fill(self,x-6,77,228,h-77,pale)
        U.text(self,tr("Cart").."   /   "..self.qty,x,80,blue)
        if self.qty==0 then U.text(self,tr("Empty"),x,113,ink) end
        U.text(self,kg(self.weight).." / "..self.parcelLimit.." kg",x,h-144,self.parcelError and red or ink)
        U.text(self,tr("ShopSubtotal").."  $"..self.amount,x,h-124,blue,UIFont.Medium)
    end
    U.fill(self,0,h-27,w,27,blue)
    local msg=self.hoverId or self.status or (self.parcelError and tr(self.parcelError)) or (self.parcelLimit==40 and tr("GeneratorLimit")) or tr(self.instant and "StockReview" or "ShopHint")
    clipped(self,msg,9,h-23,w-155,paper)
    U.text(self,tr("Total").." $"..self.amount,w-137,h-23,gold)
    self.hoverId=nil
end

function Shop:close()
    if isClient() then active[self.session.player:getOnlineID()]=nil end
    if self.orderPanel then self.orderPanel:close() end
    ZBayKnoxWindows.blur(self)
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    self.session.shop = nil
    if self.session.window then self.session.window:setVisible(true) end
end

-- Use the order protocol without creating a storefront or loading the whole catalog.
function Shop.openOrders(session)
    if session.orders or not session.canUse() then return end
    local n=session.player:getPlayerNum()
    local source={standalone=true,session=session,amount=0,network=Shop.network,
        x=getPlayerScreenLeft(n),y=getPlayerScreenTop(n),width=getPlayerScreenWidth(n),height=getPlayerScreenHeight(n)}
    function source:detach()
        if isClient() then history[session.player:getOnlineID()]=nil end
    end
    ZBayOrderPanel.open(source,false)
    if isClient() then
        history[session.player:getOnlineID()]=source
        source:network("view")
    end
end

function Shop.open(session)
    if session.shop then session.shop:bringToTop() return end
    local n = session.player:getPlayerNum()
    local sw,sh = getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h = ZBayKnoxWindows.bounds(session,math.min(720,sw),math.min(490,sh))
    w,h=math.max(w,math.min(sw,720)),math.max(h,math.min(sh,480))
    local panel = Shop:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    panel.session = session
    panel:initialise()
    ZBayKnoxWindows.mount(panel,session,"Shop")
    session.shop = panel
    if isClient() then
        active[session.player:getOnlineID()]=panel
        panel:network("view")
    end

end
