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
    return ZBayKnoxUI.button(self,x,y,w,32,tr(key),callback)
end

local navy={0.04,0.21,0.43}
local sky={0.88,0.93,0.98}
local yellow={1,0.79,0.18}
local white={1,1,0.99}
local ink={0.06,0.13,0.22}
local green={0.02,0.4,0.26}
local rust={0.66,0.19,0.08}
local function active(o) return D.pending(o) or o.state=="AwaitPickup" end
local function color(state)
    if state=="Delivered" then return green end
    if state=="Transit" or state=="Preparing" then return navy end
    return rust
end
local function fit(p,t,x,y,width,c,font)
    p:setStencilRect(x,y,width,26)
    ZBayKnoxUI.text(p,t,x,y,c,font)
    p:clearStencilRect()
end
local filters={"ViewAll","OrdersOpen","OrdersClosed"}
local function paintRow(b)
    local o=b.entry
    if not o then return end
    local U=ZBayKnoxUI
    local state=O.state(o)
    U.fill(b,0,0,b.width,b.height,b.latched and navy or b.mouseOver and yellow or white)
    U.fill(b,0,0,4,b.height,b.latched and yellow or color(state))
    U.text(b,"#"..o.id,10,4,b.latched and white or ink)
    U.text(b,"$"..o.total,91,4,b.latched and white or ink)
    fit(b,tr(state),10,24,b.width-15,b.latched and yellow or color(state))
end

