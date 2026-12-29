require "ZBayStock"
local S=ZBayStock
require "ZBayEconomy"
require "ZBayBank"
-- The catalog contains script definitions only. Never spawn inventory items to browse.
ZBayCatalog = {}
local Catalog = ZBayCatalog
local cache

local E=ZBayEconomy
local function label(key, fallback)
    return getTextOrNull(key) or fallback
end

-- Iterative merge sort avoids Kahlua's stack limit on large mod lists.
local function sortRows(rows,mode)
    local function before(a,b)
        if mode==4 and a.name~=b.name then return a.name>b.name end
        if mode==5 and a.discount~=b.discount then return a.discount>b.discount end
        if mode==6 and a.left~=b.left then return a.left>b.left end
        if mode==7 and a.weight~=b.weight then return a.weight<b.weight end
        if (mode==2 or mode==3) and a.price~=b.price then
            if mode==2 then return a.price<b.price end
            return a.price>b.price
        end
        return a.name<b.name or (a.name==b.name and a.id<b.id)
    end
    local count, width, temp = #rows, 1, {}
    while width < count do
        for start = 1, count, width * 2 do
            local middle = math.min(start+width, count+1)
            local last = math.min(start+width*2-1, count)
            local left, right = start, middle
            for i=start,last do
                local a,b = rows[left],rows[right]
                if right > last or (left < middle and
                    before(a,b)) then
                    temp[i] = a
                    left = left+1
                else
                    temp[i] = b
                    right = right+1
                end
            end
        end
        rows,temp = temp,rows
        width = width*2
    end
    return rows
end

local function sortedKeys(map)
    local keys = {}
    for k in pairs(map) do table.insert(keys, k) end
    table.sort(keys)
    return keys
end

local function update(row,db)
    row.price,row.left,row.discount,row.rare,row.demand,row.regular=S.quote(db,row.id,row.category)
    row.regular=row.regular or row.price
    row.blocked=db.items[row.id] and db.items[row.id].blocked
end
function Catalog.load()
    local db=E.data()
    S.prepare(db)
    local stamp=S.stamp()
    local cycle=E.stamp().."/"..S.period(db).."/"..(db.saleDay or -1)
    if cache and cache.world==db then
        if cache.stamp~=stamp then
            local last=S.latest
            if cycle==cache.cycle and last and last.world==db and last.revision==cache.rev+1
                and last.revision==db.stockRev then
                for id in pairs(last.changes) do
                    if cache.byId[id] then update(cache.byId[id],db) end
                end
            else
                for _,row in ipairs(cache.items) do update(row,db) end
            end
            cache.cycle,cache.rev=cycle,db.stockRev or 0
            cache.stamp=stamp
        end
        return cache
    end
    local data = {world=db, cycle=cycle, rev=db.stockRev or 0, stamp=stamp, items = {}, byId = {}, types = {}}
    local source = getAllItems()
    for i = 0, source:size() - 1 do
        local item = source:get(i)
        local id = item:getFullName()
        if not data.byId[id] and E.validItem(item,id) then
            local name = item:getDisplayName() or id
            local cat = item:getDisplayCategory()
            cat = cat and label("IGUI_ItemCat_" .. cat, cat) or getText("UI_ZBay_Other")
            local kind = item:getItemType()
            local sub = kind and label(kind:getTranslationName(), kind:toString()) or getText("UI_ZBay_Other")
            local row = {id=id, name=name, cat=cat, sub=sub, script=item, category=item:getDisplayCategory(),
                weight=item:getActualWeight(),
                modded=string.sub(id,1,5)~="Base." or (item.getModID and item:getModID()~="pz-vanilla") or false,
                search=string.lower(name .. " " .. id)}
            data.types[cat] = data.types[cat] or {}
            data.types[cat][sub] = true
            update(row,db)
            data.byId[id] = row
            table.insert(data.items, row)
        end
    end
    data.categories = sortedKeys(data.types)
    for cat, map in pairs(data.types) do data.types[cat] = sortedKeys(map) end
    data.items = sortRows(data.items)
    cache = data
    return data
end

function Catalog.filter(data, cat, sub, query, cart)
    local rows = {}
    local needle = string.lower(query or "")
    for _, row in ipairs(data.items) do
        if not row.blocked and (not cart or cart[row.id]) and (not cat or row.cat == cat)
            and (not sub or row.sub == sub)
            and (needle == "" or string.find(row.search, needle, 1, true)) then
            table.insert(rows, row)
        end
    end
    return rows
end

Catalog.sortRows=sortRows
function Catalog.change(data, cart, id, delta)
    if not data.byId[id] or data.byId[id].blocked or (delta ~= 1 and delta ~= -1) then return false end
    local n = (cart[id] or 0) + delta
    if n < 0 or n > data.byId[id].left or n > 999 then return false end
    cart[id] = n > 0 and n or nil
    return true
end

function Catalog.total(data, cart)
    local qty, amount = 0, 0
    for id, n in pairs(cart) do
        local row = data.byId[id]
        if not row or row.blocked or type(n) ~= "number" or n < 1 or n > row.left or n > 999 or n ~= math.floor(n) then return nil end
        qty = qty + n
        amount = amount + n * row.price
    end
    return qty, amount
end

function Catalog.checkFunds(data, cart, player)
    local qty, amount = Catalog.total(data, cart)
    if not qty or qty == 0 then return nil end
    local cash = ZBayBank.cash(player)
    return cash >= amount, cash, amount
end

Events.OnGameStart.Add(function() cache = nil end)
