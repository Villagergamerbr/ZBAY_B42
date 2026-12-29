local function check(v,m) if not v then error(m) end end
local S,E,C,O=ZBayStock,ZBayEconomy,ZBayCatalog,ZBayOrders
local cfg=SandboxVars.ZBay42
local id="Base.Food1"
local oldTime=getGameTime
local day,hours=1,0
function getGameTime()
    local g=oldTime()
    g.getDay=function() return day end
    g.getWorldAgeHours=function() return hours end
    return g
end
worldEconomy={}
local db=E.data()
cfg.StockEmpty=100
cfg.EconomyEditor=true
cfg.StockMax=30
cfg.StockMin=1
cfg.RestockHours=72
cfg.RestockPercent=50
cfg.DailyOffers=10
cfg.LimitedStock=true
cfg.DemandMax=50
cfg.NormalHours=24
local inv=inventory()
function player:getInventory() return inv end
player.data={}
inv:AddItems("Base.MoneyBundle",10)
local data=C.load()
check(S.capacity("Base.Generator_Yellow","Electronics")==1 and S.capacity(id,"Food")==30,"category limits")
check(S.capacity("Base.Hammer","ToolWeapon")==12,"tools")
check(data.byId[id].left==0 and not C.change(data,{},id,1),"empty")
check(not C.total(data,{[id]=1}),"empty totals")
hours=71
check(S.line(db,id,"Food")==0,"too soon")
hours=72
check(C.load().byId[id].left==15 and S.line(db,"Base.Generator","Electronics")==1,"partial refill")
hours=720
day=2
check(C.load().byId[id].left==30,"many cycles")
local function deals()
    local count=0
    for key,value in pairs(db.deals) do
        local r=data.byId[key]
        check(r.price<r.regular and value<=35 and r.price>=r.regular*0.65,"discount range")
        count=count+1
    end
    return count
end
check(deals()==10,"daily offers")
local oldDeals=db.deals
C.load()
check(db.deals==oldDeals,"no refresh rerolls")
day=3
C.load()
check(oldDeals~=db.deals and deals()==10,"new day")
cfg.DailyOffers=0
day=4
C.load()
local function admin(n,price)
    return E.save(player,{revision=db.revision,id=id,group="items",price=price,stock=n,
        stockRev=db.stockRev or 0,period=S.period(db),blocked=false,noSale=false})
end
check(admin(4,0) and not admin(1000,0),"admin checks")
local s=point(83)
setPoint(s)
local balance=ZBayBank.cash(player)
check(not O.place(player,{[id]=5},false) and ZBayBank.cash(player)==balance,"oversell")
local order=O.place(player,{[id]=4},false)
check(order and C.load().byId[id].left==0,"stock paid")
check(not O.place(player,{[id]=1},false),"sold out")
check(O.cancel(player,order) and not O.cancel(player,order),"cancel once")
O.process(player)
check(C.load().byId[id].left==4 and ZBayBank.cash(player)==balance,"cancel restores")
local failed=O.place(player,{[id]=3},false)
missing=id
hours=745
O.process(player)
O.process(player)
missing=nil
check(failed.state=="Failed" and C.load().byId[id].left==4 and ZBayBank.cash(player)==balance,"failed restores")
check(admin(30,0),"restock")
local paid=O.place(player,{[id]=15},false)
local row=C.load().byId[id]
check(paid and row.left==15 and row.price>5 and row.demand==25,"demand")
worldEconomy={}
C.load()
worldEconomy=db
check(C.load().byId[id].left==15,"world state")
hours=792
row=C.load().byId[id]
check(row.left==30 and row.price==5 and row.demand==0,"decay")
check(admin(5,17),"override")
check(O.place(player,{[id]=1},false) and C.load().byId[id].price==17,"fixed price")
check(admin(-1,0) and not db.stock[id],"reset")
cfg.LimitedStock=false
check(S.adjust(db,{[id]=500},false)==nil,"unlimited")
local _,left=S.quote(db,id,"Food")
check(left==999,"unlimited quantity")
cfg.LimitedStock=true
cfg.StockEmpty=0
getGameTime=oldTime
return "STOCK SOLO PASS"
