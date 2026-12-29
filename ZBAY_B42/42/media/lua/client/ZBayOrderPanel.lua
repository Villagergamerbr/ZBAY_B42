require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ZBayOrders"

ZBayOrderPanel = ISPanel:derive("ZBayOrderPanel")
local Panel = ZBayOrderPanel
local O = ZBayOrders
local function tr(k) return getText("UI_ZBay_"..k) end

function Panel:close()
    self:setVisible(false)
    self:removeFromUIManager()
    self.shop.orderPanel=nil
    self.shop:setVisible(true)
end

function Panel:button(x,y,w,key,callback)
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
            local row=self.shop.data.byId[id]
            table.insert(self.lines,n.." x "..(row and row.name or id))
        end
        if #self.lines<128 then table.sort(self.lines) end
    end
    self.prev:setVisible(not self.checkout and index>1)
    self.nextOrder:setVisible(not self.checkout and index<#self.book.list)
    self.method:setVisible(self.checkout)
    self.mode:setVisible(self.checkout)
    self.more:setVisible(#self.lines>4)
    self:updateAction()
end

function Panel:updateAction()
    local o=self.order
    local state=o and O.state(o)
    local action
    if self.checkout then action="Pay"
    elseif state=="Preparing" then
        action=self.cancelPending and "ConfirmCancel" or "Cancel"
    elseif state=="Waiting" or state=="Blocked" then action="Redirect" end
    self.action:setVisible(action~=nil)
    if action then self.action:setTitle(tr(action)) end
end

function Panel:submit()
    if not self.shop.session.canUse() then return end
    local p=self.player
    if self.checkout then
        self.cash=ZBayBank.cash(p)
        if self.stamp~=ZBayEconomy.stamp() then
            self:close()
            self.shop:refresh(true)
            self.shop.status=tr("Reprice")
            return
        end
        local order,err=O.place(p,self.shop.cart,self.fast,self.card)
        if not order then self.note=tr(err) return end
        self.checkout=false
        self.shop.status=nil
        self.shop:refresh(true)
        self:select(order.id)
        self.note=tr("Placed")
    elseif self.order and O.state(self.order)=="Preparing" then
        if not self.cancelPending then self.cancelPending=true self.note=nil self:updateAction() return end
        if O.cancel(p,self.order) then O.process(p) end
        self:select(self.index)
    elseif self.order and O.redirect(p,self.order) then
        O.process(p)
        self:select(self.index)
    end
end

function Panel:initialise()
    ISPanel.initialise(self)
    self.backgroundColor={r=0.065,g=0.10,b=0.13,a=1}
    self.moveWithMouse=true
    local w,h=self.width,self.height
    self:button(w-136,8,124,"Back",Panel.close)
    self.prev=self:button(14,h-48,90,"Older",function(p) p:select(p.index-1) end)
    self.nextOrder=self:button(112,h-48,90,"Newer",function(p) p:select(p.index+1) end)
    self.method=self:button(169,h-48,184,"UseCard",function(p)
        p.card=not p.card
        p.method:setTitle(tr(p.card and "UseCash" or "UseCard"))
        p.note=nil
    end)
    self.mode=self:button(14,h-48,145,"Fast",function(p)
        p.fast=not p.fast
        p.mode:setTitle(tr(p.fast and "Normal" or "Fast"))
        p.note=nil
    end)
    self.more=self:button(w-160,198,144,"More",function(p)
        p.offset=p.offset+4
        if p.offset>=#p.lines then p.offset=0 end
    end)
    self.action=self:button(w-248,h-48,234,"Pay",Panel.submit)
    self:select(self.checkout and 0 or #self.book.list)
end

function Panel:prerender()
    ISPanel.prerender(self)
    self:updateAction()
    local w,h=self.width,self.height
    local function line(y,text,accent)
        self:drawText(text,18,y,accent and 0.52 or 0.91,1,0.94,1,accent and UIFont.Medium or UIFont.Small)
    end
    self:drawRect(1,1,w-2,46,1,0.06,0.19,0.32)
    line(10,"ZBAY   /   "..tr(self.checkout and "ReviewOrder" or "Orders"),true)
    local o=self.order
    local msg=self.note
    if self.checkout then
        local hours,fee=O.terms(self.fast)
        line(60,tr("Destination").."   "..O.location(self.book.address))
        line(91,tr(self.fast and "Fast" or "Normal").."   /   "..hours.." h   /   "..tr("Fee").." $"..fee)
        line(122,tr("Total").." $"..(self.shop.amount+fee).."   /   "..tr(self.card and "Card" or "Cash").." $"..(self.card and ZBayBank.account(self.player).balance or self.cash),true)
        line(158,tr("Limit").."   /   "..tr(self.card and "Card" or "Cash"))
        local risk=O.stoneChance()
        if risk>0 then msg=msg or (tr("StoneWarning").." "..risk.."%")
        else msg=msg or tr(self.card and "CardHelp" or "ConfirmHelp") end
    elseif o then
        local state=O.state(o)
        line(60,"#"..o.id.."   /   "..tr(state).."   /   $"..o.total.."   /   "..tr(o.card and "Card" or "Cash"),true)
        line(94,tr("Destination").."   "..O.location(o.address))
        line(124,tr(o.fast and "Fast" or "Normal").."   /   "..tr("Fee").." $"..o.fee.."   /   "..tr("ETA").." "..o.eta)
        if o.received then line(155,tr(o.stone and "StoneReceived" or "Delivered").."   "..o.received)
        elseif state=="Waiting" or state=="Blocked" then
            line(155,tr("NewPoint").."   "..O.location(self.book.address))
            msg=tr("Retry")
        elseif state=="Cancelled" or state=="Failed" then
            line(155,tr("Refunded").." $"..((o.refund or state=="Failed") and o.total-o.owed or 0))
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
    if msg then line(h-90,msg) end
end

function Panel.open(shop,checkout)
    if shop.orderPanel then return end
    if not O.localGame() then shop.status=tr("Solo") return end
    local w,h=math.min(shop.width,690),422
    local p=Panel:new(shop.x+(shop.width-w)/2,shop.y+(shop.height-h)/2,w,h)
    p.shop=shop
    p.player=shop.session.player
    p.cash=ZBayBank.cash(p.player)
    p.book=O.book(p.player)
    p.checkout=checkout
    p.stamp=shop.stamp
    p.fast=false
    p:initialise()
    p:addToUIManager()
    shop.orderPanel=p
    shop.search:unfocus()
    shop:setVisible(false)
end
