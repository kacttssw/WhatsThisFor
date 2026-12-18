local _, WTF = ...
local cached, source, lastID

local skills = {
    [164]="Blacksmithing", [165]="Leatherworking", [171]="Alchemy", [185]="Cooking",
    [186]="Mining", [197]="Tailoring", [202]="Engineering",
    [333]="Enchanting", [129]="First Aid", [182]="Herbalism", [393]="Skinning", [356]="Fishing", [755]="Jewelcrafting"
}

local function byProfession(a,b)
    if a.profession ~= b.profession then return a.profession < b.profession end
    local first, second = a.level or math.huge, b.level or math.huge
    if first ~= second then return first < second end
    if a.name ~= b.name then return (a.name or "") < (b.name or "") end
    return a.id < b.id
end

-- Only the currently inspected item needs expanded records and sorting.
function WTF.details(db,id)
    if source == db and lastID == id then return cached end
    local refs = db.uses[id]
    if not refs then return nil end
    local recipes, quests = {}, {}
    for _,ref in ipairs(refs) do
        if ref > 0 then
            local r = db.recipe[ref]
            recipes[#recipes+1] = {id=ref, count=r.re[id], product=r.m, skill=r.s,
                profession=skills[r.s] or ("Profession " .. (r.s or "?")), level=r.l, name=r.name}
        else
            local q = db.qx[-ref]
            quests[#quests+1] = {id=-ref, flags=db.qflag[-ref] or "", count=q.counts and q.counts[id]}
        end
    end
    table.sort(recipes,byProfession)
    table.sort(quests,function(a,b)
        local x,y = db.quest[a.id].level or math.huge, db.quest[b.id].level or math.huge
        if x ~= y then return x < y end
        return a.id < b.id
    end)
    source, lastID, cached = db,id,{recipes=recipes,quests=quests}
    return cached
end

function WTF.useCount(db,id)
    local refs = db.uses[id]
    return refs and #refs or 0
end

function WTF.parse(text)
    return tonumber(text:match("item:(%d+)") or text:match("^%s*(%d+)%s*$"))
end
