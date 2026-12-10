local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Nodes = require(ReplicatedStorage.Nodes)
local loadedCutcenes = {}

return function(context, cutsceneId: string, hideGui: boolean?)
    -- Studio Only - Download cutscene first
    if RunService:IsStudio() and not loadedCutcenes[cutsceneId] then
        Nodes.CLIENT_MESSAGE:FireClient(context.Executor, "Downloading cutscene...", 3)
        Nodes.HAS_CUTSCENE:InvokeSelf(cutsceneId)
        Nodes.CLIENT_SUCCESS:FireClient(context.Executor, "Cutscene downloaded!", 3)

        task.wait(1)
        loadedCutcenes[cutsceneId] = true
    end

    Nodes.QUEUE_CUTSCENE:FireSelf(context.Executor, cutsceneId, {
        HideGui = hideGui
    })
    return "success"
end
