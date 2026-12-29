require "ZBayKnoxWindows"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
require "SpiffosJackpot"
require "ZBayBank"

SpiffosJackpotPanel=ISPanel:derive("SpiffosJackpotPanel")
local P=SpiffosJackpotPanel
local J=SpiffosJackpot
local active={}
local tabs={"Duel","Slots","Roulette","Blackjack","Log"}
local choices={"Red","Black","Even","Odd"}
local faces={"A","2","3","4","5","6","7","8","9","10","J","Q","K"}
local symbols={"7","BAR","K","Z","$"}
local function tr(k) return getText("UI_ZBay_JP"..k) end
local function money(n) return (n<0 and "-$" or "+$")..math.abs(n) end
local function cardColor(n)
    local c=J.color(n)
    if c=="Red" then return 0.72,0.11,0.13 end
    if c=="Black" then return 0.055,0.065,0.09 end
    return 0.02,0.42,0.25
end
local function sound(name,volume)
    if volume<=0 then return end
    local mgr=getSoundManager()
    local emitter=mgr:getUIEmitter()
    local id=mgr:playUISound(name)
    if emitter and id and id~=0 then emitter:setVolume(id,volume/100) end
end
function P:close()
    self.stake:unfocus()
    self:setVisible(false)
    ZBayKnoxWindows.remove(self)
    active[self.session.player]=nil
    self.session.jackpot=nil
    if self.session.window then self.session.window:setVisible(true) end
end

