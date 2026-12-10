local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local AssetLoader = require(ReplicatedStorage.Shared.AssetLoader)

export type SceneId = string
export type QueuePosition = number
export type QueueId = string
export type CutsceneQueueObject = {
    SceneId: SceneId,
    QueueId: string
}
export type CutsceneQueue = {
    Queue: { [number]: CutsceneQueueObject }
}

local CutsceneUtil = {}

function CutsceneUtil.NewCutsceneQueueObject(sceneId: string, properties: {}): CutsceneQueueObject
    return {
        SceneId = sceneId,
        QueueId = HttpService:GenerateGUID(false),
        Properties = properties
    }
end

function CutsceneUtil.GetNextQueuePosition(cutsceneQueue: CutsceneQueue)
    return #cutsceneQueue.Queue + 1
end
function CutsceneUtil.GetNextQueueObject(cutsceneQueue: CutsceneQueue)
    return cutsceneQueue.Queue[1]
end
function CutsceneUtil.GetQueuePositionFromQueueId(cutsceneQueue: CutsceneQueue, queueId: string)
    for i, v in cutsceneQueue.Queue do
        if v.QueueId == queueId then
            return i
        end
    end
end

function CutsceneUtil.AwaitCutsceneSounds(cutsceneFolder: Folder): { [Model]: AnimationTrack }
    for _, sound: Sound in cutsceneFolder:QueryDescendants("Sound") do
        if not sound.IsLoaded then
            sound.Loaded:Wait()
        end
    end
end

function CutsceneUtil.AwaitCutsceneAnimationTracks(cutsceneFolder: Folder): { [Model]: AnimationTrack }
    local tracks = {}

    for _, v in cutsceneFolder:GetChildren() do
        local animation = v:FindFirstChildOfClass("Animation")
        if not animation then
            continue
        end

        local humanoid = v:FindFirstChildOfClass("Humanoid") or v:FindFirstChildOfClass("AnimationController")
        local animator = humanoid and humanoid:FindFirstChildOfClass("Animator") :: Animator
        if animation and animator then
            local track = animator:LoadAnimation(animation)
            track.Looped = false
            tracks[v] = track
        end
    end

    local function condition()
        for _, track: AnimationTrack in tracks do
            local isLoaded = track.Length > 0
            if not isLoaded then
                return false
            end
        end
        return true
    end
    local t = os.clock()
    while not condition() do
        if os.clock() - t > 20 then
            warn("Cutscene animation track is not playing after 20 seconds..")
            break
        end
        task.wait()
    end

    return tracks
end

export type AnimationParameters = {
    Priority: Enum.AnimationPriority?,
    Looped: boolean?
}

function CutsceneUtil.AwaitCutsceneAnimationTracksFromDict(
    effect,
    dict: { [Model]: { Animation } },
    params: AnimationParameters?
): { [Model]: { AnimationTrack } }
    local params: AnimationParameters = params or {}
    local tracks = {}

    for model, animations in dict do
        local controller = model:FindFirstChildOfClass("Humanoid") or model:FindFirstChildOfClass("AnimationController")
        local animator = controller and controller:FindFirstChildOfClass("Animator") :: Animator
        if not animator then
            continue
        end

        tracks[model] = {}

        for _, animation in animations do
            local track = animator:LoadAnimation(animation)
            effect:Add(track)
            table.insert(tracks[model], track)

            if params.Priority then
                track.Priority = params.Priority
            end
            if params.Looped ~= nil then
                track.Looped = params.Looped
            end
        end
    end

    local function condition()
        for model, loadedTracks in tracks do
            for _, track: AnimationTrack in loadedTracks do
                local isLoaded = track.Length > 0
                if not isLoaded then
                    return false
                end
            end
        end
        return true
    end
    local t = os.clock()
    while not condition() do
        if os.clock() - t > 20 then
            warn("Cutscene animation tracks are not loaded after 20 seconds..")
            break
        end
        task.wait()
    end

    return tracks
end