function Panel:prepareHistory()
    self.filter=1
    self.picks={}
    self.filterButton=self:button(10,54,181,"ViewAll",function(p)
        p.filter=p.filter%3+1
        p:select(#p.book.list)
    end)
    self.filterButton:setVisible(false)
end

function Panel:historyIndex(index)
    local list=self.book.list
    local selected=list[index]
    self.matches={}
    local position
    for i=#list,1,-1 do
        local o=list[i]
        if self.filter==1 or (self.filter==2)==active(o) then
            self.matches[#self.matches+1]=i
            if selected==o then position=#self.matches end
        end
    end
    self.filterTick=60
    self.listCount=#list
    self.cursor=position or 1
    self.filterButton:setTitle(tr(filters[self.filter]).." ("..#self.matches..")")
    self.filterButton:setVisible(true)
    local chosen=self.matches[self.cursor] or 0
    self.lastState=list[chosen] and O.state(list[chosen]) or nil
    return chosen
end

function Panel:showRows()
    local count=math.max(1,math.floor((self.height-150)/51))
    local start=math.floor((self.cursor-1)/count)*count
    self.pageSize=count
    for i=1,math.max(count,#self.picks) do
        local b=self.picks[i]
        if not b then
            b=ZBayKnoxUI.button(self,10,93+(i-1)*51,181,48,"OrderRow",function(p,btn)
                if btn.index and not p.shop.pending then p:select(btn.index) end
            end,paintRow)
            self.picks[i]=b
        end
        b.index=i<=count and self.matches[start+i] or nil
        b.entry=b.index and self.book.list[b.index] or nil
        b.latched=b.index==self.index
        b:setVisible(b.entry~=nil)
    end
    self.prev:setVisible(true)
    self.nextOrder:setVisible(true)
    self.prev:setEnable(start+count<#self.matches)
    self.nextOrder:setEnable(start>0)
end

function Panel:turn(delta)
    if self.checkout or self.shop.pending then return end
    local first=math.floor((self.cursor-1)/self.pageSize)*self.pageSize+1
    local i=self.matches[first+delta*self.pageSize]
    if i then self:select(i) end
end
function Panel:onMouseWheel(delta)
    if self.checkout then return false end
    self:turn(delta>0 and 1 or -1)
    return true
end

function Panel:knoxResize(w,h)
    self:setWidth(w)
    self:setHeight(h)
    self.back:setX(w-136)
    self.destinations:setX(w-302)
    self.previous:setY(h-48)
    self.method:setY(h-48)
    self.mode:setY(h-48)
    self.action:setX(w-248)
    self.action:setY(h-48)
    self.more:setX(w-160)
    self.more:setY(self.checkout and 198 or 231)
    self.track:setX(215)
    self.track:setY(h-48)
    self.prev:setY(h-48)
    self.nextOrder:setY(h-48)
    if not self.checkout then self:showRows() end
end

function Panel:history()
    local U,w,h=ZBayKnoxUI,self.width,self.height
    local o=self.order
    -- Another app or the delivery timer may close an unselected order.
    if self.filter~=1 then
        self.filterTick=self.filterTick-1
        if self.filterTick<=0 then
            local index=self:historyIndex(self.index)
            if index~=self.index then self:select(index) else self:showRows() end
            o=self.order
        end
    end
    if self.listCount~=#self.book.list or self.book.list[self.index]~=o
        or (o and self.lastState~=O.state(o)) then
        self:select(self.index==0 and #self.book.list or math.min(self.index,#self.book.list))
        o=self.order
    end
    U.fill(self,0,0,w,h,white)
    U.fill(self,0,0,w,44,navy)
    U.image(self,"Orders",12,5,33,33)
    U.text(self,tr("Orders"),55,10,white,UIFont.Medium)
    U.fill(self,0,44,w,3,yellow)
    U.fill(self,0,47,201,h-47,sky)
    if not o then
        U.text(self,tr(self.shop.pending and "Loading" or #self.book.list==0 and "NoOrders" or "OrdersEmpty"),222,96,navy)
        return
    end
    local state=O.state(o)
    local accent=color(state)
    local x=215
    local function line(t,y,c) fit(self,t,x,y,w-x-12,c or ink) end
    fit(self,"ZBAY #"..o.id.."   /   "..tr(state),x,56,w-x-126,accent,UIFont.Medium)
    U.text(self,"$"..o.total,w-69,56,navy,UIFont.Medium,true)
    local phase=state=="Preparing" and 1 or (state=="Delivered" or state=="AwaitPickup") and 3 or 2
    local stopped=not active(o) and state~="Delivered"
    local span=math.floor((w-x-14)/3)
    local endKey=(stopped or state=="AwaitPickup") and state or "Delivered"
    for i,k in ipairs({"Preparing","Transit",endKey}) do
        local left=x+(i-1)*span
        local done=stopped and i==3 or not stopped and i<=phase
        U.fill(self,left,87,span-3,5,done and accent or sky)
        fit(self,tr(k),left,95,span-4,done and accent or U.colors.dark)
    end
    line(tr("PlacedAt").." "..(o.placed or "--").."     /     "..tr("ETA").." "..(o.eta or "--"),121)
    line(tr("Destination").."   "..O.location(o.address),144)
    local payment=tr(isClient() and "Wallet" or o.card and "Card" or "Cash")
    line(tr(o.mode or (o.fast and "Fast" or "Normal")).."    /    "..tr("Fee").." $"..o.fee.."    /    "..payment.."    /    "..(o.weight or 0).." kg",167)
    local status,msg=nil,self.note
    if o.received then status=tr(o.stone and "StoneReceived" or "Delivered").."   "..o.received
    elseif state=="Waiting" or state=="Blocked" then
        status=tr("NewPoint").."   "..O.location(self.book.address)
        msg=tr("Retry")
    elseif state=="Cancelled" or state=="Failed" or state=="Lost" then
        local refund=state=="Failed" or (state=="Lost" and o.lossRefund) or (state=="Cancelled" and o.refund)
        status=refund and tr("Refunded").." $"..(o.total-(o.owed or 0)) or tr("NoRefund")
    elseif state=="AwaitPickup" then status=tr("CollectHelp")
    elseif state=="Delayed" then status=tr("Delayed").." +"..o.delay.." h"
    elseif state=="Preparing" then status=tr(o.refund and "AllowRefund" or "NoRefund") end
    if status then line(status,191,accent) end
    U.fill(self,x,217,w-x-14,1,navy)
    U.text(self,tr("ShopProducts").."   /   "..(o.qty or #self.lines),x,226,navy)
    for i=1,4 do
        local t=self.lines[self.offset+i]
        if t then
            local y=250+(i-1)*23
            if i%2==0 then U.fill(self,x,y,w-x-14,22,sky) end
            fit(self,t,x+5,y+2,w-x-(i==1 and #self.lines>4 and 166 or 22),ink)
        end
    end
    if self.shop.pending then msg=tr("Loading") end
    if msg then line(msg,h-76,navy) end
    U.text(self,math.floor((self.cursor-1)/self.pageSize)+1 .." / "..math.ceil(#self.matches/self.pageSize),100,h-73,navy,nil,true)
end

function Panel:select(index)
    if not self.checkout then index=self:historyIndex(index) end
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
    if self.checkout then self.prev:setVisible(false) self.nextOrder:setVisible(false) end
    self.step=self.checkout and 1 or nil
    self:quote()
    self.track:setVisible(not self.checkout and self.order~=nil)
    self:knoxResize(self.width,self.height)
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
    elseif not self.order or self.book.list[self.index]~=self.order or self.lastState~=O.state(self.order) then
        self:select(self.index)
        return
    elseif O.state(self.order)=="Preparing" then
        if not self.cancelPending then self.cancelPending=true self.note=nil self:updateAction() return end
        if isClient() then self.shop:network("cancel",self) return end
        if O.cancel(p,self.order) then O.process(p) end
        self:select(self.index)
    elseif self.order.state~="Blocked" and self.order.state~="Waiting" then return
    elseif isClient() then self.shop:network("redirect",self)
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
    self.restWidth,self.restHeight=w,h
    self:prepareHistory()
    self.back=self:button(w-136,8,124,"Back",Panel.close)
    self.step=self.checkout and 1 or nil
    self.previous=self:button(14,h-48,140,"ShopPrevious",function(p) p:advance(p.step-1) end)
    self.destinations=self:button(w-302,8,156,"Destinations",function(p) ZBayAddressPanel.open(p) end)
    self.track=self:button(w-160,243,144,"Track",function(p) if p.order then ZBayAddressPanel.open(p,p.order.address) end end)
    self.prev=self:button(103,h-48,88,"Newer",function(p) p:turn(1) end)
    self.nextOrder=self:button(10,h-48,88,"Older",function(p) p:turn(-1) end)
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
    if self.checkout then self:review() else self:history() end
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
