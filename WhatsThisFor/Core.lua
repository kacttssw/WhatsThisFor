local _, WTF = ...
local frame, scroll, content, input, altButton, shortcutText

function WTF.refreshShortcut()
    if not altButton then return end
    local label, native = WTF.shortcut()
    if native then
        altButton:Hide()
        shortcutText:SetText("Shortcut: " .. label .. "   •   Keybindings > AddOns > WhatsThisFor")
    else
        shortcutText:SetText("Shortcut: " .. (label or "None") .. "   •   Keybindings > AddOns")
        altButton:SetText(label and "Disable Left Alt" or "Enable Left Alt")
        altButton:Show()
    end
end
local WIDTH, VIEW = 446, 310
local PAGE = 24
local view, back, render
local rows, currentID, itemIcon = {}, nil, nil
local used, height = 0, 0
local function headerIcon(id)
    local info = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not info then return false end
    local ok, _, _, _, _, icon = pcall(info, id)
    if not ok or not icon then return false end
    itemIcon.texture:SetTexture(icon)
    itemIcon:Show()
    return true
end

local function addRow(text, style, detail)
    used = used + 1
    local row = rows[used]
    if not row then
        row = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        row:SetJustifyH("LEFT")
        row:SetJustifyV("TOP")
        row:SetWordWrap(true)
        rows[used] = row
    end
    local title, heading = style=="title", style=="heading"
    local icon = title and currentID and headerIcon(currentID)
    local left = detail and (detail.action and 4 or 43) or (icon and 34 or 0)
    if heading then height = height + 9 end
    row:ClearAllPoints()
    row:SetFontObject(title and GameFontNormalLarge or (heading and GameFontNormal or GameFontHighlight))
    row:SetWidth(detail and (294-left) or WIDTH-left)
    if title or heading then row:SetTextColor(1,.82,0)
    elseif style=="muted" then row:SetTextColor(.76,.76,.76)
    else row:SetTextColor(1,1,1) end
    row:SetText(text)
    row:Show()
    local line = math.max(14, math.ceil(row:GetStringHeight()))
    local size = math.max(title and 28 or 20, line+6)
    row:SetPoint("TOPLEFT",content,"TOPLEFT",left,-height-math.floor((size-line)/2))
    WTF.bindRow(content,row,detail,height,size,WIDTH)
    height = height + size
end

