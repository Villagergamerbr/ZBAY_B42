require "ZBayKnoxWindows"
require "ZBayAddressPanel"
local D=ZBayDelivery
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ZBayOrders"

ZBayOrderPanel = ISPanel:derive("ZBayOrderPanel")
local Panel = ZBayOrderPanel
local O = ZBayOrders
local function tr(k) return getText("UI_ZBay_"..k) end

function Panel:quote()
    local a=self.book.address
    self.hours,self.fee,self.km=D.quote(self.player,a,self.fast,self.weight)
    self.total=self.shop.amount+self.fee
    self.mode:setVisible(self.checkout and self.step==2 and not (a and a.office))
end

function Panel:close()
    if self.addressPanel then self.addressPanel:close() end
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    self.shop.orderPanel=nil
    if self.shop.standalone then
        self.shop.session.orders=nil
        self.shop:detach()
        self.shop.session.window:setVisible(true)
    else self.shop:setVisible(true) end
end

function Panel:button(x,y,w,key,callback)
    if self.checkout then return ZBayKnoxUI.button(self,x,y,w,32,tr(key),callback) end
    local b=ISButton:new(x,y,w,32,tr(key),self,callback)
    b:initialise()
    self:addChild(b)
    return b
end

function Panel:select(index)
    self.index=index
    self.order=self.book.list[index]
    self.cancelPending=false
    self.note=nil
    self.offset=0
    self.lines={}
    local items=self.order and self.order.items or self.shop.cart
    if self.order or self.checkout then
        for id,n in pairs(items) do
            local row=self.shop.data and self.shop.data.byId[id]
            local name=row and row.name or getItemNameFromFullType(id) or id
            local price=self.checkout and row and ("   $"..n*row.price.."    ") or ""
            table.insert(self.lines,price..n.." x "..name)
        end
        if #self.lines<128 then table.sort(self.lines) end
    end
    self.prev:setVisible(not self.checkout and index>1)
    self.nextOrder:setVisible(not self.checkout and index<#self.book.list)
    self.step=self.checkout and 1 or nil
    self:quote()
    self.track:setVisible(not self.checkout and self.order~=nil)
    self:updateAction()
end

function Panel:updateAction()
    local o=self.order
    local state=o and O.state(o)
    local action
    self.method:setVisible(self.step==3 and not isClient())
    self.destinations:setVisible(not self.checkout or self.step==2)
    self.more:setVisible(#self.lines>4 and (not self.checkout or self.step==1))
    self.previous:setVisible(self.checkout and self.step>1)
    if self.checkout then action=self.step==4 and "ShopFinish" or "ShopNext"
    elseif state=="Preparing" then
        action=self.cancelPending and "ConfirmCancel" or "Cancel"
    elseif state=="Waiting" or state=="Blocked" then action="Redirect" end
    if self.busy~=self.shop.pending then
        self.busy=self.shop.pending
        self.action:setEnable(not self.busy)
    end
    self.action:setVisible(action~=nil)
    if action then self.action:setTitle(tr(action)) end
end

function Panel:submit()
    if self.shop.pending or not self.shop.session.canUse() then return end
    local p=self.player
    if self.checkout then
        if not isClient() then self.cash=ZBayBank.cash(p) end
        if self.stamp~=ZBayStock.stamp() then
            self:close()
            self.shop:refresh(true)
            self.shop.status=tr("Reprice")
            return
        end
        if self.step==1 then
            local limit,err=D.parcelLimit(self.shop.cart)
            if err or self.weight>limit+0.0001 then self.note=tr(err or "Heavy") return end
            self:advance(2)
            return
        end
        if not self.book.address then ZBayAddressPanel.open(self) return end
        local expected=self.total
        self:quote()
        if expected~=self.total then self.note=tr("Reprice") return end
        if self.step==2 then self:advance(3) return end
        local funds=self:funds()
        if self.card and not ZBayBank.hasCard(p) then self.note=tr("NeedCard") return end
        if not funds or funds<self.total then
            self.note=tr("MissingFunds").." $"..(self.total-(funds or 0))
            return
        end
        if self.step==3 then self:advance(4) return end
        if self.step~=4 then return end
        if isClient() then self.shop:network("buy",self) return end
        local order,err=O.place(p,self.shop.cart,self.fast,self.card,self.total)
        if not order then
            self.note=tr(err)
            if err=="Short" then
                local funds=self.card and ZBayBank.account(p).balance or self.cash
                self.note=self.note.."   "..tr("MissingFunds").." $"..(self.total-funds)
            end
            return
        end
        self.checkout=false
        self.shop.status=nil
        self.shop:refresh(true)
        self:select(order.id)
        self.note=tr("Placed")
    elseif self.order and O.state(self.order)=="Preparing" then
        if not self.cancelPending then self.cancelPending=true self.note=nil self:updateAction() return end
        if isClient() then self.shop:network("cancel",self) return end
        if O.cancel(p,self.order) then O.process(p) end
        self:select(self.index)
    elseif self.order and isClient() then self.shop:network("redirect",self)
    elseif self.order and O.redirect(p,self.order) then
        O.process(p)
        self:select(self.index)
    end
end

function Panel:funds()
    if isClient() then return self.shop.balance end
    if self.card then
        local account=ZBayBank.account(self.player)
        return account and account.balance or 0
    end
    return self.cash
end

function Panel:advance(step)
    if not self.checkout or self.shop.pending then return end
    self.step=step
    self.note=nil
    self:quote()
    self:updateAction()
end

function Panel:initialise()
    ISPanel.initialise(self)
    self.backgroundColor={r=0.065,g=0.10,b=0.13,a=1}
    self.moveWithMouse=true
    local w,h=self.width,self.height
    self:button(w-136,8,124,"Back",Panel.close)
    self.step=self.checkout and 1 or nil
    self.previous=self:button(14,h-48,140,"ShopPrevious",function(p) p:advance(p.step-1) end)
    self.destinations=self:button(w-302,8,156,"Destinations",function(p) ZBayAddressPanel.open(p) end)
    self.track=self:button(w-160,243,144,"Track",function(p) if p.order then ZBayAddressPanel.open(p,p.order.address) end end)
    self.prev=self:button(14,h-48,90,"Older",function(p) p:select(p.index-1) end)
    self.nextOrder=self:button(112,h-48,90,"Newer",function(p) p:select(p.index+1) end)
    self.method=self:button(169,h-48,184,"UseCard",function(p)
        p.card=not p.card
        p.method:setTitle(tr(p.card and "UseCash" or "UseCard"))
        p.note=nil
    end)
    self.mode=self:button(169,h-48,184,"Fast",function(p)
        if D.mode(p.fast)=="Normal" then p.fast="Fast"
        elseif p.fast=="Fast" then p.fast="EconomyShip"
        else p.fast=false end
        p.mode:setTitle(tr(p.fast=="Fast" and "EconomyShip" or p.fast=="EconomyShip" and "Normal" or "Fast"))
        p:quote()
        p.note=nil
    end)
    self.method:setTitle(tr(self.card and "UseCash" or "UseCard"))
    self.mode:setTitle(tr(self.fast=="Fast" and "EconomyShip" or self.fast=="EconomyShip" and "Normal" or "Fast"))
    self.more=self:button(w-160,198,144,"More",function(p)
        p.offset=p.offset+4
        if p.offset>=#p.lines then p.offset=0 end
    end)
    self.action=self:button(w-248,h-48,234,"Pay",Panel.submit)
    self:select(self.checkout and 0 or #self.book.list)
end

local steps={"ShopProducts","ShopDelivery","ShopPayment","ShopConfirm"}
function Panel:review()
    local U=ZBayKnoxUI
    local blue,ink,paper=U.colors.navy,U.colors.ink,U.colors.white
    local pale={0.91,0.94,0.98}
    local w,h=self.width,self.height
    local step=self.step
    U.fill(self,0,0,w,h,paper)
    U.fill(self,0,0,w,46,blue)
    U.text(self,"ZBAY   /   "..tr("ReviewOrder"),16,10,U.colors.amber,UIFont.Medium)
    local col=math.floor(w/4)
    for i,key in ipairs(steps) do
        U.fill(self,(i-1)*col,46,col-1,35,i==step and U.colors.amber or pale)
        U.text(self,i..". "..tr(key),(i-0.5)*col,54,ink,nil,true)
    end
    local function line(y,t,strong)
        self:setStencilRect(12,y,w-24,27)
        U.text(self,t,16,y,strong and blue or ink,strong and UIFont.Medium or UIFont.Small)
        self:clearStencilRect()
    end
    local a=self.book.address
    local funds=self:funds()
    local method=tr(isClient() and "Wallet" or self.card and "Card" or "Cash")
    local mode=tr(a and a.office and "Pickup" or D.mode(self.fast))
    local msg=self.note
    local summary=tr("ShopSubtotal").." $"..self.shop.amount.."      "..tr("ShopSaved").." $"..self.shop.savings.."      "..self.weight.." / "..self.shop.parcelLimit.." kg"
    if step==1 then
        line(99,tr("ShopProducts").."  /  "..self.shop.qty,true)
        line(137,summary)
        self:setStencilRect(12,171,w-184,128)
        for i=1,4 do
            local item=self.lines[self.offset+i]
            if item then U.text(self,item,16,171+(i-1)*30,ink) end
        end
        self:clearStencilRect()
        msg=msg or tr(self.shop.parcelLimit==40 and "GeneratorLimit" or "Limit")
    else
        if step==2 or step==4 then
            line(93,tr("Destination").."   "..O.location(a))
            if a then
                line(120,mode.."    /    "..math.floor(self.km*1000).." m    /    "..self.hours.." h    /    "..tr("ETA").." "..D.dateAfter(self.hours))
            else msg=msg or tr("MarkHelp") end
        end
        if step>=3 then
            line(step==3 and 100 or 147,method.."   $"..(funds or 0).."      /      "..tr("ShopAfter").." $"..((funds or 0)-self.total),step==3)
            if not msg and funds and funds<self.total then msg=tr("MissingFunds").." $"..(self.total-funds) end
            msg=msg or tr(isClient() and "MPPaid" or self.card and "CardHelp" or "ConfirmHelp")
        end
        line(183,summary)
        line(210,tr("Fee").." $"..self.fee.."      /      "..tr("Total").." $"..self.total,true)
        if step~=3 then
            line(252,tr("LossRisk").." "..ZBayEconomy.option("LossChance",0).."%     /     "..tr("DelayRisk").." "..ZBayEconomy.option("DelayChance",0).."%")
            if O.stoneChance()>0 then line(280,tr("StoneWarning").." "..O.stoneChance().."%") end
        end
    end
    U.fill(self,0,h-100,w,100,pale)
    line(h-88,self.shop.pending and tr("Loading") or msg or tr("ShopChoose"))
end

function Panel:prerender()
    ISPanel.prerender(self)
    self:updateAction()
    if self.checkout then self:review() return end
    local w,h=self.width,self.height
    local function line(y,text,accent)
        self:drawText(text,18,y,accent and 0.52 or 0.91,1,0.94,1,accent and UIFont.Medium or UIFont.Small)
    end
    self:drawRect(1,1,w-2,46,1,0.06,0.19,0.32)
    line(10,"ZBAY   /   "..tr(self.checkout and "ReviewOrder" or "Orders"),true)
    local o=self.order
    local msg=self.note
    if o then
        local state=O.state(o)
        line(60,"ZBAY-"..o.id.."   /   "..tr(state).."   /   $"..o.total.."   /   "..tr(isClient() and "Wallet" or o.card and "Card" or "Cash"),true)
        line(94,tr("Destination").."   "..O.location(o.address))
        line(124,tr(o.mode or (o.fast and "Fast" or "Normal")).."   /   "..tr("Fee").." $"..o.fee.."   /   "..tr("ETA").." "..o.eta)
        if o.received then line(155,tr(o.stone and "StoneReceived" or "Delivered").."   "..o.received)
        elseif state=="Waiting" or state=="Blocked" then
            line(155,tr("NewPoint").."   "..O.location(self.book.address))
            msg=tr("Retry")
        elseif state=="Cancelled" or state=="Failed" then
            line(155,tr("Refunded").." $"..((o.refund or state=="Failed") and o.total-o.owed or 0))
        elseif state=="Lost" then
            line(155,tr(o.lossRefund and "Refunded" or "NoRefund").." $"..(o.lossRefund and o.total or 0))
        elseif state=="AwaitPickup" then line(155,tr("CollectHelp"))
        elseif state=="Delayed" then line(155,tr("Delayed").." +"..o.delay.." h")
        elseif state=="Preparing" then
            msg=msg or tr(o.refund and "AllowRefund" or "NoRefund")
        end
    else line(70,tr("NoOrders")) return end
    self:setStencilRect(14,190,w-180,120)
    for i=1,4 do
        local text=self.lines[self.offset+i]
        if text then line(194+(i-1)*27,text) end
    end
    self:clearStencilRect()
    if o and o.placed and not msg then msg=tr("PlacedAt").." "..o.placed end
    if msg then line(h-90,msg) end
end

function Panel.open(shop,checkout)
    if shop.orderPanel then return end
    if isClient() and not ZBayEconomy.option("MPShipping",true) and checkout then return end
    local w,h=math.min(shop.width,690),422
    local p=Panel:new(shop.x+(shop.width-w)/2,shop.y+(shop.height-h)/2,w,h)
    p.shop=shop
    p.player=shop.session.player
    p.cash=isClient() and 0 or ZBayBank.cash(p.player)
    p.weight=checkout and D.weight(shop.cart) or 0
    p.book=O.book(p.player)
    p.checkout=checkout
    p.stamp=shop.stamp
    local prefs=O.preferences(p.player)
    p.fast=D.mode(prefs.shipping)
    p.card=not isClient() and prefs.card==true
    p:initialise()
    ZBayKnoxWindows.mount(p,shop.session,"Orders", not shop.standalone and shop or nil)
    shop.orderPanel=p
    if shop.standalone then
        shop.session.orders=p

    else
        ZBayKnoxWindows.blur(shop)
        shop:setVisible(false)
    end
end
