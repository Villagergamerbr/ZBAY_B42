function verifyJP(ok,msg) if not ok then error(msg) end end
local check=verifyJP
local J=SpiffosJackpot
local inv=inventory()
function player:getInventory() return inv end
player.data={}
local acc=ZBayBank.account(player)
acc.balance=100
local cfg=SandboxVars.ZBay42
local function send(op,game,bet,choice,seq)
    local a={op=op,game=game,bet=bet,choice=choice,seq=seq or (acc.jackpot and acc.jackpot.seq or 0)}
    return J.request(player,a)
end
local rolls={}
function jpRoll(t) rolls=t end
function ZombRand(max)
    local v=table.remove(rolls,1) or 0
    check(v>=0 and v<max,"random range")
    return v
end
check(send("start","Duel",10).msg=="NeedCard","card required")
ZBayBank.issue(player)
check(send("start","Duel",101).msg=="Short","funds")
cfg.JackpotMin=5
cfg.JackpotMax=20
for _,n in ipairs({-1,0,4,5.5,21,"10"}) do
    check(send("start","Duel",n).msg=="JPAmount","bad bet")
end
cfg.JackpotEnabled=false
check(send("start","Duel",10).msg=="JPDisabled","global switch")
cfg.JackpotEnabled=true
cfg.JackpotSlots=false
check(send("start","Slots",10).msg=="JPDisabled","game switch")
cfg.JackpotSlots=true
check(acc.balance==100,"no invalid debit")
cfg.JackpotChance=0
check(send("start","Duel",5).round.net==-5,"0 percent")
cfg.JackpotChance=100
jpRoll({99,98,0})
check(send("start","Duel",20).round.net==20,"100 percent")
check(send("start","Duel",5,nil,0).msg=="JPStale","duplicate")
cfg.JackpotChance=50
jpRoll({99})
check(send("start","Duel",10).round.net==0,"tie")
jpRoll({4,4,4})
check(send("start","Slots",10).round.net==90,"triple")
jpRoll({1,1,2})
check(send("start","Slots",10).round.net==0,"pair")
jpRoll({1,2,3})
check(send("start","Slots",10).round.net==-10,"loss")
check(send("start","Roulette",10,"Green").msg=="JPChoice","invalid choice")
check(send("start","Roulette",10,"Even").round.net==-10,"zero")
jpRoll({36})
check(send("start","Roulette",10,"Red").round.net==10,"red")
check(J.score({1,1,9})==21 and J.score({1,9,9})==19,"aces")
jpRoll({0,1,7,2})
check(send("start","Blackjack",10).round.net==15,"natural blackjack")
local before=acc.balance
jpRoll({0,0,0,0})
local hand=send("start","Blackjack",10)
check(hand.active and #hand.round.house==1 and not hand.round.deck,"concealed hand")
check(send("start","Slots",10).msg=="JPResume","cannot skip")
check(send("view").active and acc.balance==before-10,"resume")
check(send("hit").active,"hit")
check(not send("stand").active,"stand")
check(send("stand").msg=="JPDisabled","no duplicate settlement")
before=acc.balance
send("start","Blackjack",10)
cfg.JackpotBlackjack=false
check(not send("view").active and acc.balance==before,"disabled refund")
cfg.JackpotBlackjack=true
jpRoll({9,1,8,2,6})
check(send("start","Blackjack",10).active,"nineteen")
check(send("hit").round.net==-10,"player bust")
local start=acc.balance
send("start","Blackjack",10)
cfg.JackpotEnabled=false
check(ZBayBank.account(player).balance==start and ZBayBank.account(player).balance==start,"hidden app refund once")
cfg.JackpotEnabled=true
for i=1,32 do send("start","Duel",5) end
check(#send("view").log==30,"bounded history")
local now=1000
function getTimestampMs() return now end
local volume
function getSoundManager()
    return {playUISound=function() return 1 end,
        getUIEmitter=function() return {setVolume=function(_,id,v) volume=v end} end}
end
local pc,sq=computer(72)
here=sq
menu(pc).on.click():perform()
buttons["Spiffo's Jackpot"].click()
local panel=buttons.UI_ZBay_JPPlay.target
for _,key in ipairs({"Duel","Slots","Roulette","Blackjack"}) do
    panel.tabs[key].click()
    panel.start.click()
    panel:prerender()
    now=now+800
    panel:prerender()
end
check(volume==0.3 and panel.data.active,"local sound and UI")
sq.grid=false
Events.OnTick.run()
check(windows==0 and send("view").active,"power loss preserves hand")
sq.grid=true
menu(pc).on.click():perform()
buttons["Spiffo's Jackpot"].click()
panel=buttons.UI_ZBay_JPPlay.target
check(panel.game=="Blackjack","resume panel")
panel.stand.click()
now=now+800
panel:prerender()
panel.tabs.Log.click()
panel:prerender()
sq.grid=false
Events.OnTick.run()
return "JACKPOT SOLO PASS"
