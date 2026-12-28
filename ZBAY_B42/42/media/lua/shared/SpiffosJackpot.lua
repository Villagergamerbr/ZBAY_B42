-- Spiffo's Jackpot. Only the solo game or server owns the deck, balance and results.
require "ZBayMarket"
SpiffosJackpot={}
local J=SpiffosJackpot
local games={Duel=true,Slots=true,Roulette=true,Blackjack=true}
local red={[1]=true,[3]=true,[5]=true,[7]=true,[9]=true,[12]=true,[14]=true,[16]=true,
    [18]=true,[19]=true,[21]=true,[23]=true,[25]=true,[27]=true,[30]=true,[32]=true,[34]=true,[36]=true}
local function opt(k,d)
    local s=SandboxVars and SandboxVars.ZBay42
    if s and s["Jackpot"..k]~=nil then return s["Jackpot"..k] end
    return d
end
function J.enabled(game)
    return opt("Enabled",true) and (not game or (games[game] and opt(game,true)))
end
function J.rules()
    local min=opt("Min",1)
    return {min=min,max=opt("Max",500),chance=math.min(100,math.max(0,opt("Chance",50))),
        volume=math.min(100,math.max(0,opt("Volume",30)))}
end
function J.color(n)
    if n==0 then return "Green" end
    return red[n] and "Red" or "Black"
end
local function duel(r,chance)
    local roll=ZombRand(100)
    local low=1+ZombRand(99)
    local high=low+1+ZombRand(100-low)
    if roll<chance then r.left=high r.right=low return r.bet*2 end
    if chance>0 and roll==99 then r.left=low r.right=low return r.bet end
    r.left=low r.right=high
    return 0
end
local function slots(r)
    local a,b,c=ZombRand(5)+1,ZombRand(5)+1,ZombRand(5)+1
    r.reels={a,b,c}
    if a==b and b==c then return 10*r.bet end
    if a==b or b==c or a==c then return r.bet end
    return 0
end
local function roulette(r)
    local n=ZombRand(37)
    r.number=n
    if n==0 then return 0 end
    local parity=n%2==0 and "Even" or "Odd"
    if r.choice==J.color(n) or r.choice==parity then return 2*r.bet end
    return 0
end
function J.score(cards)
    local total,aces=0,0
    for _,rank in ipairs(cards) do
        if rank==1 then aces=aces+1 total=total+11
        else total=total+math.min(10,rank) end
    end
    while total>21 and aces>0 do total=total-10 aces=aces-1 end
    return total
end
local function draw(h,hand)
    hand[#hand+1]=table.remove(h.deck,1+ZombRand(#h.deck))
end
local function deal(r)
    r.deck={}
    r.you={}
    r.house={}
    for i=1,52 do r.deck[i]=1+(i-1)%13 end
    for i=1,2 do draw(r,r.you) draw(r,r.house) end
    local a,b=J.score(r.you),J.score(r.house)
    if a==21 and b==21 then return r.bet end
    if a==21 then return math.floor(r.bet*2.5) end
    if b==21 then return 0 end
end
local function play(r,op)
    if op=="hit" then draw(r,r.you) end
    local a=J.score(r.you)
    if a>21 then return 0 end
    if op=="hit" and a<21 then return end
    while J.score(r.house)<17 do draw(r,r.house) end
    local b=J.score(r.house)
    if a==b then return r.bet end
    if b>21 or a>b then return r.bet*2 end
    return 0
end

local function change(p,owner,amount,kind,id)
    if isServer() then owner.credit=owner.credit+amount
    else ZBayBank.jackpotEntry(p,amount,kind,id) end
end
local function finish(p,owner,state,r,paid)
    if paid==nil then state.hand=r return end
    state.hand=nil
    r.deck=nil
    r.net=paid-r.bet
    if paid>0 then change(p,owner,paid,paid==r.bet and "JPReturn" or "JPPayout",r.id) end
    state.last=r
    table.insert(state.log,1,{id=r.id,game=r.game,bet=r.bet,net=r.net,hour=math.floor(getGameTime():getWorldAgeHours())})
    if #state.log>30 then table.remove(state.log) end
end
local function execute(p,owner,state,a,rules)
    if a.seq~=state.seq then return "JPStale" end
    if state.hand then
        if a.op~="hit" and a.op~="stand" then return "JPResume" end
        state.seq=state.seq+1
        local h=state.hand
        finish(p,owner,state,h,play(h,a.op))
        return
    end
    if a.op~="start" or not games[a.game] or not J.enabled(a.game) then return "JPDisabled" end
    if type(a.bet)~="number" or a.bet~=math.floor(a.bet) or a.bet<rules.min or a.bet>rules.max then return "JPAmount" end
    local r={bet=a.bet,game=a.game,id=state.seq+1}
    if r.game=="Roulette" then
        local c=a.choice
        if c~="Red" and c~="Black" and c~="Even" and c~="Odd" then return "JPChoice" end
        r.choice=c
    end
    if not isServer() and not ZBayBank.hasCard(p) then return "NeedCard" end
    if (owner.credit or owner.balance)<r.bet then return "Short" end
    local paid
    if r.game=="Duel" then paid=duel(r,rules.chance)
    elseif r.game=="Slots" then paid=slots(r)
    elseif r.game=="Roulette" then paid=roulette(r)
    else paid=deal(r) end
    state.seq=r.id
    change(p,owner,-r.bet,"JPStake",r.id)
    finish(p,owner,state,r,paid)
end

-- Also called when the app is hidden, on the next account or wallet access.
function J.reconcile(p,owner)
    local state=owner.jackpot
    if not state then return end
    if state.hand and not J.enabled("Blackjack") then
        state.seq=state.seq+1
        finish(p,owner,state,state.hand,state.hand.bet)
    end
end

function J.request(p,a)
    if isClient() or not p or p:isDead() or p:getVehicle() or type(a)~="table" then return end
    local owner
    if isServer() then owner=ZBayMarket.walletForDealer(p) else owner=ZBayBank.account(p) end
    if not owner then return end
    owner.jackpot=owner.jackpot or {seq=0,log={}}
    local state=owner.jackpot
    local rules=J.rules()
    J.reconcile(p,owner)
    local msg
    if a.op~="view" then msg=execute(p,owner,state,a,rules) end
    local result={balance=owner.credit or owner.balance,seq=state.seq,msg=msg,rules=rules,
        log=state.log,enabled={},round=state.last}
    for k in pairs(games) do result.enabled[k]=J.enabled(k) end
    if state.hand then
        local h=state.hand
        result.round={game="Blackjack",id=h.id,bet=h.bet,you=h.you,house={h.house[1]}}
        result.active=true
    end
    return result
end
