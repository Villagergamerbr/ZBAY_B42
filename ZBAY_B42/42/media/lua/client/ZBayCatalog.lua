-- The catalog contains script definitions only. Never spawn inventory items to browse.
ZBayCatalog = {}
local Catalog = ZBayCatalog
local cache

local function price(id)
    -- Stable within and across sessions. Original default ZombRand(1, 100).
    local n = 0
    for i = 1, #id do n = (n * 31 + string.byte(id, i)) % 1000003 end
    return 1 + n % 99
end

local function label(key, fallback)
    return getTextOrNull(key) or fallback
end

-- Iterative merge sort avoids Kahlua's stack limit on large mod lists.
local function sortRows(rows)
    local count, width, temp = #rows, 1, {}
    while width < count do
        for start = 1, count, width * 2 do
            local middle = math.min(start+width, count+1)
            local last = math.min(start+width*2-1, count)
            local left, right = start, middle
            for i=start,last do
                local a,b = rows[left],rows[right]
                if right > last or (left < middle and
                    (a.name < b.name or (a.name == b.name and a.id < b.id))) then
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

function Catalog.load()
    if cache then return cache end
    local data = {items = {}, byId = {}, types = {}}
    local source = getAllItems()
    for i = 0, source:size() - 1 do
        local item = source:get(i)
        local id = item:getFullName()
        if id and id ~= "" and not data.byId[id] and not item:getObsolete()
            and not item:isHidden() and item:getModuleName() ~= "ZBY"
            and id ~= "Base.Money" and id ~= "Base.MoneyBundle" then
            local name = item:getDisplayName() or id
            local cat = item:getDisplayCategory()
            cat = cat and label("IGUI_ItemCat_" .. cat, cat) or getText("UI_ZBay_Other")
            local kind = item:getItemType()
            local sub = kind and label(kind:getTranslationName(), kind:toString()) or getText("UI_ZBay_Other")
            local row = {id=id, name=name, cat=cat, sub=sub, script=item, price=price(id),
                search=string.lower(name .. " " .. id)}
            data.types[cat] = data.types[cat] or {}
            data.types[cat][sub] = true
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
        if (not cart or cart[row.id]) and (not cat or row.cat == cat)
            and (not sub or row.sub == sub)
            and (needle == "" or string.find(row.search, needle, 1, true)) then
            table.insert(rows, row)
        end
    end
    return rows
end

function Catalog.change(data, cart, id, delta)
    if not data.byId[id] or (delta ~= 1 and delta ~= -1) then return false end
    local n = (cart[id] or 0) + delta
    if n < 0 or n > 999 then return false end
    cart[id] = n > 0 and n or nil
    return true
end

function Catalog.total(data, cart)
    local qty, amount = 0, 0
    for id, n in pairs(cart) do
        local row = data.byId[id]
        if not row or type(n) ~= "number" or n < 1 or n > 999 or n ~= math.floor(n) then return nil end
        qty = qty + n
        amount = amount + n * row.price
    end
    return qty, amount
end

function Catalog.checkFunds(data, cart, player)
    local qty, amount = Catalog.total(data, cart)
    if not qty or qty == 0 then return nil end
    local cash = player:getInventory():getItemCountRecurse("Base.Money")
    return cash >= amount, cash, amount
end

Events.OnGameStart.Add(function() cache = nil end)
