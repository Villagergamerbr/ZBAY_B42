require "ZBayKnoxWindows"
require "ISUI/ISComboBox"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
require "ZBayBank"

ZBayBankPanel=ISPanel:derive("ZBayBankPanel")
local Panel=ZBayBankPanel
local B=ZBayBank
local active={}
local function tr(k) return getText("UI_ZBay_"..k) end

-- B42 stores the holder in the display name, e.g. "Credit Card: Jane Doe".
-- Names are labels only. The selected object still owns the ledger.
local function clean(s)
    if not s then return nil end
    local name=string.match(s,"^%s*(.-)%s*$")
    if name and name~="" then return name end
end

local function cardHolder(card)
    local name=card:getName() or ""
    return clean(string.match(name,"^.-:%s*(.+)$") or string.match(name,"%(([^()]+)%)$"))
end

function Panel:close()
    self.amount:unfocus()
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    active[self.player]=nil
    if self.session then
        self.session.bank=nil
        if self.session.window then self.session.window:setVisible(true) end
    end
end

function Panel:selectAccount(card)
    if not self.atm then return end
    self.filter=1
    self.found=card
    self.account=card and card:getModData().ZBayRecovered or B.account(self.player)
    self.page=1
    self.confirm=false
    self.notice=nil
    self.amount:setText("")
    self:refresh()
end

