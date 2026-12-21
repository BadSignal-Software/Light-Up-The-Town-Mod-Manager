-- Exercise stale and fresh pause paths without touching a real menu.
local file=assert(io.open("modmanager/scripts/mm_ui.lua"))
local src=file:read("*a")
file:close()
local untilEntry=assert(src:find("local function entryWidget",1,true))
local S,resolve=assert(load(src:sub(1,untilEntry-1)..[[
    C={PAUSE_HOST_CLASS="Widget_Pause_C"}
    return S,resolve
]]))()
local lookups=0
function StaticFindObject() lookups=lookups+1; error("unsafe pause lookup") end
local function widget(name)
    return {IsValid=function() return true end,IsActivated=function() return true end,
        GetVisibility=function() return 0 end,GetFullName=function() return "Widget "..name end}
end
local path="/Engine/Transient.GameEngine:GameInstance_LUTT_C.Widget_Pause_C_42"
local host,ref,mine=widget(path),widget(path..".Options"),widget("Injected_1")
local live={Widget_Pause_C={host},Button_C={ref,mine}}
function FindAllOf(name) return live[name] end
S.pauseHostPath,S.pauseRefPath,S.pauseBtnPath=path,path..".Options","Injected_1"
S.pauseTypes={[S.pauseRefPath]="Button_C",[S.pauseBtnPath]="Button_C"}
assert(resolve(path)==host and resolve(S.pauseRefPath)==ref and resolve(S.pauseBtnPath)==mine)
host.IsActivated=function() return false end
assert(not resolve(path) and not resolve(S.pauseBtnPath))
live.Widget_Pause_C={}
assert(not resolve(S.pauseRefPath))
live.Widget_Pause_C={widget(path.."1")}
assert(not resolve(S.pauseBtnPath) and not resolve(path))
assert(lookups==0)
