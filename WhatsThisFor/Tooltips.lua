local _, WTF = ...
BINDING_HEADER_WHATSTHISFOR = "WhatsThisFor"
BINDING_NAME_WHATSTHISFOR_LOOKUP = "Look up hovered item"

local function settings()
    if GetCurrentBindingSet() == 2 then
        WhatsThisForCharacterSettings = WhatsThisForCharacterSettings or {}
        return WhatsThisForCharacterSettings
    end
    WhatsThisForSettings = WhatsThisForSettings or {}
    return WhatsThisForSettings
end

-- Left Alt is a modifier shortcut, never assigned through SetBinding.
-- Once a player binds a key, clearing it must leave the action unbound.
function WTF.shortcut()
    local key, second = GetBindingKey("WHATSTHISFOR_LOOKUP")
    key = key or second
    if key then
        local label = GetBindingText and GetBindingText(key, "KEY_")
        return (label and label ~= "" and label or key), true
    end
    if settings().leftAlt ~= false then return "Left Alt", false end
    return nil, false
end

local shortcutLine
function WTF.toggleAlt()
    local label, native = WTF.shortcut()
    if native then return end
    settings().leftAlt = not label
    shortcutLine = nil
    WTF.refreshShortcut()
end
local targets = {}
local active
local function leave(self)
    self.glow:Hide()
    if active == self then active = nil end
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

local function showGivers(tip, contacts)
    if not contacts then return end
    for _, person in ipairs(contacts) do
        tip:AddLine(person[1], 1,1,1)
        local seen = {}
        for _, mapID in ipairs(person.maps) do
            local map = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
            if map and map.name and not seen[map.name] then
                tip:AddLine(map.name, .79,.79,.79)
                seen[map.name] = true
            end
        end
    end
end

local function native(owner, method, value)
    local tip = GameTooltip
    if not method then return false end
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    if tip.ClearLines then tip:ClearLines() end
    local ok, result = pcall(method, tip, value)
    if ok and result ~= false and (not tip.NumLines or tip:NumLines() > 0) then
        tip:Show()
        return true
    end
    tip:Hide()
    return false
end

local function nativeItem(owner, id)
    return id and (native(owner, GameTooltip.SetHyperlink, "item:" .. id)
        or native(owner, GameTooltip.SetItemByID, id))
end

function WTF.showItemTooltip(owner,id)
    owner.wtfItemID = id
    if not id or nativeItem(owner,id) then return end
    local tip = GameTooltip
    tip:SetOwner(owner, "ANCHOR_RIGHT")
    local name = WTF.snapshot and WTF.snapshot.item[id]
    tip:SetText(name and name[1] or ("Item #" .. id), 1,.82,0)
    tip:Show()
    -- A search result can be an item that the client has never loaded.
    if Item and Item.CreateFromItemID then
        local detail = owner.detail
        pcall(function()
            local item = Item:CreateFromItemID(id)
            item:ContinueOnItemLoad(function()
                if owner.detail == detail and tip:IsOwned(owner) and tip:IsShown()
                    and owner.wtfItemID == id then nativeItem(owner,id) end
            end)
        end)
    end
end

local function nativeQuest(owner,id,level)
    local link = "quest:" .. id .. ":" .. (level or -1)
    local get = C_QuestLog and C_QuestLog.GetQuestLink or GetQuestLink
    if get then
        local ok, value = pcall(get,id)
        if ok and type(value)=="string" and value:find("quest:" .. id .. ":",1,true) then
            link = value
        end
    end
    return native(owner, GameTooltip.SetHyperlink, link)
end

