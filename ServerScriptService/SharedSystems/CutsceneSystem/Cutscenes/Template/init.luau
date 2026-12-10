local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes)
local CutsceneUtil = require(ReplicatedStorage.Shared.CutsceneUtil)

local SceneSpace = script.SceneSpace
return function(effect: Nodes.SchemaEffect)
    local sceneJunk = Instance.new("Folder", SceneSpace)
    effect:Add(sceneJunk)

    SceneSpace.Parent = workspace
    effect:Add(function()
        CutsceneUtil.FreeCamera()
        SceneSpace.Parent = script -- remove from workspace on cleanup
    end)

    effect:Add(task.spawn(function()
        while task.wait(0.1) do
            print("RUNNING")
        end
    end))

    -- TODO: You should add a black screen fade to play while the cutscene is loading
    local tracks = CutsceneUtil.AwaitCutsceneAnimationTracks(SceneSpace)
    -- TODO: You should unfade the black screen and start playing the cutscene. With the
    -- provided tracks you can also setup your timings
    CutsceneUtil.TrackCamera(effect, SceneSpace.Cam.CamPart)
    CutsceneUtil.PlayAwaitingAnimationTracks(tracks)
    -- TODO: Cutscene is finished, this should instantly cleanup the junk and the effect
    -- once this task ends
end
