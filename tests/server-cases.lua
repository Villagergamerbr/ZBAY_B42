local function check(ok,msg) if not ok then error(msg) end end
local seller=shopper("seller",1)
local buyer=shopper("buyer",2)
local other=shopper("other",3)
seller.bag:AddItem("Base.Nails")
seller.bag:AddItem("Base.Nails")
local key=seller:send("view","sell").rows[1].key
check(other:send("list","mine",{key=key,n=1,price=1}).msg=="InvalidAmount","ownership")
check(seller:send("list","mine",{key=key,n=2,price=-1}).msg=="InvalidAmount","bad price")
local ad=seller:send("list","mine",{key=key,n=2,price=80}).rows[1]
check(#seller.bag.items==0,"escrow")
check(seller:send("buy","browse",{id=ad.id,price=80}).msg=="Gone","no self buy")
check(other:send("cancel","mine",{id=ad.id}).msg=="Gone","no theft")
buyer.bag:AddItem("Base.MoneyBundle")
other.bag:AddItem("Base.MoneyBundle")
check(buyer:send("fund","browse").balance==100,"fund")
check(other:send("fund","browse").balance==100,"second buyer")
check(buyer:send("buy","browse",{id=ad.id,price=1}).msg=="Gone","forged price")
buyer.sq.grid=false
check(buyer:send("buy","browse",{id=ad.id,price=80}).msg=="NoPower","power")
buyer.sq.grid=true
local seq=buyer:send("view","browse").seq
local receipt=buyer:send("buy","browse",{id=ad.id,price=80,seq=seq})
check(receipt.balance==20 and #buyer.bag.items==1 and #buyer.bag.items[1].bag.items==2,"buyer receipt")
check(buyer:send("buy","browse",{id=ad.id,price=80,seq=seq}).msg=="Gone","duplicate command")
check(other:send("buy","browse",{id=ad.id,price=80}).balance==100 and #other.bag.items==0,"concurrent buyer")
local back=shopper("seller",4)
local history=back:send("view","history")
check(history.balance==76 and history.rows[1].kind=="Sold","offline credit and commission")
check(back:send("cashout","history").balance==0 and #back.bag.items==76,"withdraw")
back.bag:AddItem("Base.Nails")
local listing=back:send("list","mine",{key=key,n=1,price=50}).rows[1]
local priceChange=back:send("counter","mine",{id=listing.id,price=70})
check(priceChange.rows[1].price==70,"counter price")
check(other:send("buy","browse",{id=listing.id,price=50}).msg=="Gone","stale quote")
SandboxVars.ZBay42.MarketEnabled=false
check(back:send("cancel","mine",{id=listing.id}).msg=="Returned","recover when disabled")
check(other:send("cashout","browse").balance==0,"recover funds when disabled")
return "MP SIMULATION PASS"
