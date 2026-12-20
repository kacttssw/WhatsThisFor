local addon = {}
SlashCmdList = {}
for _, name in ipairs({"Data/ForeverDBProvider", "Data/ItemIndex", "Core"}) do
    assert(loadfile("WhatsThisFor/"..name..".lua"))("WhatsThisFor",addon)
end
assert(SlashCmdList.WHATSTHISFOR)
assert(not addon.open())
assert(addon.parse("|Hitem:2589:0|h[Linen Cloth]|h") == 2589)
assert(addon.parse(" 2318 ") == 2318 and not addon.parse("abc"))
addon.snapshot = {uses={[2318]={2149},[2320]={2149},[3550]={-519},[3551]={-519},[3552]={-519}},nameOrder={2318},stats={total=5},item={[2318]={"Light Leather"}},quest={[519]={"Test"}},
    recipe={[2149]={m=2302,re={[2318]=2,[2320]=1},s=165,l=1}},
    qx={[519]={[10]={3550,3551,3552},[18]=999}},qflag={[519]="p"}}
local db = assert(addon.open())
local idx = addon.details(db,2318)
assert(idx == addon.details(db,2318) and idx.recipes[1].count==2)
assert(addon.details(db,3551).quests[1].flags=="p")
assert(not addon.details(db,2302) and not addon.details(db,999))
print("OK - provider, parsing, cache, recipes, quests, exclusions")
assert(loadfile("WhatsThisFor/Data/Snapshot.lua"))("WhatsThisFor",addon)
local data = assert(addon.open())
local live = data.stats
local linen = addon.details(data,2589)
print(data.version,live.total,live.recipes,live.quests,addon.itemName(data,2589),#linen.recipes,#linen.quests)
for _,q in ipairs(linen.quests) do print(q.id,addon.questName(data,q.id),q.count) end
for _,r in ipairs(linen.recipes) do print(r.id,r.name,r.count) end
assert(data.recipe[2149].re[2318]==2)
assert(data.qx[1644].counts[2589]==10)

-- Exercise the slash command and layout independently of the WoW renderer.
UISpecialFrames = {}
local scroll, input, credits, back, icon
local methods = {}
for name in ("SetFrameStrata SetMovable EnableMouse RegisterForDrag SetClampedToScreen SetAutoFocus HookScript EnableMouseWheel SetWidth SetJustifyH SetJustifyV SetWordWrap ClearAllPoints SetTextColor UpdateScrollChildRect ClearFocus"):gmatch("%S+") do
    methods[name] = function() end
end
function CreateFrame(kind,name,parent)
    local f = setmetatable({scripts={},children={},name=name,parent=parent}, {__index=methods})
    if kind=="ScrollFrame" then scroll=f elseif kind=="EditBox" then input=f end
    if kind=="Button" then
        if not credits then credits=f elseif not back then back=f end
    end
    return f
end
function methods:CreateFontString()
    local row=CreateFrame("FontString")
    table.insert(self.children,row)
    return row
end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:SetPoint(anchor,_,_,x,y) self.anchor,self.x,self.y=anchor,x,y end
function methods:SetSize(w,h) self.w,self.h=w,h end
function methods:SetWidth(w) self.w=w end
function methods:SetFontObject(font) self.font=font end
function methods:CreateTexture()
    if self.w==26 and self.h==26 then icon=self end
    self.texture=CreateFrame("Texture")
    return self.texture
end
function methods:SetTexture(icon) self.icon=icon end
function methods:SetColorTexture() end
function methods:SetTexCoord() end
function methods:GetText() return self.text end
function methods:SetHeight(h) self.h=h end
function methods:SetScrollChild(c) self.child=c end
function methods:SetVerticalScroll(y) self.offset=y end
function methods:GetVerticalScroll() return self.offset end
function methods:GetVerticalScrollRange() return self.child.h-self.h end
function methods:SetText(t) self.text=t end
function methods:GetStringHeight() return self.w and self.text and 14*math.ceil(#self.text*7/self.w) or 14 end
function methods:Show()
    self.visible=true
    if self.detail then
        for _,row in ipairs(self.parent.children) do
            if row.y and row.y<=self.y and row.y>self.y-self.h then row.hit=self break end
        end
    end
end
function methods:Hide()
    local visible=self.visible
    self.visible=false
    if visible and self.scripts.OnHide then self.scripts.OnHide(self) end
end
local keys, itemEvents
function methods:RegisterEvent(name)
    if name=="MODIFIER_STATE_CHANGED" then keys=self end
    if name=="GET_ITEM_INFO_RECEIVED" then itemEvents=self end
end
function methods:SetAllPoints(row) row.hit=self end
function methods:GetName() return self.name end
function methods:GetParent() return self.parent end
function methods:GetAttribute(key) return self.attributes and self.attributes[key] end
function methods:IsOwned(owner) return self.owner==owner end
function methods:GetOwner() return self.owner end
function methods:SetOwner(owner) self.owner=owner self.lines={} end
function methods:IsShown() return self.visible end
function methods:GetItem() return "Linen Cloth",self.link end
function methods:AddLine(line) table.insert(self.lines,line) end
function methods:HookScript(k,v) self.scripts[k]=v end
function IsControlKeyDown() return false end
function IsShiftKeyDown() return false end
local binding, bindingSet = nil, 1
function GetCurrentBindingSet() return bindingSet end
function GetBindingKey(action)
    assert(action=="WHATSTHISFOR_LOOKUP")
    return binding
end
function GetBindingText(key) return key end
GameTooltip=CreateFrame("GameTooltip")
local tip=GameTooltip
tip.lines={}
ItemRefTooltip=CreateFrame("GameTooltip")
ItemRefTooltip.lines={}
assert(loadfile("WhatsThisFor/Tooltips.lua"))("WhatsThisFor",addon)
function GetItemInfoInstant(id)
    if id==2589 then return id,nil,nil,nil,1400 end
end
SlashCmdList.WHATSTHISFOR("2589")
local rows=scroll.child.children
assert(#rows==22 and rows[1].x==34 and rows[1].text=="Linen Cloth")
assert(icon.visible and icon.texture.icon==1400)
assert(rows[2].text=="Recipes (14)" and rows[17].text=="Quests (5)")
assert(rows[3].hit.amount.text=="2x" and rows[3].hit.note.text=="Blacksmithing 15")
assert(rows[18].hit.note.text=="Level 12" and rows[18].hit.amount.text=="?x")
local original=linen.recipes[1].name
linen.recipes[1].name=string.rep("Long name ",10)
addon.lookup("2589")
assert(rows[3].hit.h>20 and rows[4].hit.y<=rows[3].hit.y-rows[3].hit.h)
linen.recipes[1].name=original
addon.lookup("2589")
for id in pairs(data.uses) do
    local entry=addon.details(data,id)
    for i=2,#entry.quests do
        local a,b=entry.quests[i-1].id,entry.quests[i].id
        local x,y=data.quest[a].level or math.huge,data.quest[b].level or math.huge
        assert(x<y or (x==y and a<b))
    end
    for i=2,#entry.recipes do
        local a,b=entry.recipes[i-1],entry.recipes[i]
        assert(a.profession<b.profession or
            (a.profession==b.profession and (a.level or math.huge)<=(b.level or math.huge)))
    end
end
for i=2,22 do assert(rows[i].visible and rows[i].y<rows[i-1].y) end
scroll.scripts.OnMouseWheel(scroll,-100)
assert(scroll.offset>0 and -rows[22].y+14<=scroll.offset+scroll.h)
local offset=scroll.offset
credits.scripts.OnClick()
assert(rows[1].text:find("Credits and license") and rows[1].text:find("WhatsThisFor by Kacttus Software"))
credits.scripts.OnClick()
assert(input.text=="2589" and rows[1].text=="Linen Cloth" and scroll.offset==offset)
addon.lookup("")
credits.scripts.OnClick()
credits.scripts.OnClick()
assert(rows[1].text=="Look up an item")
print("OK - credits toggle, restored scroll, quests by level")
SlashCmdList.WHATSTHISFOR("99999999")
assert(not icon.visible and rows[1].x==0)
assert(scroll.offset==0 and not rows[3].visible and not rows[22].visible)
function GetCursorInfo() return "item",2589 end
function ClearCursor() end
input.scripts.OnReceiveDrag()
assert(rows[22].visible and input.text=="2589" and scroll.offset==0)
print("OK - 22 rows, scroll, reset, item drop")
rows[3].hit.scripts.OnEnter(rows[3].hit)
assert(rows[3].hit.glow.visible)
assert(tip.text==linen.recipes[1].name and table.concat(tip.lines," "):find("Linen Cloth"))
rows[3].hit.scripts.OnLeave(rows[3].hit)
assert(not tip.visible and not rows[3].hit.glow.visible)
C_Map={GetMapInfo=function(id) if id==1453 then return {name="Stormwind City"} end end}
rows[18].hit.scripts.OnEnter(rows[18].hit)
assert(tip.lines[2]=="Tanis Alderwood" and tip.lines[3]=="Required items")
rows[19].hit.scripts.OnEnter(rows[19].hit)
assert(tip.text=="The Tome of Divinity" and tip.lines[5]=="10x  Linen Cloth")
assert(tip.lines[2]=="Stephanie Turner" and tip.lines[3]=="Stormwind City")
rows[21].hit.scripts.OnEnter(rows[21].hit)
assert(tip.lines[2]=="Jennea Cannon" and tip.lines[3]=="Stormwind City")
assert(not table.concat(tip.lines," "):find("Wynne Larson"))
print("OK - profession and skill ordering, NPCs, zones, missing map")
SlashCmdList.WHATSTHISFOR("99999999")
assert(not rows[18].hit.visible and not tip.visible)
tip.link="item:2589:0"
tip.lines={}
tip.scripts.OnTooltipSetItem(tip)
tip.scripts.OnTooltipSetItem(tip)
assert(tip.lines[1]=="WhatsThisFor: 19 uses" and #tip.lines==2)
tip:Show()
keys.scripts.OnEvent(keys,"MODIFIER_STATE_CHANGED","LALT",1)
assert(input.text=="2589" and rows[22].visible)

local mainMenu = CreateFrame("Frame","MainMenuBar")
local bag = CreateFrame("Button","ContainerFrame1Item1",mainMenu)
local actionButton = CreateFrame("Button","ActionButton1")
local cooldown = CreateFrame("Frame",nil,actionButton)
local function legacyItem(itemTip)
    itemTip.scripts.OnTooltipSetItem(itemTip)
end
local function leftAlt()
    keys.scripts.OnEvent(keys,"MODIFIER_STATE_CHANGED","LALT",1)
end
local function checkHover(owner, onItem, shortcut, hint)
    SlashCmdList.WHATSTHISFOR("2318")
    scroll.parent:Hide()
    tip.scripts.OnTooltipCleared(tip)
    tip:SetOwner(owner)
    tip:Show()
    onItem(tip,{id=2589})
    onItem(tip,{id=2589})
    assert(tip.lines[1]=="WhatsThisFor: 19 uses")
    assert(tip.lines[2]==hint and #tip.lines==(hint and 2 or 1), "Unexpected action bar shortcut hint")
    shortcut()
    if hint then
        assert(scroll.parent.visible and input.text=="2589", "Item shortcut did not open")
    else
        assert(not scroll.parent.visible and input.text=="2318", "Action bar shortcut opened the window")
    end
end
checkHover(actionButton,legacyItem,leftAlt,nil)
GetMouseFocus=function() return cooldown end
checkHover(bag,legacyItem,leftAlt,nil)
GetMouseFocus=function() return bag end
checkHover(bag,legacyItem,leftAlt,"Press Left Alt to view uses")
GetMouseFocus=nil

tip.scripts.OnTooltipCleared(tip)
tip.lines={}
local callback
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(_,fn) callback=fn end}
assert(loadfile("WhatsThisFor/Tooltips.lua"))("WhatsThisFor",addon)
local function checkZeroUses(shortcut)
    SlashCmdList.WHATSTHISFOR("2318")
    scroll.parent:Hide()
    tip.scripts.OnTooltipCleared(tip)
    tip:SetOwner(bag)
    tip.link="item:99999999:0"
    tip:Show()
    callback(tip,{id=99999999})
    assert(tip.lines[1]=="WhatsThisFor: 0 uses" and #tip.lines==1)
    shortcut()
    assert(not scroll.parent.visible and input.text=="2318")
    tip.link="item:2589:0"
end
checkZeroUses(leftAlt)
print("OK - row tooltips, item counts, both tooltip APIs, Left Alt")
local function update(key)
    binding = key
    keys.scripts.OnEvent(keys,"UPDATE_BINDINGS")
    tip.scripts.OnTooltipCleared(tip)
    tip:SetOwner(input)
    tip:Show()
    callback(tip,{id=2589})
end
update("CTRL-G")
assert(tip.lines[2]=="Press CTRL-G to view uses")
SlashCmdList.WHATSTHISFOR("2318")
keys.scripts.OnEvent(keys,"MODIFIER_STATE_CHANGED","LALT",1)
assert(input.text=="2318")
WhatsThisFor_LookupHoveredItem()
assert(input.text=="2589")

local customShortcut = WhatsThisFor_LookupHoveredItem
checkZeroUses(customShortcut)
local customHint = "Press CTRL-G to view uses"
for _,name in ipairs({"ActionButton12","MultiBarBottomLeftButton3","MultiBar7Button8",
    "PetActionButton1","StanceButton1","OverrideActionBarButton1","ExtraActionButton1",
    "BonusActionButton1","MultiCastActionButton1","PossessButton1","MainActionBar",
    "MultiBarRight","PetActionBar","MultiCastActionBarFrame","MainMenuBar"}) do
    checkHover(CreateFrame("Frame",name),callback,customShortcut,nil)
end
local bar = CreateFrame("Frame","MultiBarBottomRight")
local child = CreateFrame("Frame",nil,CreateFrame("Button",nil,bar))
GetMouseFoci=function() return {child} end
checkHover(bag,callback,customShortcut,nil)
local secure = CreateFrame("Button")
secure.attributes={type="action"}
GetMouseFoci=function() return {secure} end
checkHover(bag,callback,customShortcut,nil)
secure.attributes.type="item"
checkHover(bag,callback,customShortcut,customHint)
GetMouseFoci=function() return {bag,child} end
checkHover(bag,callback,customShortcut,customHint)
GetMouseFoci=function() return {} end
GetMouseFocus=function() return child end
checkHover(bag,callback,customShortcut,nil)
GetMouseFoci=nil
GetMouseFocus=function() return bag end
checkHover(bag,callback,customShortcut,customHint)
-- The cursor may move after the tooltip was annotated.
SlashCmdList.WHATSTHISFOR("2318")
scroll.parent:Hide()
tip:Show()
GetMouseFocus=function() return child end
customShortcut()
assert(not scroll.parent.visible and input.text=="2318")
GetMouseFocus=nil
SlashCmdList.WHATSTHISFOR("2589")
assert(scroll.parent.visible and input.text=="2589")
callback(ItemRefTooltip,{id=2589})
assert(#ItemRefTooltip.lines==1 and ItemRefTooltip.lines[1]=="WhatsThisFor: 19 uses")
print("OK - action bars suppress both shortcuts and hints, bag and slash lookups still work")

update(nil)
assert(#tip.lines==1 and not addon.shortcut())
keys.scripts.OnEvent(keys,"PLAYER_LOGIN")
assert(not addon.shortcut() and WhatsThisForSettings.leftAlt==false)
bindingSet=2
update(nil)
assert(addon.shortcut()=="Left Alt")
addon.toggleAlt()
assert(not addon.shortcut() and WhatsThisForCharacterSettings.leftAlt==false)
addon.toggleAlt()
assert(addon.shortcut()=="Left Alt")
bindingSet=1
update(nil)
assert(not addon.shortcut())
SlashCmdList.WHATSTHISFOR("2318")
assert(input.text=="2318")
print("OK - custom key, clear, login, Alt toggle, character settings, slash command")
local function click(row)
    local button = rows[row].hit
    assert(button.visible and button.detail.action)
    button.scripts.OnClick(button)
end
input:SetText("  LiNen   cLOth ")
input.scripts.OnEnterPressed(input)
assert(rows[2].text=="Linen Cloth" and rows[3].text=="Bolt of Linen Cloth")
assert(rows[2].hit.note.text:find("#2589") and rows[2].hit.note.text:find("19 uses"))
function methods:SetItemByID(id) self.itemID=id self:Show() end
rows[2].hit.scripts.OnEnter(rows[2].hit)
assert(tip.itemID==2589)
click(2)
assert(rows[1].text=="Linen Cloth" and back.visible)
icon.scripts.OnEnter(icon)
assert(tip.visible and tip.owner==icon and tip.itemID==2589)
icon.scripts.OnLeave(icon)
assert(not tip.visible)
icon.scripts.OnEnter(icon)
credits.scripts.OnClick()
assert(not tip.visible and not icon.visible)
credits.scripts.OnClick()
back.scripts.OnClick()
assert(input.text=="LiNen cLOth" and rows[3].text=="Bolt of Linen Cloth")
function GetItemInfoInstant(id) return id,nil,nil,nil,1401 end
click(3)
assert(rows[1].text=="Bolt of Linen Cloth")
icon.scripts.OnEnter(icon)
assert(tip.visible and tip.itemID==2996)
tip:SetOwner(input)
icon.scripts.OnLeave(icon)
assert(tip.visible)
print("OK - details icon, tooltip cleanup, item change and ownership")
addon.lookup("copper mace")
assert(rows[1].text=="Copper Mace" and not back.visible)
addon.lookup("Taming Rod")
assert(rows[2].text==rows[3].text and rows[2].hit.note.text~=rows[3].hit.note.text)
addon.lookup("a")
assert(rows[26].text=="Next page >")
click(26)
assert(rows[2].text=="< Previous page")
scroll:SetVerticalScroll(100)
local selected=rows[9].text
click(9)
assert(rows[1].text==selected)
back.scripts.OnClick()
assert(scroll.offset==100 and rows[9].text==selected)
click(2)
assert(rows[1].text:find("Matches 1%-24"))
addon.lookup("xyz[.*%")
assert(rows[1].text=="No matching items" and not rows[3].visible)
addon.lookup("|Hitem:2589:0|h[Linen Cloth]|h")
assert(rows[1].text=="Linen Cloth" and input.text=="2589")
print("OK - search, ranking, duplicates, result hover, selection, credits, paging, back, empty, link")
local names, requests = {}, {}
C_Item = {
    GetItemInfo=function(id) return names[id] end,
    RequestLoadItemDataByID=function(id) requests[id]=(requests[id] or 0)+1 end
}
local function loaded(id,name)
    names[id]=name
    itemEvents.scripts.OnEvent(itemEvents,"GET_ITEM_INFO_RECEIVED",id,name~=nil)
end
local missing=0
for id in pairs(data.uses) do
    if not data.item[id] then
        missing=missing+1
        assert(addon.itemName(data,id)=="Item #"..id)
        assert(requests[id]==1)
        loaded(id,"Cached "..id)
        assert(addon.itemName(data,id)=="Cached "..id)
    end
end
assert(missing>0)
assert(addon.search(data,"cached 2665")[1]==2665)
assert(addon.itemName(data,2589)=="Linen Cloth" and not requests[2589])
addon.lookup("77777771")
assert(rows[1].text=="Item #77777771")
loaded(77777771,"Updated")
assert(rows[1].text=="Updated")
addon.lookup("77777772")
addon.lookup("2589")
loaded(77777772,"Late result")
assert(rows[1].text:find("Linen Cloth"))
addon.lookup("77777773")
loaded(77777773,nil)
assert(rows[1].text=="Item #77777773")
addon.lookup("credits")
assert(rows[1].text:find("Credits") and rows[4].text:find("Data from ForeverDB.net",1,true))
print("OK - credits, cached and delayed names, stale and failed requests, simulated missing names",missing)

-- Native links, unsupported quest links and late item data.
function methods:NumLines() return #self.lines end
function methods:ClearLines() self.lines={} end
function methods:SetHyperlink(link)
    self.lastLink=link
    self:AddLine("Native "..link)
end
local function hover(i)
    local hit=rows[i].hit
    hit.scripts.OnEnter(hit)
end
addon.lookup("linen cloth")
hover(2)
assert(tip.visible and tip.lines[1]=="Native item:2589")
click(2)
icon.scripts.OnEnter(icon)
assert(tip.lines[1]=="Native item:2589")
hover(3)
assert(tip.lines[1]=="Native item:"..linen.recipes[1].product)
assert(table.concat(tip.lines," "):find("Reagents"))
hover(19)
assert(tip.lines[1]=="Native quest:1644:13")
assert(table.concat(tip.lines," "):find("Stephanie Turner"))
C_QuestLog={GetQuestLink=function(id) return "|Hquest:"..id..":13|h[Test]|h" end}
hover(19)
assert(tip.lastLink=="|Hquest:1644:13|h[Test]|h")
local setLink=methods.SetHyperlink
methods.SetHyperlink=function() error("unsupported") end
hover(19)
assert(tip.visible and tip.text=="The Tome of Divinity" and tip.lines[2]=="Stephanie Turner")
methods.SetHyperlink=function() end
hover(19)
assert(tip.lines[3]=="Stormwind City")
local complete
Item={CreateFromItemID=function() return {ContinueOnItemLoad=function(_,fn) complete=fn end} end}
methods.SetItemByID=nil
addon.lookup("linen cloth")
hover(2)
assert(tip.visible and tip.text=="Linen Cloth")
local stale=complete
hover(3)
methods.SetHyperlink=setLink
stale()
assert(tip.text=="Bolt of Linen Cloth" and #tip.lines==0)
complete()
assert(tip.lines[1]=="Native item:2996")
print("OK - native item and quest links, product, fallback and stale callback")

-- Check the generated index against the independent forward tables.
local biggest, max, total = nil,0,0
local expected = {}
local function register(id,ref)
    expected[id]=expected[id] or {}
    expected[id][ref]=true
    total=total+1
end
for spell,r in pairs(data.recipe) do
    for id in pairs(r.re) do register(id,spell) end
end
for quest,q in pairs(data.qx) do
    for _,id in ipairs(q[10]) do register(id,-quest) end
end
for id,refs in pairs(data.uses) do
    if #refs>max then max,biggest=#refs,id end
    assert(#refs==addon.useCount(data,id))
    for _,ref in ipairs(refs) do
        assert(expected[id][ref])
        expected[id][ref]=nil
        total=total-1
    end
end
assert(total==0)
local function readAll(id)
    addon.lookup(tostring(id))
    local seen, count = {},0
    repeat
        local nextPage
        for i,row in ipairs(rows) do
            if row.visible and row.hit and row.hit.visible then
                local d=row.hit.detail
                if d.recipe or d.quest then
                    local ref=d.recipe and d.recipe.id or -d.quest.id
                    assert(not seen[ref])
                    seen[ref]=true
                    count=count+1
                elseif row.text=="Next page >" then nextPage=i end
            end
        end
        if nextPage then click(nextPage) end
    until not nextPage
    assert(count==#data.uses[id] and #rows<=29)
    for _,ref in ipairs(data.uses[id]) do assert(seen[ref]) end
end
readAll(biggest)
local mixed
for id,refs in pairs(data.uses) do
    if #refs>24 and refs[1]>0 and refs[#refs]<0 then mixed=id break end
end
if mixed then readAll(mixed) end
print("OK - reverse index verified, largest item, uses, pooled rows",biggest,max,#rows)
local window=scroll.parent
local function cycle()
    for _,s in ipairs({"2589","linen","a","credits","99999999",tostring(biggest)}) do
        addon.lookup(s)
        window:Hide()
    end
end
cycle()
collectgarbage("collect")
local before, allocated=collectgarbage("count"),#rows
for batch=1,3 do
    for i=1,100 do cycle() end
    collectgarbage("collect")
    assert(#rows==allocated)
    print(batch*600,"simulated open/close cycles, cumulative KiB delta after GC",collectgarbage("count")-before)
end
tip.scripts.OnTooltipCleared(tip)
tip.lines={"another addon"}
function issecretvalue(x) return x==999123 end
callback(tip,{id=999123})
assert(#tip.lines==1)
callback(tip,{id=2589})
callback(tip,{id=2589})
assert(tip.lines[1]=="another addon" and tip.lines[2]=="WhatsThisFor: 19 uses" and #tip.lines==2)
local t=0
function GetTime() return t end
addon.itemName(data,77771999)
addon.itemName(data,77771999)
assert(requests[77771999]==1)
t=16
addon.itemName(data,77771999)
assert(requests[77771999]==2)
print("OK - shared tooltip, restricted data and timeout recovery")