-- added support for playing animation tracks with a start frame because some animators
-- dont want to cut a 3 part cutscene into 3 parts (๑´• .̫ •ू`๑)
function CutsceneUtil.PlayAwaitingAnimationTracks(
    tracks: { [Model]: AnimationTrack | { AnimationTrack } },
    startFrame: number?
)
    for _, trackList in tracks do
        if typeof(trackList) ~= "table" then
            trackList = { trackList }
        end

        for _, track: AnimationTrack in trackList do
            track:Play()
            if startFrame then
                track.TimePosition = startFrame / 60
            end
        end
    end

    local function condition()
        for _, trackList in tracks do
            if typeof(trackList) ~= "table" then
                trackList = { trackList }
            end

            for _, track: AnimationTrack in trackList do
                local isPlaying = track.IsPlaying
                if not isPlaying then
                    return false
                end
            end
        end
        return true
    end
    local t = os.clock()
    while not condition() do
        if os.clock() - t > 20 then
            warn("Cutscene animation track is not playing after 20 seconds..")
            break
        end
        task.wait()
    end
end
function CutsceneUtil.TrackCamera(effect, camPart: Part)
    local camera = workspace.CurrentCamera
    local initialType = camera.CameraType
    local initialCFrame = camera.CFrame
    local initialFieldOfView = camera.FieldOfView

    camera.CameraType = Enum.CameraType.Scriptable

    effect:Render(function(dt)
        camera.CFrame = camPart.CFrame
    end)
    effect:Add(function()
        camera.CameraType = initialType
        camera.CFrame = initialCFrame
        camera.FieldOfView = initialFieldOfView
    end)
end

function CutsceneUtil.FreeCamera()
    local camera = workspace.CurrentCamera
    camera.CameraType = Enum.CameraType.Custom
end

-- Eases a scriptable camera from where it is to the goal, so a cutscene doesn't cut back
-- to gameplay. A function goal is read every frame, for a target that moves (like the
-- player's camera following the character).
function CutsceneUtil.EaseCamera(camera: Camera, goal: CFrame | () -> CFrame, duration: number, fieldOfView: number?)
    local startCFrame = camera.CFrame
    local startFieldOfView = camera.FieldOfView
    local elapsed = 0
    repeat
        elapsed = math.min(elapsed + RunService.RenderStepped:Wait(), duration)
        local alpha = if duration > 0
            then TweenService:GetValue(elapsed / duration, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            else 1
        local target = if typeof(goal) == "function" then goal() else goal
        camera.CFrame = startCFrame:Lerp(target, alpha)
        if fieldOfView then
            camera.FieldOfView = startFieldOfView + (fieldOfView - startFieldOfView) * alpha
        end
    until elapsed >= duration
end

function CutsceneUtil.GetAssetModel(
    effect: Nodes.SchemaEffect,
    parameters: {
        Asset: Types.AssetName,
        Data: Types.AssetData?,
        Source: Model?,
        Parent: Instance?,
        ToClone: { string }?,
        TransparencyWhitelist: { [string]: true }?
    }
): Model
    local assetModel = AssetLoader:GetAssetModel(parameters.Asset, parameters.Data)
    local output = assetModel:Clone()
    effect:Add(output)

    for _, basePart in output:QueryDescendants("BasePart") do
        basePart.Anchored = false
    end

    if parameters.Source then
        output:PivotTo(parameters.Source:GetPivot())
        CutsceneUtil.WeldCutsceneModel(effect, output, parameters.Source, parameters.TransparencyWhitelist)

        if parameters.ToClone then
            for _, childName in parameters.ToClone do
                local child = parameters.Source:FindFirstChild(childName)
                if not child then
                    continue
                end

                local clone = child:Clone()
                clone.Parent = output
            end
        end
    end
    if parameters.Parent then
        output.Parent = parameters.Parent
    end
    return output
end

function CutsceneUtil.SetupCutsceneModel(model: Model, transparencyWhitelist: { [string]: true }?)
    local transparencyWhitelist = transparencyWhitelist or {}

    for _, descendant in model:GetDescendants() do
        if (descendant:IsA("BasePart") or descendant:IsA("Decal")) and not transparencyWhitelist[descendant.Name] then
            descendant.Transparency = 1
        end

        if descendant:IsA("BasePart") then
            descendant.Anchored = false
            descendant.CanCollide = false
            descendant.CanQuery = false
            descendant.CanTouch = false
            descendant.Massless = true
        end

        if descendant:IsA("LocalScript") or descendant:IsA("Script") or descendant:IsA("ModuleScript") then
            descendant:Destroy()
        end
    end
    return model
end

function CutsceneUtil.WeldCutsceneModel(
    effect: Nodes.SchemaEffect,
    weldTo: Model,
    source: Model,
    transparencyWhitelist: { [string]: true }?
)
    local clone = CutsceneUtil.SetupCutsceneModel(source:Clone(), transparencyWhitelist)
    clone.Name = "CutsceneModel"
    local weldedParts = {}

    for _, part in clone:GetChildren() do
        if not part:IsA("BasePart") then
            continue
        end
        local partToWeld = weldTo:FindFirstChild(part.Name)
        if partToWeld and partToWeld:IsA("Model") then
            partToWeld = partToWeld.PrimaryPart
        end
        if not partToWeld then
            continue
        end

        local weld = Instance.new("Weld", part)
        weld.Part0 = partToWeld
        weld.Part1 = part
        weldedParts[part] = true
    end

    -- Welded body parts follow the asset rig; duplicate motors would compete with its
    -- joints.
    for _, descendant in clone:GetDescendants() do
        if descendant:IsA("Motor6D") and weldedParts[descendant.Part0] and weldedParts[descendant.Part1] then
            descendant:Destroy()
        elseif descendant.Parent == clone and (descendant:IsA("Humanoid") or descendant:IsA("AnimationController")) then
            descendant:Destroy()
        end
    end

    clone.Parent = weldTo
    effect:Add(clone)
end

function CutsceneUtil.SetModelTransparency(model: Model, transparency: number?)
    local transparency = transparency or 1
    local toRevert = {}

    for _, basePart: BasePart in model:QueryDescendants("BasePart") do
        if basePart.Transparency == transparency then
            continue
        end

        toRevert[basePart] = basePart.Transparency
        basePart.Transparency = transparency
    end

    return function()
        for basePart: BasePart, initialTransparency in toRevert do
            basePart.Transparency = initialTransparency
        end
        table.clear(toRevert)
    end
end

return CutsceneUtil
