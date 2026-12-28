local p=shopper("jackpot-player",44)
local u=ZBayMarket.walletForDealer(p)
u.credit=100
local function request(a)
    a.x,a.y,a.z=0,0,0
    Events.OnClientCommand.run("SpiffosJackpot","request",p,a)
    return p.response
end
local cfg=SandboxVars.ZBay42
cfg.JackpotChance=0
local t={op="start",game="Duel",seq=0,bet=10,chance=100,payout=9999}
p.sq.grid=false
verifyJP(request(t).msg=="NoPower" and u.credit==100,"no power")
p.sq.grid=true
verifyJP(request(t).balance==90,"server decides")
verifyJP(request(t).msg=="JPStale" and u.credit==90,"replay")
t.game="Blackjack"
t.seq=1
local h=request(t)
verifyJP(h.active and #h.round.house==1 and not h.round.deck,"hidden deck")
p=shopper("jackpot-player",45)
verifyJP(request({op="view"}).active and u.credit==80,"reconnect")
local endHand=request({op="stand",seq=h.seq})
verifyJP(not endHand.active and endHand.balance==90+endHand.round.net,"single settlement")
local previous=u.credit
request({op="start",game="Blackjack",bet=10,seq=endHand.seq})
cfg.JackpotEnabled=false
verifyJP(ZBayMarket.walletForDealer(p).credit==previous,"disabled refund to server wallet")
return "JACKPOT MP SIMULATION PASS"
