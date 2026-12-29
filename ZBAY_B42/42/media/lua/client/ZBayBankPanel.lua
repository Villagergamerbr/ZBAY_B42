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
    self.page=math.max(1,math.min(self.page,math.ceil(#self.account.entries/5)))
    self.prev:setEnable(self.page>1)
    self.nextPage:setEnable(self.page*5<#self.account.entries)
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

function Panel:button(x,y,w,key,callback)
    local b=ISButton:new(x,y,w,32,tr(key),self,callback)
    b:initialise()
    self:addChild(b)
    return b
end

function Panel:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.backgroundColor={r=0.065,g=0.10,b=0.13,a=1}
    local w=self.width
    self:button(w-128,7,112,"Back",Panel.close)
    self.issue=self:button(w-194,111,178,"Issue",function(p) p:operate("Issue") end)
    self.amount=ISTextEntryBox:new("",16,155,w-334,32)
    self.amount:initialise()
    self:addChild(self.amount)
    self.amount:setOnlyNumbers(true)
    self.amount:setMaxTextLength(9)
    self.put=self:button(w-308,155,142,"Deposit",function(p) p:operate("Deposit") end)
    self.take=self:button(w-158,155,142,"Withdraw",function(p) p:operate("Withdraw") end)
    self.prev=self:button(16,428,110,"Newer",function(p) p.page=p.page-1 p:refresh() end)
    self.nextPage=self:button(136,428,110,"Older",function(p) p.page=p.page+1 p:refresh() end)
    self:button(w-158,428,142,"Refresh",function(p) p.notice=nil p.confirm=false p:refresh() end)
    if self.atm and B.option("LootCards",true) then
        self.selector=ISComboBox:new(w-424,7,285,32,self,function(p,box)
            p:selectAccount(p.cards[box.selected-1])
        end)
        self.selector:initialise()
        self:addChild(self.selector)
    end
    self:refresh(true)
end

function Panel:prerender()
    ISPanel.prerender(self)
    local w=self.width
    local a=self.account
    self:drawRect(1,1,w-2,46,1,0.06,0.19,0.32)
    self:drawText("KNOX BANK   /   "..tr(self.atm and "ATM" or "Bank"),16,11,1,1,1,1,UIFont.Medium)
    self:setStencilRect(14,48,w-28,30)
    self:drawText(self.greeting,16,51,1,1,1,1,UIFont.Medium)
    self:clearStencilRect()
    self:drawText(tr("Balance").." $"..a.balance,16,80,0.55,1,0.79,1,UIFont.Medium)
    self:drawTextRight(tr("Cash").." $"..self.cash,w-16,80,1,1,1,1,UIFont.Medium)
    self:drawText(tr(self.found and "LootCardHelp" or self.present and "CardPresent" or "NeedCard"),16,119,1,1,1,1,UIFont.Small)
    local hint=tr("Amount").." $"..B.option("BankLimit",10000)
    if not self.atm and B.option("ATMOnly",false) then hint=tr("VisitATM") end
    self:drawText(self.notice or hint,16,198,1,0.88,0.62,1,UIFont.Small)
    self:drawText(tr("History").."   /   "..self.page,16,232,0.55,1,0.79,1,UIFont.Medium)
    for i=1,5 do
        local e=a.entries[(self.page-1)*5+i]
        if e then
            local y=263+(i-1)*31
            self:drawRect(12,y,w-24,29,1,0.1,0.16,0.20)
            self:drawText(e.stamp,18,y+5,0.7,0.8,0.9,1,UIFont.Small)
            self:drawText(tr(e.kind)..(e.order and " #"..e.order or ""),176,y+5,1,1,1,1,UIFont.Small)
            local amount=(e.delta<0 and "-" or "+").."$"..math.abs(e.delta)
            self:drawTextRight(amount,w-158,y+5,1,1,1,1,UIFont.Small)
            self:drawTextRight("$"..e.balance,w-20,y+5,0.55,1,0.79,1,UIFont.Small)
        end
    end
end

function Panel.open(p,canUse,session)
    if not canUse() then return end
    local a=B.account(p)
    if not a then p:Say(tr("Solo")) return end
    if active[p] then active[p]:close() end
    local n=p:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=math.min(700,sw),476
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