function P:controls()
    local data=self.data
    local idle=not self.pending and not self.animation
    local log=self.game=="Log"
    local hand=data.active==true
    for k,b in pairs(self.tabs) do
        b:setEnable(idle and (k=="Log" or (data.enabled[k] and (not hand or k=="Blackjack")) or false))
        b.backgroundColor=k==self.game and {r=0.10,g=0.36,b=0.28,a=1} or {r=0.07,g=0.12,b=0.16,a=1}
    end
    self.stake:setVisible(not log and not hand)
    self.start:setVisible(not log and not hand)
    self.start:setEnable(idle and data.enabled[self.game]==true)
    self.hit:setVisible(not log and hand)
    self.stand:setVisible(not log and hand)
    self.hit:setEnable(idle)
    self.stand:setEnable(idle)
    self.pick:setVisible(self.game=="Roulette")
    self.pick:setEnable(idle)
    self.prev:setVisible(log)
    self.nextPage:setVisible(log)
    self.prev:setEnable(self.page>1)
    self.nextPage:setEnable(self.page*6<#data.log)
end

function P:receive(data)
    local op=self.pending
    self.pending=nil
    if not data.rules then
        self.note=getText("UI_ZBay_"..(data.msg or "NoPower"))
        self:controls()
        return
    end
    self.data=data
    self.note=data.msg and getText("UI_ZBay_"..data.msg) or nil
    if data.active then self.game="Blackjack"
    elseif not self.game or not data.enabled[self.game] then
        self.game="Log"
        for _,k in ipairs(tabs) do if data.enabled[k] then self.game=k break end end
    end
    if op=="view" then
        self.stake:setText(tostring(data.rules.min))
    elseif not data.msg then
        self.animation=getTimestampMs()
        sound("UIToggleTickBox",data.rules.volume)
    end
    self:controls()
end

function P:send(op)
    local s=self.session
    if self.pending or self.animation or not s.canUse() then return end
    local a={x=s.sq:getX(),y=s.sq:getY(),z=s.sq:getZ(),op=op,seq=self.data.seq}
    if op=="start" then
        local amount=self.stake:getText()
        if not string.match(amount,"^%d+$") then self.note=tr("Amount") return end
        a.bet=tonumber(amount)
        a.game=self.game
        a.choice=choices[self.choice]
        self.stake:unfocus()
    end
    self.pending=op
    self.note=getText("UI_ZBay_Loading")
    self:controls()
    if isClient() then sendClientCommand(s.player,"SpiffosJackpot","request",a)
    else self:receive(J.request(s.player,a)) end
end

Events.OnServerCommand.Add(function(module,command,r)
    if module~="SpiffosJackpot" or command~="result" then return end
    for player,panel in pairs(active) do
        if player:getOnlineID()==r.player and panel.pending then panel:receive(r) end
    end
end)

function P:button(x,y,w,label,fn)
    local b=ISButton:new(x,y,w,34,label,self,fn)
    b:initialise()
    self:addChild(b)
    return b
end

function P:initialise()
    ISPanel.initialise(self)
    self.moveWithMouse=true
    self.backgroundColor={r=0.055,g=0.079,b=0.105,a=1}
    local w=self.width
    self.page=1
    self.choice=1
    self.game="Duel"
    self.data={enabled={},log={}}
    self:button(w-118,8,100,getText("UI_ZBay_Back"),P.close)
    self.tabs={}
    local step=math.floor((w-28)/5)
    for i,k in ipairs(tabs) do
        local key=k
        self.tabs[k]=self:button(16+(i-1)*step,58,step-5,tr(k),function(p)
            p.game=key
            p.note=nil
            p.page=1
            p:controls()
        end)
    end
    self.stake=ISTextEntryBox:new("1",18,400,124,34)
    self.stake:initialise()
    self:addChild(self.stake)
    self.stake:setOnlyNumbers(true)
    self.stake:setMaxTextLength(7)
    self.pick=self:button(152,400,160,tr("Red"),function(p,b)
        p.choice=p.choice%4+1
        b:setTitle(tr(choices[p.choice]))
    end)
    self.start=self:button(w-208,400,190,tr("Play"),function(p) p:send("start") end)
    self.hit=self:button(w-370,400,170,tr("Hit"),function(p) p:send("hit") end)
    self.stand=self:button(w-190,400,172,tr("Stand"),function(p) p:send("stand") end)
    self.prev=self:button(16,400,120,"<",function(p) p.page=p.page-1 p:controls() end)
    self.nextPage=self:button(w-136,400,120,">",function(p) p.page=p.page+1 p:controls() end)
end

local function center(p,text,x,y,gold)
    p:drawTextCentre(text,x,y,1,gold and 0.81 or 1,gold and 0.38 or 1,1,UIFont.Medium)
end
local function cards(p,hand,y,hidden)
    local count=#hand+(hidden and 1 or 0)
    local step=math.min(52,math.floor((p.width-190)/count))
    for i=1,count do
        local x=142+(i-1)*step
        local back=not hand[i]
        p:drawRect(x,y,44,58,1,back and 0.13 or 0.98,back and 0.24 or 0.95,back and 0.47 or 0.83)
        p:drawTextCentre(faces[hand[i]] or "?",x+22,y+14,back and 1 or 0.13,0.2,0.2,1,UIFont.Medium)
    end
end

function P:board(r,frame)
    local mid=self.width/2
    if self.game=="Log" then
        local rows=self.data.log
        if #rows==0 then center(self,tr("NoRounds"),mid,205) end
        for i=1,6 do
            local e=rows[(self.page-1)*6+i]
            if e then
                local y=115+(i-1)*39
                self:drawRect(26,y,self.width-52,36,1,0.06,0.19,0.17)
                self:drawText("#"..e.id.."   "..tr(e.game),42,y+8,1,1,1,1,UIFont.Small)
                self:drawText(tr("Bet").." $"..e.bet,mid-40,y+8,1,1,1,1,UIFont.Small)
                self:drawTextRight(money(e.net),self.width-42,y+7,1,e.net<0 and 0.55 or 1,0.57,1,UIFont.Medium)
            end
        end
        center(self,tostring(self.page),mid,405)
        return
    end
    if r and r.game~=self.game then r=nil end
    if self.game=="Blackjack" then
        if r then
            self:drawText(tr("Dealer"),34,151,1,1,1,1,UIFont.Small)
            self:drawText(tr("You"),34,225,1,1,1,1,UIFont.Small)
            local y=frame and math.min(frame*3,12) or 12
            cards(self,r.house,123+y,self.data.active)
            cards(self,r.you,197+y,false)
            center(self,self.data.active and "?" or tostring(J.score(r.house)),self.width-55,149,true)
            center(self,tostring(J.score(r.you)),self.width-55,223,true)
        else center(self,"BLACKJACK   /   21",mid,191,true) end
    elseif self.game=="Slots" then
        for i=1,3 do
            local x=mid+(i-2)*115
            local spin=frame and frame<i*4
            local symbol=spin and (frame+i)%5+1 or (r and r.reels[i] or i)
            self:drawRect(x-52,152,104,94,1,0.83,0.61,0.25)
            self:drawRect(x-48,156,96,86,1,0.09,0.11,0.15)
            center(self,symbols[symbol],x,187,true)
        end
    elseif self.game=="Roulette" then
        local n=frame and (frame*11)%37 or (r and r.number or 0)
        for i=-3,3 do
            local v=(37+n+i)%37
            local x=mid+70*i
            if i==0 then self:drawRect(x-35,154,70,84,1,1,0.78,0.34) end
            self:drawRect(x-31,158,62,76,1,cardColor(v))
            center(self,tostring(v),x,183)
        end
        if r and not frame then center(self,tr(r.choice).."  /  "..tr(J.color(n)),mid,249) end
    else
        center(self,tr("You"),mid-113,151)
        center(self,tr("Dealer"),mid+113,151)
        center(self,tostring(frame and (frame*17)%100+1 or (r and r.left or "--")),mid-113,203,true)
        center(self,"VS",mid,203)
        center(self,tostring(frame and (frame*27)%100+1 or (r and r.right or "--")),mid+113,203,true)
    end
    if r and not frame then
        local result=self.data.active and tr("Resume") or
            (tr(r.net>0 and "Won" or (r.net==0 and "Tie" or "Lost")).."   "..money(r.net))
        center(self,result,mid,299,true)
    end
end

function P:prerender()
    ISPanel.prerender(self)
    local d,w=self.data,self.width
    self:drawRect(1,1,w-2,48,1,0.27,0.09,0.12)
    self:drawText("SPIFFO'S JACKPOT",18,13,1,0.84,0.47,1,UIFont.Medium)
    self:drawRect(16,104,w-32,253,1,0.64,0.47,0.21)
    self:drawRect(18,106,w-36,249,1,0.025,0.25,0.19)
    if d.rules then
        local frame
        if self.animation then
            frame=math.floor((getTimestampMs()-self.animation)/60)
            if frame>=12 then
                self.animation=nil
                frame=nil
                self:controls()
                sound(d.round.net and d.round.net>0 and "UIActivatePlayButton" or "UISelectListItem",d.rules.volume)
            end
        end
        self:drawTextRight((isClient() and getText("UI_ZBay_Wallet") or "Knox Bank").."  $"..d.balance,w-140,13,1,1,1,1,UIFont.Medium)
        self:board(d.round,frame)
        if self.game~="Log" then
            local limits=tr("Bet").."   $"..d.rules.min.." - $"..d.rules.max
            if d.active then limits=tr("Bet").." $"..d.round.bet end
            self:drawText(limits,18,370,1,1,1,1,UIFont.Small)
        end
    end
    local hint=tr(self.game.."Help")
    if self.game=="Duel" and d.rules then hint=hint.." "..d.rules.chance.."%" end
    self:drawText(self.note or hint,18,454,1,0.87,0.62,1,UIFont.Small)
end

function P.open(session)
    if session.jackpot then session.jackpot:bringToTop() return end
    if not session.canUse() or not J.enabled() then return end
    local n=session.player:getPlayerNum()
    local sw,sh=getPlayerScreenWidth(n),getPlayerScreenHeight(n)
    local w,h=math.min(sw,758),500
    local panel=P:new(getPlayerScreenLeft(n)+(sw-w)/2,getPlayerScreenTop(n)+(sh-h)/2,w,h)
    panel.session=session
    panel:initialise()
    ZBayKnoxWindows.mount(panel,session,"Jackpot")
    session.jackpot=panel
    active[session.player]=panel

    panel:send("view")
end