function Panel:refresh(opening)
    local personalPresent=B.hasCard(self.player)
    local desc=self.player:getDescriptor()
    local personalName=desc and clean(desc:getFullname())
    self.holder=personalName
    if self.selector then
        self.cards=B.foundCards(self.player,true)
        if opening and not personalPresent and #self.cards==1 then
            self.found=self.cards[1]
            self.account=self.found:getModData().ZBayRecovered
        end
        self.selector:clear()
        local own=tr("PersonalAccount")
        self.selector:addOption(personalName and (own.." - "..personalName) or own)
        local selected=1
        local names,counts={},{}
        for i,card in ipairs(self.cards) do
            local name=cardHolder(card) or tr("LootCard")
            names[i]=name
            counts[name]=(counts[name] or 0)+1
        end
        for i,card in ipairs(self.cards) do
            local name=names[i]
            local label=name
            if counts[name]>1 then label=name.." #"..card:getID() end
            self.selector:addOption(label)
            if card==self.found then
                selected=i+1
                self.holder=cardHolder(card)
            end
        end
        if self.found and selected==1 then
            self.filter=1
            self.found=nil
            self.account=B.account(self.player)
            self.page=1
            self.amount:setText("")
            self.notice=tr("LootCardMissing")
        end
        self.selector.selected=selected
        self.selector:setEnabled(#self.cards>0)
        if #self.cards==0 and not personalPresent and not self.notice then self.notice=tr("LootCardNone") end
    end
    self.greeting=self.holder and getText("UI_ZBay_WelcomeHolder",self.holder) or tr("Welcome")
    self.cash=B.cash(self.player)
    self.present=self.found~=nil or personalPresent
    self.issue:setVisible(not self.found)
    self.issue:setEnable(not self.present)
    self.issue:setTitle(tr(self.account.card and "Reissue" or "Issue"))
    local allowed=self.atm or not B.option("ATMOnly",false)
    self.put:setEnable(allowed)
    self.take:setEnable(allowed and self.present)
    for _,b in ipairs(self.presets) do b:setEnable(allowed and b.value<=B.option("BankLimit",10000)) end
    self:statement()
end

function Panel:operate(kind)
    if not self.canUse() then self:close() return end
    local ok,result
    if kind=="Issue" then
        if self.found then return end
        if self.account.card and not self.confirm then
            self.confirm=true
            self.notice=tr("ReplaceWarning")
            return
        end
        ok,result=B.issue(self.player)
    else
        local input=self.amount:getText()
        local n=string.match(input,"^%d+$") and tonumber(input)
        ok,result=B.move(self.player,n,kind=="Withdraw",self.atm,self.found)
        if ok then self.amount:setText("") end
    end
    self.confirm=false
    self.notice=tr(result)
    self.page=1
    self:refresh()
end

-- All statement views use the selected ledger. No balance changes on navigation.
function Panel:statement()
    self.lastEntry=self.account.entries[1]
    self.rows={}
    for _,e in ipairs(self.account.entries) do
        if self.filter==1 or (self.filter==2 and e.delta>0) or (self.filter==3 and e.delta<0) then
            self.rows[#self.rows+1]=e
        end
    end
    for i,b in ipairs(self.tabs) do b.latched=i==self.filter end
    self.pages=math.max(1,math.ceil(#self.rows/self.lines))
    self.page=math.max(1,math.min(self.page,self.pages))
    self.prev:setEnable(self.page>1)
    self.nextPage:setEnable(self.page<self.pages)
end

function Panel:onMouseWheel(delta)
    self.page=self.page+(delta>0 and 1 or -1)
    self:statement()
    return true
end

local forest={0.025,0.24,0.21}
local jade={0.02,0.41,0.32}
local gold={1,0.81,0.39}
local cream={0.98,0.97,0.91}
local mist={0.88,0.93,0.88}
local ink={0.06,0.16,0.17}
local night={0.025,0.10,0.14}
local screen={0.035,0.19,0.22}
local mint={0.49,1,0.73}
local function paint(b,down)
    local U=ZBayKnoxUI
    local bg=down and forest or b.mouseOver and gold or b.base
    local fg=bg==forest and cream or ink
    if b.enable==false then bg=mist fg=U.colors.dark end
    U.fill(b,0,0,b.width,b.height,bg)
    U.edge(b,0,0,b.width,b.height,down and ink or cream,down and cream or ink,1)
    U.text(b,b.caption,b.width/2,math.floor((b.height-getTextManager():getFontHeight(UIFont.Small))/2),fg,nil,true)
end

function Panel:knoxResize(w,h)
    self:setWidth(w)
    self:setHeight(h)
    for _,b in ipairs(self.right) do b:setX(w-b.margin) end
    for _,b in ipairs(self.bottom) do b:setY(h-39) end
    self.amount:setWidth(w-500)
    self.lines=math.max(1,math.floor((h-330)/29))
    self:statement()
end

function Panel:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    local w,h=self.width,self.height
    self.restWidth,self.restHeight=w,h
    self.tabs,self.presets,self.right,self.bottom={},{},{},{}
    self.filter,self.lines=1,math.max(1,math.floor((h-330)/29))
    local function button(x,y,width,height,label,fn,base)
        local b=ZBayKnoxUI.button(self,x,y,width,height,label,fn,paint)
        b.base=base or cream
        if x>=w-310 then
            b.margin=w-x
            self.right[#self.right+1]=b
        end
        if y==h-39 then self.bottom[#self.bottom+1]=b end
        return b
    end
    button(w-110,9,96,29,tr("Back"),Panel.close)
    self.issue=button(w-169,114,154,27,tr("Issue"),function(p) p:operate("Issue") end,gold)
    self.amount=ISTextEntryBox:new("",15,153,w-500,32)
    self.amount:initialise()
    self.amount.backgroundColor={r=0.03,g=0.13,b=0.15,a=1}
    self:addChild(self.amount)
    self.amount:setOnlyNumbers(true)
    self.amount:setMaxTextLength(9)
    for i,n in ipairs({10,50,100,500}) do
        local value=n
        local b=button(w-477+(i-1)*59,153,55,32,"$"..value,function(p)
            p.amount:setText(tostring(value))
            p.confirm=false
            p.notice=nil
        end,mist)
        b.value=n
        if not b.margin then b.margin=w-b.x self.right[#self.right+1]=b end
        self.presets[i]=b
    end
    self.put=button(w-235,153,107,32,tr("Deposit"),function(p) p:operate("Deposit") end,gold)
    self.take=button(w-121,153,107,32,tr("Withdraw"),function(p) p:operate("Withdraw") end,gold)
    for i,key in ipairs({"ViewAll","BankIn","BankOut"}) do
        local index=i
        self.tabs[i]=button(w-298+(i-1)*96,224,92,27,tr(key),function(p)
            p.filter,p.page=index,1
            p:statement()
        end)
    end
    self.prev=button(14,h-39,103,28,tr("BankLatest"),function(p) p:onMouseWheel(-1) end)
    self.nextPage=button(124,h-39,103,28,tr("BankEarlier"),function(p) p:onMouseWheel(1) end)
    button(w-144,h-39,130,28,tr("Refresh"),function(p) p.notice=nil p.confirm=false p:refresh() end)
    if self.atm and B.option("LootCards",true) then
        self.selector=ISComboBox:new(w-402,8,282,31,self,function(p,box)
            p:selectAccount(p.cards[box.selected-1])
        end)
        self.selector:initialise()
        self:addChild(self.selector)
    end
    self:refresh(true)
end

function Panel:prerender()
    ISPanel.prerender(self)
    local U,w,h=ZBayKnoxUI,self.width,self.height
    if self.lastEntry~=self.account.entries[1] then self:statement() end
    local atm=self.atm
    local bg,fg=atm and night or cream,atm and cream or ink
    local band=atm and screen or mist
    local accent=atm and mint or forest
    local function text(t,x,y,color,font) U.text(self,t,x,y,color or fg,font) end
    local function right(t,x,y,c) self:drawTextRight(t,x,y,c[1],c[2],c[3],1,UIFont.Small) end
    local function fit(t,x,y,width,color,font)
        self:setStencilRect(x,y,width,25)
        text(t,x,y,color,font)
        self:clearStencilRect()
    end
    U.fill(self,0,0,w,h,bg)
    U.fill(self,0,0,w,46,atm and screen or forest)
    U.image(self,"Bank",13,6,34,34)
    text("KNOX BANK",56,10,cream,UIFont.Medium)
    text(tr(atm and "ATM" or "Bank"),193,15,gold)
    U.fill(self,0,46,w,3,gold)
    U.fill(self,0,49,w,96,band)
    fit(self.greeting,15,56,w-30,accent,UIFont.Medium)
    text(tr("Balance").."   $"..self.account.balance,15,84,accent,UIFont.Medium)
    text(tr("Cash").."   $"..self.cash,math.floor(w/2),84,fg,UIFont.Medium)
    U.fill(self,15,119,25,16,self.present and jade or U.colors.dark)
    U.fill(self,15,122,25,3,night)
    U.fill(self,19,129,6,3,gold)
    fit(tr(self.found and "LootCardHelp" or self.present and "CardPresent" or "NeedCard"),49,117,w-(self.found and 66 or 224))
    local hint=tr("Amount").." $"..B.option("BankLimit",10000)
    if not atm and B.option("ATMOnly",false) then hint=tr("VisitATM") end
    fit(self.notice or hint,16,193,w-32,self.notice and (atm and gold or forest) or fg)
    U.fill(self,0,218,w,40,band)
    text(tr("History").."   /   "..#self.rows,15,225,accent,UIFont.Medium)
    U.fill(self,0,258,w,25,forest)
    text(tr("BankDate"),16,261,cream)
    text(tr("BankEntry"),172,261,cream)
    right(tr("BankDelta"),w-154,261,cream)
    right(tr("BankBalance"),w-17,261,cream)
    if #self.rows==0 then text(tr("BankEmpty"),16,299) end
    for i=1,self.lines do
        local e=self.rows[(self.page-1)*self.lines+i]
        if e then
            local y=284+(i-1)*29
            if i%2==0 then U.fill(self,0,y,w,29,band) end
            text(e.stamp,16,y+5)
            fit(tr(e.kind)..(e.order and " #"..e.order or ""),172,y+5,w-452)
            local debit=e.delta<0
            right((debit and "-" or "+").."$"..math.abs(e.delta),w-154,y+5,
                debit and (atm and gold or {0.68,0.16,0.11}) or accent)
            right("$"..e.balance,w-17,y+5,fg)
        end
    end
    U.fill(self,0,h-46,w,46,band)
    text(self.page.." / "..self.pages,245,h-34)
end

function Panel.open(p,canUse,session)
    if not canUse() then return end
    local a=B.account(p)
    if not a then p:Say(tr("Solo")) return end
    if active[p] then active[p]:close() end
    local n=p:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=ZBayKnoxWindows.bounds(session,math.min(700,sw),math.min(476,sh))
    local panel=Panel:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    panel.player,panel.canUse,panel.session=p,canUse,session
    panel.atm=not session
    panel.account,panel.page=a,1
    panel:initialise()
    ZBayKnoxWindows.mount(panel,session,"Bank")
    active[p]=panel
    if session then session.bank=panel end
end

function Panel.tick()
    for _,panel in pairs(active) do
        if not panel.canUse() then panel:close() end
    end
end