local function enter(self)
    local d = self.detail
    if not d then return end
    active = self
    self.glow:Show()
    local tip = GameTooltip
    if d.action then
        WTF.showItemTooltip(self,d.resultID)
        return
    end
    local loaded
    if d.recipe then
        loaded = nativeItem(self, d.recipe.product)
    else
        loaded = nativeQuest(self,d.quest.id,(d.db.quest[d.quest.id] or {}).level)
    end
    if not loaded then
        tip:SetOwner(self, "ANCHOR_RIGHT")
        tip:SetText(d.title, 1, .82, 0)
    else
        tip:AddLine(" ")
    end
    local function material(id, count)
        local selected = id == d.item
        tip:AddLine((count or "?") .. "x  " .. WTF.itemName(d.db, id),
            selected and .35 or 1, 1, 1, true)
    end
    if d.recipe then
        local r = d.recipe
        tip:AddLine(d.skill .. " " .. (r.level or "?") .. "  •  Spell #" .. r.id)
        if r.product and not loaded then
            tip:AddLine("Creates " .. WTF.itemName(d.db,r.product), 1,1,1,true)
        end
        tip:AddLine("Reagents", 1,.82,0)
        local reagents = d.db.recipe[r.id].re
        local ids = {}
        for id in pairs(reagents) do ids[#ids+1] = id end
        table.sort(ids)
        for _,id in ipairs(ids) do material(id, reagents[id]) end
    else
        local q = d.quest
        local row = d.db.qx[q.id]
        local info = d.db.quest[q.id] or {}
        local level = info.level and ("Level " .. info.level .. "  •  ") or ""
        tip:AddLine(level .. "Quest #" .. q.id .. (q.flags:find("p") and "  •  Repeatable" or ""))
        showGivers(tip, info.giver)
        tip:AddLine("Required items", 1,.82,0)
        for _,id in ipairs(row[10]) do material(id, row.counts and row.counts[id]) end
    end
    tip:Show()
end

function WTF.refreshMaterials(item)
    if not active or not GameTooltip:IsOwned(active) or not GameTooltip:IsShown() then return end
    local d = active.detail
    if d.action then return end
    if d.recipe then
        local recipe = d.db.recipe[d.recipe.id]
        if recipe.m == item or recipe.re[item] then enter(active) end
    else
        for _, id in ipairs(d.db.qx[d.quest.id][10]) do
            if id == item then enter(active) return end
        end
    end
end

function WTF.bindRow(parent, row, detail, top, size, width)
    local hit = targets[row]
    if not hit and detail then
        hit = CreateFrame("Button", nil, parent)
        targets[row] = hit
        hit.glow = hit:CreateTexture(nil, "BACKGROUND")
        hit.glow:SetAllPoints(hit)
        hit.glow:SetColorTexture(1,.82,.28,.11)
        hit.amount = hit:CreateFontString(nil,"OVERLAY","GameFontHighlight")
        hit.amount:SetPoint("LEFT",hit,"LEFT",0,0)
        hit.amount:SetWidth(36)
        hit.amount:SetJustifyH("RIGHT")
        hit.amount:SetTextColor(1,.87,.55)
        hit.note = hit:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
        hit.note:SetPoint("RIGHT",hit,"RIGHT",-4,0)
        hit.note:SetWidth(140)
        hit.note:SetJustifyH("RIGHT")
        hit.note:SetTextColor(.79,.79,.79)
        hit:EnableMouse(true)
        hit:SetScript("OnClick", function(self)
            local d = self.detail
            if d and d.action then d.action() end
        end)
        hit:SetScript("OnEnter", enter)
        hit:SetScript("OnLeave", leave)
        hit:SetScript("OnHide", leave)
    end
    if hit then
        leave(hit)
        hit.detail = detail
        if detail then
            hit:ClearAllPoints()
            hit:SetPoint("TOPLEFT",parent,"TOPLEFT",0,-top)
            hit:SetSize(width,size)
            hit.amount:SetText(detail.action and "" or ((detail.count or "?") .. "x"))
            hit.note:SetText(detail.note)
            hit:Show()
        else
            hit:Hide()
        end
    end
end

local marked = {}
local useLines = {}
local function updateHint()
    local label = WTF.shortcut()
    shortcutLine = label and ("Press " .. label .. " to view uses") or false
end
local function restricted(value)
    return issecretvalue and issecretvalue(value)
end
local function clear(tip) marked[tip] = nil end
local function getID(tip, data)
    local id = data and data.id
    if restricted(id) then return end
    if not id then
        local _, link = tip:GetItem()
        if not restricted(link) and link then id = WTF.parse(link) end
    end
    if type(id)=="number" and id>0 then return id end
end

-- Native action bars and button name prefixes (without slot numbers).
local actionFrames = {
    MainActionBar=true, ActionButton=true,
    MultiBarBottomLeft=true, MultiBarBottomLeftButton=true,
    MultiBarBottomRight=true, MultiBarBottomRightButton=true,
    MultiBarLeft=true, MultiBarLeftButton=true,
    MultiBarRight=true, MultiBarRightButton=true,
    MultiBar5=true, MultiBar5Button=true,
    MultiBar6=true, MultiBar6Button=true,
    MultiBar7=true, MultiBar7Button=true,
    PetActionBar=true, PetActionBarFrame=true, PetActionButton=true,
    StanceBar=true, StanceBarFrame=true, StanceButton=true,
    BonusActionBarFrame=true, BonusActionButton=true,
    MultiCastActionBarFrame=true, MultiCastActionButton=true,
    PossessBarFrame=true, PossessButton=true,
    OverrideActionBar=true, OverrideActionBarButton=true,
    ExtraActionBarFrame=true, ExtraActionButton=true,
}

-- A cooldown or another child can be under the cursor instead of the button.
local function onActionBar(frame)
    local target = frame
    while frame do
        local name = frame.GetName and frame:GetName()
        -- Older clients may parent unrelated controls to MainMenuBar.
        if not restricted(name) and name and (actionFrames[name]
            or actionFrames[name:match("^(.*Button)%d+$")]
            or (frame == target and name == "MainMenuBar")) then
            return true
        end
        -- Custom bars can use anonymous secure action buttons.
        if frame.GetAttribute then
            local kind = frame:GetAttribute("type")
            if not restricted(kind) and kind == "action" then return true end
        end
        frame = frame.GetParent and frame:GetParent()
    end
    return false
end

local function actionBarContext(tip)
    local owner = tip.GetOwner and tip:GetOwner()
    if onActionBar(owner) then return true end
    local foci = GetMouseFoci and GetMouseFoci()
    local focus = foci and foci[1] or GetMouseFocus and GetMouseFocus()
    return focus ~= owner and onActionBar(focus)
end

local function annotate(tip, data)
    if tip ~= GameTooltip and tip ~= ItemRefTooltip then return end
    local id = getID(tip, data)
    if not id or marked[tip] == id then return end
    local db = WTF.snapshot
    if not db or not db.uses then return end
    local n = WTF.useCount(db,id)
    if not useLines[n] then
        useLines[n] = "WhatsThisFor: " .. n .. (n == 1 and " use" or " uses")
    end
    tip:AddLine(useLines[n], 1,.82,0)
    marked[tip] = id
    if tip == GameTooltip and n > 0 then
        if shortcutLine == nil then updateHint() end
        if shortcutLine and not actionBarContext(tip) then tip:AddLine(shortcutLine, .78,.78,.78) end
    end
end

-- Some tooltip contexts restrict access to item data. Skip those tooltips.
local function onItem(tip, data) pcall(annotate, tip, data) end
local modern = TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
    and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
for _, tip in ipairs({GameTooltip, ItemRefTooltip}) do
    tip:HookScript("OnTooltipCleared", clear)
    if not modern then tip:HookScript("OnTooltipSetItem", onItem) end
end
if modern then TooltipDataProcessor.AddTooltipPostCall(modern, onItem) end

function WhatsThisFor_LookupHoveredItem()
    if not GameTooltip:IsShown() then return end
    if SettingsPanel and SettingsPanel:IsShown() then return end
    if GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus() then return end
    if GetCurrentKeyboardFocus and GetCurrentKeyboardFocus() then return end
    local ok, text = pcall(function()
        if actionBarContext(GameTooltip) then return end
        local id = getID(GameTooltip)
        local db = WTF.snapshot
        if id and db and db.uses and WTF.useCount(db,id) > 0 then return tostring(id) end
    end)
    if ok and text then WTF.lookup(text) end
end

local keys = CreateFrame("Frame")
keys:RegisterEvent("PLAYER_LOGIN")
keys:RegisterEvent("UPDATE_BINDINGS")
keys:RegisterEvent("MODIFIER_STATE_CHANGED")
keys:SetScript("OnEvent", function(_, event, key, down)
    if event ~= "MODIFIER_STATE_CHANGED" then
        if GetBindingKey("WHATSTHISFOR_LOOKUP") then settings().leftAlt = false end
        updateHint()
        WTF.refreshShortcut()
        return
    end
    if key ~= "LALT" or down ~= 1 or IsControlKeyDown() or IsShiftKeyDown() then return end
    local label, native = WTF.shortcut()
    if label and not native then WhatsThisFor_LookupHoveredItem() end
end)
