function isServer() return true end
local db={}
ModData={getOrCreate=function(key) db[key]=db[key] or {} return db[key] end}
function sendServerCommand(p,module,command,result) if type(p)=="table" then p.response=result end end
function sendAddItemToContainer() end
function sendRemoveItemFromContainer() end
local terminal,area=computer(72)
points[0]=area
function shopper(name,id)
    local p={name=name,id=id,bag=inventory(),sq=area}
    function p:getModData() self.data=self.data or {} return self.data end
    function p:getUsername() return self.name end
    function p:getOnlineID() return self.id end
    function p:getInventory() return self.bag end
    function p:isDead() return false end
    function p:getSquare() return self.sq end
    function p:getVehicle() return nil end
    function p:send(op,tab,args)
        local t=args or {}
        t.op=op
        t.tab=tab
        if not t.seq then t.seq=self.response and self.response.seq or 0 end
        t.x,t.y,t.z=0,0,0
        Events.OnClientCommand.run("ZBayMarket","request",self,t)
        return self.response
    end
    return p
end
