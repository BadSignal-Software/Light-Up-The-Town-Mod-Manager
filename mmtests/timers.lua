local timers,counts={},{}
function LoopAsync() error("unexpected background poll") end
function ExecuteInGameThread() error("timer queued a second callback") end
function LoopInGameThreadWithDelay(ms,fn)
    assert(not timers[ms])
    timers[ms]=fn
    return ms
end
local function count(name)
    return function() counts[name]=(counts[name] or 0)+1 end
end
package.loaded.mm_config={POLL_MS=1000,KEY_TOGGLE="F10"}
package.loaded.mm_manifest={}
package.loaded.mm_ui={init=function() end,setMenuMode=function() end,
    ensureButton=count("title"),ensurePause=count("pause"),hoverTick=count("hover")}
function RegisterKeyBind() end
io.open=function() end
dofile("modmanager/scripts/main.lua")
for i=1,1000 do assert(timers[60]()==false) end
assert(timers[400]()==false and timers[1000]()==false)
assert(counts.hover==1000 and counts.pause==1 and counts.title==1)
