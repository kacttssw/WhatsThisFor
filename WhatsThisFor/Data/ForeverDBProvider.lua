local _, WTF = ...

function WTF.open()
    if WTF.snapshot and WTF.snapshot.uses and WTF.snapshot.nameOrder and WTF.snapshot.stats then return WTF.snapshot end
    return nil, "Missing data. Reinstall the complete WhatsThisFor package."
end

local cache, pending = {}, {}
local searchDB, order, keys, dirty
-- Reuse the offline name order. Insert only names subsequently resolved by WoW.
local function prepare(db)
    if searchDB ~= db then
        searchDB, order, keys, dirty = db, {}, {}, true
        for i,id in ipairs(db.nameOrder) do
            order[i] = id
            keys[id] = db.item[id][1]:lower()
        end
    end
    if not dirty then return end
    for id,name in pairs(cache) do
        if not keys[id] or keys[id]=="" then
            local key = name:lower()
            if keys[id]=="" then
                for i,v in ipairs(order) do if v==id then table.remove(order,i) break end end
            end
            local lo,hi = 1,#order+1
            while lo<hi do
                local mid = math.floor((lo+hi)/2)
                local other = order[mid]
                if keys[other]<key or (keys[other]==key and other<id) then
                    lo = mid+1
                else
                    hi = mid
                end
            end
            keys[id]=key
            table.insert(order,lo,id)
        end
    end
    dirty=false
end

function WTF.search(db,text)
    prepare(db)
    local query = text:lower()
    local exact, prefix, other = {}, {}, {}
    for _,id in ipairs(order) do
        local key = keys[id]
        local pos = key:find(query,1,true)
        if pos then
            local group = key==query and exact or (pos==1 and prefix or other)
            group[#group+1] = id
        end
    end
    for _,id in ipairs(prefix) do exact[#exact+1] = id end
    for _,id in ipairs(other) do exact[#exact+1] = id end
    return exact
end
local listener
local function readName(id)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    if not get then return end
    local ok, name = pcall(get, id)
    if ok and not (issecretvalue and issecretvalue(name)) and type(name)=="string" and name ~= "" then
        cache[id], dirty = name, true
    end
end

function WTF.itemName(db, id)
    local name = (db.item[id] or {})[1]
    if name and name ~= "" then return name end
    if cache[id] then return cache[id] end
    local now = GetTime and GetTime() or 0
    if (not pending[id] or now >= pending[id]) and (C_Item or GetItemInfo) then
        if not listener then
            listener = CreateFrame("Frame")
            listener:RegisterEvent("GET_ITEM_INFO_RECEIVED")
            listener:SetScript("OnEvent", function(_, _, item, success)
                if (issecretvalue and issecretvalue(item)) or not pending[item] then return end
                pending[item] = nil
                if not success then return end
                readName(item)
                if cache[item] then
                    WTF.refreshName(item, cache[item])
                    WTF.refreshMaterials(item)
                end
            end)
        end
        -- A missing server response must not disable an ID for the whole session.
        pending[id] = now + 15
        readName(id)
        if cache[id] then
            pending[id] = nil
        elseif C_Item and C_Item.RequestLoadItemDataByID then
            local ok = pcall(C_Item.RequestLoadItemDataByID, id)
            if not ok then pending[id] = nil end
        end
    end
    return cache[id] or ("Item #" .. id)
end

function WTF.questName(db, id)
    return (db.quest[id] or {})[1] or ("Quest #" .. id)
end
