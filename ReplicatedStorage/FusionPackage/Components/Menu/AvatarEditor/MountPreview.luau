local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local AssetModel = require(Package.Components.Processors.Asset.AssetModel)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)

local Appearance = require(script.Parent.Appearance)
local MountVisuals = ReplicatedStorage.Shared.MountVisuals

local MountPreview = {}

function MountPreview.Source(scope, item)
    local scope = Fusion.innerScope(scope, Fusion, State)
    local key = scope:Computed(function(use)
        return Appearance.AssetKey(use(item))
    end)
    local request = scope:Computed(function(use, scope: typeof(scope))
        if not use(key) then
            return nil
        end
        local selected = Fusion.peek(item)
        return selected and AssetModel(scope, selected.Asset, selected)
    end)
    return scope:Computed(function(use)
        local current = use(request)
        return current and use(current)
    end)
end

-- Matches the mount controller's authored offset and player weld, without starting a ride
-- or changing the player's movement, camera, or equipment.
function MountPreview.Attach(character: Model, source: Model, item)
    local info = Dependencies.Information:GetAsset(item.Asset)
    local root = character:FindFirstChild(info.WeldCharacterPartName or "HumanoidRootPart")
    if not root or not source.PrimaryPart then
        return
    end

    local mount = source:Clone()
    mount.Name = "PreviewMount"
    for _, descendant in mount:GetDescendants() do
        if descendant:IsA("LuaSourceContainer") then
            descendant:Destroy()
        else
            for _, tag in descendant:GetTags() do
                descendant:RemoveTag(tag)
            end
            if descendant:IsA("BasePart") then
                descendant.Anchored = false
                descendant.CanCollide = false
                descendant.CanTouch = false
                descendant.CanQuery = false
                descendant.Massless = true
            elseif descendant:IsA("Sound") then
                descendant:Stop()
            end
        end
    end
    for _, tag in mount:GetTags() do
        mount:RemoveTag(tag)
    end
    mount:PivotTo(root.CFrame * (info.Offset or CFrame.identity) * mount.PrimaryPart.PivotOffset)
    local mountPart = if info.PlayerWeldPart then mount:FindFirstChild(info.PlayerWeldPart) else mount.PrimaryPart
    if not mountPart then
        mount:Destroy()
        return
    end
    local weld = Instance.new("Weld")
    weld.Name = "PreviewMountWeld"
    weld.Part0 = root
    weld.Part1 = mountPart
    weld.C0 = root.CFrame:ToObjectSpace(mountPart.CFrame)
    weld.Parent = mountPart
    mount.Parent = character

    local animations = mount:FindFirstChild("Animations")
    local riderAnimation = animations
        and (
            animations:FindFirstChild("PlayerIdle")
            or (item.Asset == "NimbusCloud" and animations:FindFirstChild("Idle"))
        )
    if riderAnimation then
        local copy = riderAnimation:Clone()
        copy.Name = "PreviewRiderIdle"
        copy.Parent = character
    end
    return riderAnimation
end

function MountPreview.Animate(scope, model: Model, item)
    local mount = model:FindFirstChild("PreviewMount")
    if not mount then
        return
    end
    local visual = MountVisuals:FindFirstChild(item.Asset)
    if visual then
        require(visual)(scope, mount, Dependencies.Information:GetAsset(item.Asset))
        return
    end

    local animations = mount:FindFirstChild("Animations")
    local idle = animations and (animations:FindFirstChild("MountIdle") or animations:FindFirstChild("Idle"))
    local animator = mount:FindFirstChildWhichIsA("Animator", true)
    if not idle or not animator then
        return
    end

    local started = false
    local function play()
        if started or not model:IsDescendantOf(workspace) then
            return
        end
        started = true
        local track = animator:LoadAnimation(idle)
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = true
        track:Play(0)
        table.insert(scope, function()
            track:Stop(0)
            track:Destroy()
        end)
    end
    table.insert(scope, model.AncestryChanged:Connect(play))
    play()
end

return MountPreview
