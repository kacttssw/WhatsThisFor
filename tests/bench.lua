-- Offline Lua 5.1 benchmark with stubbed tooltip and mouse focus APIs.
local addon, callback, clear = {}
SlashCmdList = {}
local bagFrame = {GetName=function() return "ContainerFrame1" end}
local bagItem = {
    GetName=function() return "ContainerFrame1Item1" end,
    GetParent=function() return bagFrame end,
    GetAttribute=function() end,
}
function GetMouseFoci() return {bagItem} end
GameTooltip = {
    HookScript=function(_,_,fn) clear=fn end,
    AddLine=function() end,
    GetOwner=function() return bagItem end,
}
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(_,fn) callback=fn end}
function GetBindingKey() end
function GetCurrentBindingSet() return 1 end
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
local function memory()
    collectgarbage("collect")
    return collectgarbage("count")
end
local function time(n,fn)
    local start=os.clock()
    for i=1,n do fn(i) end
    return (os.clock()-start)*1000/n
end
local base=memory()
local loadTime=time(1,function()
    for _,name in ipairs({"Data/Snapshot","Data/ForeverDBProvider","Data/ItemIndex","Core","Tooltips"}) do
        assert(loadfile("WhatsThisFor/"..name..".lua"))("WhatsThisFor",addon)
    end
end)
local db=addon.snapshot
local loaded=memory()
local data={id=2589}
local function hover(i)
    clear(GameTooltip)
    data.id=i%2==0 and 123456789 or 2589
    callback(GameTooltip,data)
end
local first=time(1,hover)
local hovered=memory()
local repeated=time(200000,hover)
local function query(s) return function() return addon.search(db,s) end end
local cold=time(1,query("linen"))
local normal=time(100,query("linen"))
local broad=time(30,query("a"))
local searched=memory()
local idx=db.stats or addon.index(db)
local function entry(id)
    if addon.details then return addon.details(db,id) end
    return idx.items[id]
end
local function sweep()
    local total,largest,count=0,0,0
    for id in pairs(db.uses or idx.items) do
        local e=entry(id)
        local n=#e.recipes+#e.quests
        total=total+n
        count=count+1
        largest=math.max(n,largest)
    end
    assert(count==idx.total and total==idx.recipes+idx.quests)
    return largest
end
local max=sweep()
local after=memory()
for i=1,3 do sweep() end
print(_VERSION, jit and jit.version or "")
print(string.format("load %.3f ms / %.0f KiB; first hover %.3f ms / %.0f KiB total; warm %.3f us",loadTime,loaded-base,first,hovered-base,repeated*1000))
print(string.format("search cold %.3f ms, linen %.3f ms, a %.3f ms; %.0f KiB total",cold,normal,broad,searched-base))
print(string.format("max %d rows; sweep %.0f KiB total; delta after three more sweeps %.1f KiB",max,after-base,memory()-after))
