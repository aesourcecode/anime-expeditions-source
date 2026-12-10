local Run = {}
local Actor = script.Parent
local Mod
local ReturnEvent = script.Parent.Return

Actor:BindToMessage("SetModule", function(module)
    Mod = require(module)
end)
Actor:BindToMessageParallel("Perform", function(functionName: string, id, ...)
    local res = Mod[functionName](...)
    task.synchronize()
    ReturnEvent:Fire(id, res)
end)

script.Parent.Finish:Fire()

return Run
