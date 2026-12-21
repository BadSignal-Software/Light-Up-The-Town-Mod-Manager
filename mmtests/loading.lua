-- Run from the repository root with Lua 5.3+. No game, Steam or save files.
local root="./modmanager/scripts/"
package.path=root.."?.lua;"..package.path
local now,files,timers,keys,delays,queue=0,{},{},{},{},{}
local accesses,created,pauses,retired=0,0,0,0
local live,objects=true,{}
local function room(session,phase,stage,stamp)
    files.beat=session.."\t"..stamp
    files.status=session.."\t"..phase.."\thost\t123456"
    files.live=session.."\t"..stage.."\tworld"
end
room("100-1","loading","opened",0) -- a dead session on disk at startup
os.clock=function() return now end
io.open=function(path)
    local field=path:match("LUTTNet/room%.(%w+)$")
    if not field or not files[field] then return end
    return {read=function() return files[field] end,close=function() end}
end
function LoopAsync(ms,fn) timers[ms]=fn end
function ExecuteWithDelay(ms,fn) delays[#delays+1]=fn end
function ExecuteInGameThread(fn) queue[#queue+1]=fn end
function RegisterKeyBind(k,fn) keys[k]=fn end
local function flush()
    while #queue>0 do table.remove(queue,1)() end
end
local function noop() end
local function obj(name,kind)
    local o={name=name,Font={},SetRenderOpacity=noop,SetVisibility=noop}
    objects[name]=o
    function o:IsValid()
        if self.old then retired=retired+1;error("expired wrapper") end
        return true
    end
    function o:GetFullName() return "Widget "..name end
    function o:GetClass() return self end
    function o:GetFName() return {ToString=function() return kind end} end
    function o:IsA(c) return c=="/Script/UMG."..kind or (kind=="CanvasPanel" and c=="/Script/UMG.PanelWidget") end
    function o:GetOuter() return self.outer end
    function o:GetParent() return self.outer end
    function o:GetVisibility() return 0 end
    function o:IsHovered() return false end
    function o:GetChildrenCount() return self.child and 1 or 0 end
    function o:GetChildAt() return self.child end
    function o:AddChild(b)
        b.outer=self
        return setmetatable({},{__index=function() return noop end})
    end
    return o
end
local host
local function title(id)
    host=obj("host"..id,"W_MainMenu_C")
    local root=obj("root"..id,"CanvasPanel")
    local ref=obj("new"..id,"UserWidget")
    local label=obj("label"..id,"TextBlock")
    function host:IsA(c) return c=="/Script/UMG.UserWidget" end
    function label:GetText() return {ToString=function() return "New Game" end} end
    host.WidgetTree=obj("tree"..id,"WidgetTree")
    host.WidgetTree.RootWidget=root
    ref.WidgetTree=obj("buttontree"..id,"WidgetTree")
    ref.WidgetTree.RootWidget=label
    root.child,ref.outer,ref.child,label.outer=ref,host,label,ref
end
title(1)
function FindAllOf(name)
    if name=="Widget_Pause_C" then pauses=pauses+1;return {} end
    accesses=accesses+1
    return live and {host} or {}
end
function FindFirstOf() return {} end
function StaticFindObject(path)
    accesses=accesses+1
    if path:match("Default__WidgetBlueprintLibrary") then
        return {Create=function()
            created=created+1
            return obj("button"..created,"UserWidget")
        end}
    end
    if path:match("^/Script/") then return path end
    return objects[path]
end
dofile(root.."main.lua")
local function tick(dt)
    now=now+dt
    for _,fn in pairs(timers) do fn() end
    flush()
end
tick(1)
assert(created==1 and #delays==0,"menu creation must not leave delayed callbacks")
assert(not keys[0x7A],"F11 belongs to the game")
local start=accesses
local count=pauses
-- Queue work on the old screen. The helper changes phase before it executes.
for _,fn in pairs(timers) do fn() end
for _,fn in pairs(keys) do fn() end
for _,fn in ipairs(delays) do fn() end
room("200-2","loading","opened",1)
now=now+0.5
flush()
for i=1,40 do
    if i%2==0 then room("200-2","loading","opened",i) end
    tick(1)
end
assert(accesses==start and pauses==count,"touched widgets during load")
room("200-2","idle","menu",41)
tick(1)
assert(created==1 and accesses>start,"cancel duplicated the title button")
room("200-2","solo","opened",42)
start=accesses
count=pauses
tick(1)
assert(accesses==start and pauses==count,"solo start touched the old title")
files.live="" -- helper is rewriting its live state
tick(1)
assert(accesses==start and pauses==count,"partial read resumed widget polling")
for _,o in pairs(objects) do o.old=true end
objects,live={},false
start=accesses
room("200-2","playing","play",43)
tick(1)
assert(accesses==start and pauses>count and retired==0,"title polled in gameplay")
live=true
title(2)
room("200-2","idle","menu",44)
tick(1)
assert(created==2 and retired==0,"did not bind to fresh title")
room("200-2","loading","opened",45)
tick(1)
start=accesses
tick(26)
assert(accesses>start and created==2,"dead helper left title disabled")
-- A start between the fast hover timer and slower title callback must
-- invalidate the cached menu state immediately.
room("300-1","loading","opened",1)
start=accesses
timers[1000]()
flush()
assert(accesses==start,"title timer used a cached pre-load state")
print("PASS queued callbacks, stalled load, cancel, solo, play, fresh title and timeout")
