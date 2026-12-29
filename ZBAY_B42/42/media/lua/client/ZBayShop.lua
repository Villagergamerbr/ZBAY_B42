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

function Shop:button(x,y,w,label,callback)
    return add(self, ISButton:new(x,y,w,30,label,self,callback))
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
    if reset then self.page = 1 end
    local cat = self.data.categories[self.category.selected - 1]
    local sub = cat and self.data.types[cat][self.sub.selected - 1]
    if self.basket then
        self.rows = C.filter(self.data, nil, nil, "", self.cart)
    else
        self.rows = C.filter(self.data, cat, sub, self.search:getText())
        local prefs=ZBayOrders.preferences(self.session.player)
        if self.onlyDeals or prefs.inStock then
            local offers={}
            for _,r in ipairs(self.rows) do
                if (not self.onlyDeals or r.discount>0) and (not prefs.inStock or r.left>0) then offers[#offers+1]=r end
            end
            self.rows=offers
        end
        if prefs.sort==2 or prefs.sort==3 then self.rows=C.sortRows(self.rows,prefs.sort) end
    end
    self.pages = math.max(1, math.ceil(#self.rows / self.capacity))
    self.page = math.min(self.pages, math.max(1, self.page))
    self:sync()
end

function Shop:sync()
    self.confirm=false
    self.qty, self.amount = C.total(self.data, self.cart)
    if not self.qty then self.qty,self.amount=0,0 self.status=tr("StockChanged") end
    self.prev:setEnable(self.page > 1)
    self.nextPage:setEnable(self.page < self.pages)
    self.toggle:setTitle(self.basket and tr("Catalog") or tr("Cart") .. " (" .. self.qty .. ")")
    self.checkout:setVisible(self.basket == true)
    self.checkout:setEnable(self.qty > 0)
    self.verify:setEnable(isClient() or self.qty > 0)
    for i, controls in ipairs(self.controls) do
        local row = self.rows[(self.page-1)*self.capacity+i]
        controls.row = row
        controls.minus:setVisible(row ~= nil)
        controls.plus:setVisible(row ~= nil)
        if row then
            local n = self.cart[row.id] or 0
            controls.minus:setEnable(n > 0)
            controls.plus:setEnable(n < row.left)
            if row.texture == nil then
                local icons = row.script:getIconsForTexture()
                local icon = icons and not icons:isEmpty() and icons:get(0) or row.script:getIcon()
                row.texture = (icon and tryGetTexture("Item_" .. icon)) or false
            end
        end
    end
end

function Shop:change(controls, delta)
    if self.pending then return end
    if self.stamp~=S.stamp() then self:refresh(false) return end
    if self.confirm then self.status=nil end
    local row = controls.row
    if row and C.change(self.data, self.cart, row.id, delta) then
        self.status = nil
        if self.basket and not self.cart[row.id] then self:refresh(false) else self:sync() end
    end
end

function Shop:selectCategory()
    self.sub:clear()
    self.sub:addOption(tr("Types"))
    local cat = self.data.categories[self.category.selected-1]
    if cat then
        for _, name in ipairs(self.data.types[cat]) do self.sub:addOption(name) end
    end
    self.sub.selected = 1
    self.sub:setEnabled(cat ~= nil)
    self:refresh(true)
end

function Shop:showCart()
    self.search:unfocus()
    self.basket = not self.basket
    for _, control in ipairs(self.filters) do control:setVisible(not self.basket) end
    if self.basket then self.savedPage = self.page else self.page = self.savedPage end
    self:refresh(self.basket)
end

function Shop:initialise()
    ISPanel.initialise(self)
    local w,h = self.width,self.height
    self.moveWithMouse = true
    self.backgroundColor = {r=0.065,g=0.10,b=0.13,a=1}
    self.data = C.load()
    self.cart = playerCart(self.session.player)
    self:button(w-154,8,142,tr("Desktop"),function(p) p:close() end)
    self.toggle = self:button(w-330,8,166,tr("Cart"),Shop.showCart)
    local third = math.floor((w-124)/3)
    self.category = add(self,ISComboBox:new(12,81,third,30,self,Shop.selectCategory))
    self.category:addOption(tr("Categories"))
    for _, name in ipairs(self.data.categories) do self.category:addOption(name) end
    self.category.selected = 1
    self.sub = add(self,ISComboBox:new(20+third,81,third,30,self,function(p) p:refresh(true) end))
    self.search = add(self,ISTextEntryBox:new("",28+2*third,81,third,30))
    self.search:setMaxTextLength(80)
    self.search.onCommandEntered = function() self:refresh(true) end
    local go = self:button(36+3*third,81,w-48-3*third,tr("Search"),function(p) p:refresh(true) end)
    self.filters = {self.category,self.sub,self.search,go}
    self.deals=self:button(238,h-98,114,tr("Deals"),function(p)
        p.onlyDeals=not p.onlyDeals
        p.deals:setTitle(tr(p.onlyDeals and "Catalog" or "Deals"))
        p:refresh(true)
    end)
    self.onlyDeals=ZBayOrders.preferences(self.session.player).deals==true
    if self.onlyDeals then self.deals:setTitle(tr("Catalog")) end
    table.insert(self.filters,self.deals)
    self.controls = {}
    self.line = math.max(54,2*getTextManager():getFontHeight(UIFont.Small)+12)
    self.capacity = math.max(1,math.floor((h-236)/self.line))
    for i=1,self.capacity do
        local pair = {}
        local y = 122+(i-1)*self.line+(self.line-30)/2
        pair.minus = self:button(w-136,y,36,"-",function(p) p:change(pair,-1) end)
        pair.plus = self:button(w-54,y,36,"+",function(p) p:change(pair,1) end)
        self.controls[i] = pair
    end
    self.prev = self:button(12,h-98,44,"<",function(p)
        if p.page > 1 then p.page=p.page-1 p:sync() end
    end)
    self.nextPage = self:button(182,h-98,44,">",function(p)
        if p.page < p.pages then p.page=p.page+1 p:sync() end
    end)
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
    local instant=isClient() and not E.option("MPShipping",true)
    if not instant then self:button(w-484,8,144,tr("Orders"),function(p) ZBayOrderPanel.open(p,false) end) end
    self.checkout=self:button(w-180,h-57,168,tr(instant and "StockBuy" or "ReviewOrder"),function(p)
        if instant then p:network("buy") elseif not p.pending then ZBayOrderPanel.open(p,true) end
    end)
    self:selectCategory()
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
    self:drawRect(1,1,w-2,44,1,0.06,0.19,0.32)
    self:drawText("ZBAY   /   " .. tr(self.basket and "Cart" or "Shop"),16,10,0.75,1,0.94,1,UIFont.Medium)
    self:drawRect(1,45,w-2,28,1,0.08,0.16,0.20)
    self:drawText(self:funds(),16,49,0.56,1,0.83,1,UIFont.Small)
    if self.basket then self:drawText(tr(isClient() and (E.option("MPShipping",true) and "MPPaid" or "StockReview") or "Review"),16,86,1,1,1,1,UIFont.Small) end
    if #self.rows == 0 then
        self:drawTextCentre(tr(self.basket and "Empty" or "None"),w/2,h/2,1,1,1,1,UIFont.Medium)
    end
    for i, ctrl in ipairs(self.controls) do
        local row = ctrl.row
        if row then
            local y = 122+(i-1)*self.line
            local n = self.cart[row.id] or 0
            self:drawRect(12,y,w-24,self.line-2,1,0.10,n>0 and 0.26 or 0.16,0.20)
            if row.texture then
                self:drawTextureScaledAspect2(row.texture,20,y+(self.line-36)/2,36,36,1,1,1,1)
            end
            self:setStencilRect(62,y,w-428,self.line-2)
            self:drawText(row.name,64,y+4,1,1,1,1,UIFont.Small)
            self:drawText(row.id,64,y+self.line/2,0.67,0.80,0.86,1,UIFont.Small)
            self:clearStencilRect()
            if E.option("LimitedStock",true) then
                local label=row.left==0 and tr("SoldOut") or (tr(row.rare and "Rare" or "Stock").." "..row.left)
                self:drawTextRight(label,w-275,y+4,1,row.left==0 and 0.44 or 0.85,0.54,1,UIFont.Small)
            end
            if row.discount>0 then
                self:drawTextRight("-"..math.floor(100*(row.regular-row.price)/row.regular+0.5).."%  ($"..row.regular..")",w-275,y+self.line/2,0.55,1,0.79,1,UIFont.Small)
            elseif row.demand>0 then
                self:drawTextRight(tr("Demand").." +"..row.demand.."%",w-275,y+self.line/2,1,0.75,0.52,1,UIFont.Small)
            end
            self:drawTextRight("$" .. row.price,w-152,y+4,0.55,1,0.79,1,UIFont.Small)
            if n>0 then self:drawTextRight("= $" .. n*row.price,w-152,y+self.line/2,1,1,1,1,UIFont.Small) end
            self:drawTextCentre(tostring(n),w-77,y+(self.line-20)/2,1,1,1,1,UIFont.Small)
        end
    end
    self:drawTextCentre(self.page .. " / " .. self.pages,119,h-93,1,1,1,1,UIFont.Small)
    self:drawTextRight(tr("Total") .. " $" .. self.amount,w-194,h-93,0.55,1,0.79,1,UIFont.Medium)
    self:setStencilRect(12,h-56,w-200,36)
    self:drawText(self.status or tr("Preview"),14,h-49,0.85,0.91,1,1,UIFont.Small)
    self:clearStencilRect()
end

function Shop:close()
    if isClient() then active[self.session.player:getOnlineID()]=nil end
    if self.orderPanel then self.orderPanel:close() end
    self.search:unfocus()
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
    local w,h = ZBayKnoxWindows.bounds(session,math.min(840,sw),math.min(630,sh))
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
