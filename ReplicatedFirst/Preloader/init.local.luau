local CollectionService = game:GetService("CollectionService")
local CurrentCamera = game.Workspace.CurrentCamera

local MAX_ANIMATIONS = 64
local AnimationCount = 0

local function buildRig(): Model
    local index = math.floor(AnimationCount / MAX_ANIMATIONS)
    local animationPreloader: Model = CurrentCamera:FindFirstChild("_animationPreloader" .. index)
    if animationPreloader then
        return animationPreloader
    end

    animationPreloader = script.Rig:Clone()
    animationPreloader.Parent = CurrentCamera
    animationPreloader.Name = "_animationPreloader" .. index
    animationPreloader:PivotTo(CFrame.new(0, -100, 0))

    game.Debris:AddItem(animationPreloader, 5)
    return animationPreloader
end

local preloadFunctions = {
    ["Animation"] = function(animation: Animation)
        if not animation:IsA("Animation") then
            return
        end
        AnimationCount += 1

        local preloader = buildRig()
        local animController = preloader:WaitForChild("AnimationController")
        local animator = animController:WaitForChild("Animator")

        local animTrack: AnimationTrack = animator:LoadAnimation(animation)
        animTrack.Priority = Enum.AnimationPriority.Action4
        animTrack.Looped = false
        animTrack:Play()
    end
}

local function preloadAsset(asset: any)
    if asset:HasTag("ALREADY_PRELOADED") then
        return
    end
    if asset:IsA("Folder") then
        for _, descendant in asset:GetDescendants() do
            if preloadFunctions[descendant.ClassName] then
                preloadFunctions[descendant.ClassName](descendant)
            end
        end
    end
    asset:AddTag("ALREADY_PRELOADED")
end

game.Loaded:Wait()
for _, asset in CollectionService:GetTagged("Preload") do
    local s, msg = pcall(preloadAsset, asset)
    if not s then
        warn(`Unable to preload asset {asset}. Error:{msg}`)
    end
end

CollectionService:GetInstanceAddedSignal("Preload"):Connect(function(asset)
    local s, msg = pcall(preloadAsset, asset)
    if not s then
        warn(`Unable to preload asset {asset}. Error:{msg}`)
    end
end)