local function results(db)
    local list = view.matches
    if #list == 0 then
        addRow("No matching items", "title")
        addRow("Try part of the English name, an item link or an ID.", "muted")
        return
    end
    local first = view.first
    local last = math.min(first + PAGE - 1, #list)
    addRow("Matches " .. first .. "-" .. last .. " of " .. #list, "title")
    local function page(start)
        view.first = start
        render(view)
    end
    if first > 1 then
        addRow("< Previous page", "heading", {note="", action=function() page(first-PAGE) end})
    end
    for i=first,last do
        local match = list[i]
        local n = WTF.useCount(db,match)
        local note = "#" .. match .. "  •  " .. n .. (n==1 and " use" or " uses")
        addRow(WTF.itemName(db,match), nil, {note=note, resultID=match, action=function()
            view.offset = scroll:GetVerticalScroll()
            render({text=view.text, id=match, previous=view})
        end})
    end
    if last < #list then
        addRow("Next page >", "heading", {note="", action=function() page(last+1) end})
    end
end

local function populate()
    local db, err = WTF.open()
    if not db then addRow(err) return end
    currentID = nil
    local index = db.stats
    if view.credits then
        addRow("Credits and license  •  WhatsThisFor by Kacttus Software", "title")
        addRow("Copyright (C) 2026 WhatsThisFor contributors")
        addRow("You may redistribute and modify this addon under GNU GPL version 3. No warranty. See LICENSE.txt and COPYING.txt in the addon folder.")
        addRow("Data from ForeverDB.net (https://foreverdb.net)", "heading")
        addRow("Copyright (C) 2026 ForeverDB.net. Modified data from version " .. db.version .. ". See ForeverDB-LICENSE.txt for the additional attribution term and NOTICE.txt for sources.")
        addRow("Classic and community data from CMaNGOS and QuestieDB (GPLv3). World of Warcraft belongs to Blizzard Entertainment.")
        addRow("Database", "heading")
        addRow(string.format("%d items • %d recipe uses • %d quest uses",
            index.total, index.recipes, index.quests))
        return
    end
    if view.matches then return results(db) end
    local id = view.id
    if not id or id == 0 then
        addRow("Look up an item", "title")
        addRow("Enter an item name, link or ID and press Enter, or drag an item here.")
        addRow("Partial names work too. Try searching for Linen.", "muted")
        addRow("Set your shortcut in Keybindings > AddOns > WhatsThisFor.", "muted")
        return
    end
    currentID = id
    addRow(WTF.itemName(db,id), "title")
    local entry = WTF.details(db,id)
    if not entry then
        addRow("No known recipes or quests use this item.", "muted")
        return
    end
    local nr, nq = #entry.recipes, #entry.quests
    local first = view.start or 1
    local last = math.min(first+PAGE-1,nr+nq)
    local function page(start)
        view.start = start
        render(view)
    end
    if first>1 then
        addRow("< Previous page","heading",{note=first.."-"..last.." of "..(nr+nq),
            action=function() page(first-PAGE) end})
    end
    if first<=nr or nr==0 and first==1 then addRow("Recipes ("..nr..")","heading") end
    for i=first,math.min(last,nr) do
        local r = entry.recipes[i]
        local product = r.name or (r.product and WTF.itemName(db,r.product)) or "No product listed"
        addRow(product, nil, {recipe=r, db=db, title=product, skill=r.profession, item=id,
            count=r.count, note=r.profession .. " " .. (r.level or "?")})
    end
    if last>nr or nq==0 and last==nr then addRow("Quests ("..nq..")","heading") end
    for i=math.max(1,first-nr),last-nr do
        local q = entry.quests[i]
        local flags = q.flags
        local tag = (flags:find("p") and " • repeatable" or "") ..
            (flags:find("u") and " • unavailable" or "")
        local info = db.quest[q.id] or {}
        local title = WTF.questName(db,q.id)
        addRow(title .. (tag ~= "" and "|cffaaaaaa" .. tag .. "|r" or ""), nil,
            {quest=q, db=db, title=title, item=id, count=q.count,
             note=info.level and ("Level " .. info.level) or ""})
    end
    if last<nr+nq then
        addRow("Next page >", "heading", {note=first.."-"..last.." of "..(nr+nq),
            action=function() page(last+1) end})
    end
end

render = function(nextView, offset)
    view = nextView
    input:ClearFocus()
    if view.previous then back:Show() else back:Hide() end
    input:SetWidth(view.previous and 287 or 363)
    input:SetText(view.text)
    local oldUsed = used
    used, height = 0, 0
    itemIcon:Hide()
    populate()
    for i = used + 1, oldUsed do
        rows[i]:Hide()
        WTF.bindRow(content,rows[i],nil)
    end
    content:SetHeight(math.max(VIEW, height))
    scroll:UpdateScrollChildRect()
    scroll:SetVerticalScroll(math.min(offset or 0, scroll:GetVerticalScrollRange()))
end

local function show(text)
    text = text:match("^%s*(.-)%s*$"):gsub("%s+", " ")
    if text:lower() == "credits" then
        if view and view.credits then return end
        return render({text="",credits=true, origin=view, offset=scroll:GetVerticalScroll() or 0})
    end
    local id = WTF.parse(text)
    if id then return render({text=tostring(id), id=id}) end
    local db = WTF.open()
    if text == "" or not db then return render({text=text}) end
    local list = WTF.search(db,text)
    if #list == 1 then return render({text=text, id=list[1]}) end
    render({text=text, matches=list, first=1})
end

function WTF.refreshName(id)
    if currentID ~= id then return end
    local offset, query = scroll:GetVerticalScroll(), input:GetText()
    local focused = input.HasFocus and input:HasFocus()
    render(view,offset)
    input:SetText(query)
    if focused then input:SetFocus() end
end

local function create()
    frame = CreateFrame("Frame", "WhatsThisForWindow", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(510,440)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetClampedToScreen(true)
    table.insert(UISpecialFrames, "WhatsThisForWindow")
    local title = frame:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    title:SetPoint("TOP",0,-5)
    title:SetText("WhatsThisFor")
    input = CreateFrame("EditBox",nil,frame,"InputBoxTemplate")
    input:SetSize(363,28)
    input:SetPoint("TOPLEFT",25,-36)
    local credits = CreateFrame("Button",nil,frame,"UIPanelButtonTemplate")
    credits:SetSize(96,24)
    credits:SetPoint("TOPRIGHT",-17,-38)
    credits:SetText("Credits")
    credits:SetScript("OnClick",function()
        if view.credits then render(view.origin or {text=""},view.offset)
        else show("credits") end
    end)
    back = CreateFrame("Button",nil,frame,"UIPanelButtonTemplate")
    back:SetSize(68,24)
    back:SetPoint("RIGHT",credits,"LEFT",-7,0)
    back:SetText("Back")
    back:SetScript("OnClick",function()
        if view.previous then render(view.previous,view.previous.offset) end
    end)
    input:SetAutoFocus(false)
    input:SetScript("OnEnterPressed",function(self) self:ClearFocus() show(self:GetText()) end)
    input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    local function drop()
        local kind, id = GetCursorInfo()
        if kind == "item" and id then
            ClearCursor()
            input:ClearFocus()
            show(tostring(id))
        end
    end
    input:SetScript("OnReceiveDrag",drop)
    input:HookScript("OnMouseDown",drop)
    frame:SetScript("OnReceiveDrag",drop)
    scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 20, -80)
    scroll:SetSize(WIDTH, VIEW)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH, VIEW)
    itemIcon = CreateFrame("Frame",nil,content)
    itemIcon:SetSize(26,26)
    itemIcon:SetPoint("TOPLEFT",content,"TOPLEFT",0,-1)
    itemIcon.texture = itemIcon:CreateTexture(nil,"ARTWORK")
    itemIcon.texture:SetAllPoints(itemIcon)
    itemIcon.texture:SetTexCoord(.065,.935,.065,.935)
    itemIcon:EnableMouse(true)
    itemIcon:SetScript("OnEnter",function(self) WTF.showItemTooltip(self,currentID) end)
    local function dismiss(self)
        if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end
    itemIcon:SetScript("OnLeave",dismiss)
    itemIcon:SetScript("OnHide",dismiss)
    itemIcon:SetScript("OnReceiveDrag",drop)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local offset = self:GetVerticalScroll() - delta * 48
        self:SetVerticalScroll(math.max(0, math.min(offset, self:GetVerticalScrollRange())))
    end)
    scroll:SetScript("OnReceiveDrag", drop)
    shortcutText = frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    shortcutText:SetPoint("BOTTOMLEFT", 20, 19)
    altButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    altButton:SetSize(140, 24)
    altButton:SetPoint("BOTTOMRIGHT", -18, 13)
    altButton:SetScript("OnClick", WTF.toggleAlt)
end

SLASH_WHATSTHISFOR1 = "/wtf"
SLASH_WHATSTHISFOR2 = "/whatsthisfor"
function WTF.lookup(text)
    if not frame then create() end
    frame:Show()
    WTF.refreshShortcut()
    input:ClearFocus()
    show(text or "")
end
SlashCmdList.WHATSTHISFOR = WTF.lookup
