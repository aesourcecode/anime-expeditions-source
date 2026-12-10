local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Appearance = require(Package.Components.Menu.AvatarEditor.Appearance)
local Components = {
    ViewportModel = require(Package.Components.Base.ViewportGui.ViewportModel),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    PlayerModel = require(Package.Components.Processors.PlayerModel),
    RarityAura = require(Package.Components.Prompts.ViewAsset.RarityAura),
    ScaleVFX = require(Package.Components.Prompts.ViewAsset.ScaleVFX)
}

export type Mode = "Dummy" | "Avatar"

-- Same pale look as the emote preview partners
local DUMMY_COLOR = Color3.fromRGB(194, 222, 235)
local TRANSLUCENT_TRANSPARENCY = 0.6
-- ThrottledModel swaps an animation for the PreloadedAnimations entry of the same name,
-- so the cosmetic idle plays as a renamed copy
local ANIMATION_NAME = "WikiPlayerPreview"
local ALIGN_PARTS = { "Torso", "Head", "HumanoidRootPart", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local REMOVED_CLASSES = { "Decal", "BodyColors", "Clothing", "ShirtGraphic", "Accessory", "LuaSourceContainer" }
local DefaultProperties = {
    Size = UDim2.fromOffset(600, 600),
    Distance = 5.5,
    Scale = 0.1,
    MaxScale = 0.1,
    RarityAuraEnabled = true
}

local PlayerPreview = {}
local blankDummy: Model?

function PlayerPreview.CreateDummy(transparency: number, animated: boolean): Model
    local dummy = ReplicatedStorage.Shared.Utils.Rig:Clone()
    dummy.Name = "PlayerDummy"

    for _, descendant in dummy:GetDescendants() do
        local isRemoved = not animated and (descendant:IsA("Humanoid") or descendant:IsA("Animator"))
        for _, className in REMOVED_CLASSES do
            isRemoved = isRemoved or descendant:IsA(className)
        end

        if isRemoved then
            descendant:Destroy()
        elseif descendant:IsA("BasePart") then
            descendant.Color = DUMMY_COLOR
            descendant.Material = Enum.Material.SmoothPlastic
            descendant.Transparency = if descendant.Name == "HumanoidRootPart" then 1 else transparency
            descendant.Anchored = false
            descendant.CanCollide = false
            descendant.CanQuery = false
            descendant.CanTouch = false
            descendant.CastShadow = false
        elseif descendant:IsA("Humanoid") then
            descendant.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        end
    end

    local rootPart = dummy:FindFirstChild("HumanoidRootPart") :: BasePart
    rootPart.Anchored = true
    dummy.PrimaryPart = rootPart
    return dummy
end

function PlayerPreview.GetBlankDummy(): Model
    if not blankDummy then
        blankDummy = PlayerPreview.CreateDummy(0, true)
    end
    return blankDummy :: Model
end

-- The blank dummy, or the viewer's own avatar once it has loaded
function PlayerPreview.Character(scope: Fusion.Scope, mode: Fusion.UsedAs<Mode?>)
    local scope = innerScope(scope, Fusion, State, Components)
    local avatarModel = scope:PlayerModel(scope:Computed(function(use)
        local localPlayer = Players.LocalPlayer
        if use(mode) == "Avatar" and localPlayer then
            return localPlayer.UserId
        end
    end))

    return scope:Computed(function(use)
        if use(mode) == "Avatar" then
            return use(avatarModel)
        end
        return PlayerPreview.GetBlankDummy()
    end)
end

local function playLooped(scope: Fusion.Scope, rig: Model, animation: Animation)
    local animator = rig:FindFirstChildWhichIsA("Animator", true)
    if not animator then
        return
    end

    local track: AnimationTrack?
    local function play()
        if track or not rig:IsDescendantOf(game) then
            return
        end

        track = animator:LoadAnimation(animation)
        track.Priority = Enum.AnimationPriority.Action4
        track.Looped = true
        track:Play(0)
    end
    table.insert(scope, rig.AncestryChanged:Connect(play))
    table.insert(scope, function()
        if track then
            track:Stop(0)
            track:Destroy()
        end
    end)
    stepEditModeAnimations(scope, rig)
    play()
end

-- Accessory models use body-part-named parts, so the dummy lines up with the first one it
-- shares. It's parented inside the accessory, which keeps the pivot, camera and rotation
-- on the accessory itself
function PlayerPreview.AttachToAccessory(scope: Fusion.Scope, model: Model)
    local dummy = PlayerPreview.CreateDummy(TRANSLUCENT_TRANSPARENCY, false)
    dummy:PivotTo(model:GetPivot())

    for _, partName in ALIGN_PARTS do
        local accessoryPart = model:FindFirstChild(partName)
        local dummyPart = dummy:FindFirstChild(partName)
        if accessoryPart and accessoryPart:IsA("BasePart") and dummyPart and dummyPart:IsA("BasePart") then
            dummy:PivotTo(accessoryPart.CFrame * dummyPart.CFrame:ToObjectSpace(dummy:GetPivot()))
            break
        end
    end
    dummy.Parent = model
end

-- Seats a dummy rider with the same offset and weld as MountPreview, but keeps the mount
-- as the model's root
function PlayerPreview.AttachToMount(scope: Fusion.Scope, model: Model, assetName: string?)
    local info = assetName and Dependencies.Information:GetAsset(assetName) or {}
    local primaryPart = model.PrimaryPart
    local mountPart = if info.PlayerWeldPart then model:FindFirstChild(info.PlayerWeldPart) else primaryPart
    if not primaryPart or not mountPart or not mountPart:IsA("BasePart") then
        return
    end

    local dummy = PlayerPreview.CreateDummy(TRANSLUCENT_TRANSPARENCY, true)
    local weldPart = dummy:FindFirstChild(info.WeldCharacterPartName or "HumanoidRootPart") :: BasePart?
    if not weldPart then
        dummy:Destroy()
        return
    end

    -- Keeps the mount's own animator first when ThrottledModel looks for one
    for _, controller in dummy:QueryDescendants("Humanoid, Animator") do
        controller:SetAttribute("Priority", 100)
    end

    local weldCFrame = primaryPart.CFrame * (info.Offset or CFrame.identity):Inverse()
    dummy:PivotTo(weldCFrame * weldPart.CFrame:ToObjectSpace(dummy:GetPivot()))
    dummy.PrimaryPart.Anchored = false

    local weld = Instance.new("Weld")
    weld.Name = "PlayerDummyWeld"
    weld.Part0 = mountPart
    weld.Part1 = weldPart
    weld.C0 = mountPart.CFrame:ToObjectSpace(weldPart.CFrame)
    weld.Parent = weldPart
    dummy.Parent = model

    local animations = model:FindFirstChild("Animations")
    local riderAnimation = animations
        and (
            animations:FindFirstChild("PlayerIdle")
            or (assetName == "NimbusCloud" and animations:FindFirstChild("Idle"))
        )
    if riderAnimation and riderAnimation:IsA("Animation") then
        playLooped(scope, dummy, riderAnimation)
    end
end

function PlayerPreview.AttachDummy(scope: Fusion.Scope, model: Model, assetType: string?, assetName: string?)
    if assetType == "Accessory" then
        PlayerPreview.AttachToAccessory(scope, model)
    elseif assetType == "Mount" then
        PlayerPreview.AttachToMount(scope, model, assetName)
    end
end

-- ViewAsset display for a unit's model, aura and idle cosmetics worn by PreviewCharacter,
-- framed like the unit
function PlayerPreview.CosmeticDisplay(scope: Fusion.Scope, props)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local unitStates = scope:UnitProcessor(props)
    local unitAuraSetting = scope:KeyOf(Dependencies.PlayerData, "Settings", "UnitAuraEnabled")

    return scope:Computed(function(use, scope: typeof(scope))
        local source = use(unitStates.Model)
        local character = use(props.PreviewCharacter)
        if not source or not character then
            return
        end

        local idle = Appearance.GetCosmeticIdle(source)

        return scope:ViewportModel(Utils.merge(props, {
            Model = character,
            Animation = idle and scope:New "Animation" {
                Name = ANIMATION_NAME,
                AnimationId = idle.AnimationId
            },
            Distance = scope:Computed(function(use)
                local distance = use(props.Distance) or 8
                local scale = use(props.MaxScale) or use(props.Scale)
                return distance * scale
            end),

            Offset = props.Offset,
            ViewportOffset = props.ViewportOffset or unitStates.ViewportOffset,
            CameraOffset = props.CameraOffset or unitStates.CameraOffset,
            CameraFOV = props.CameraFOV or unitStates.CameraFOV,

            OnModelCreated = function(scope: Fusion.Scope, model: Model)
                local scope = scope:innerScope(Fusion, State, Components)
                local cosmetics = {
                    Appearance.AttachCosmetic(model, source, "Model", true),
                    Appearance.AttachCosmetic(model, source, "Aura", true)
                }
                Appearance.AlignAttachedParts(model)

                -- Add Auras
                scope:Hydrate(model) {
                    [Children] = scope:RarityAura({
                        Rarity = unitStates.Rarity,
                        Scale = 1.5,
                        WeldTo = model,
                        Disabled = scope:Not(props.RarityAuraEnabled)
                    })
                }
                scope:ScaleVFX(model, props.Scale)

                local assetAura = scope:Fallback(props.AssetAuraEnabled, unitAuraSetting, true)
                for _, cosmetic in cosmetics do
                    local toggled
                    scope:Observer(assetAura):onBind(function()
                        toggled = Actions.ToggleAssetAura(cosmetic, peek(assetAura), toggled)
                    end)
                end

                if props.OnModelCreated then
                    props.OnModelCreated(scope, model)
                end
            end
        }))
    end)
end

return PlayerPreview
