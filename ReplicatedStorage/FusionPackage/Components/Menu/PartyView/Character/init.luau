local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local CharacterMirror = require(ReplicatedStorage.Shared.CharacterMirror)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Billboards = require(Package.Components.Base.Billboards),
    ScreenGui = require(Package.Components.Base.ScreenGui)
}

type Properties = {
    Index: number,
    Player: Fusion.UsedAs<Player?>,
    Highlighted: Fusion.UsedAs<boolean>,
    CosmeticsEnabled: Fusion.UsedAs<boolean>?,
    [any]: any
}

local partyViewAnimations = ReplicatedStorage.Assets.Animations.PartyViewAnimations
local defaultModel = script.Model
local defaultDescription = defaultModel.Humanoid:GetAppliedDescription()
local defaultRootOffset = defaultModel:GetPivot():ToObjectSpace(defaultModel.HumanoidRootPart.CFrame)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local index = scope:ToString(props.Index)
    local cframe = scope:PropertyOf(scope:ChildOf(script.ModelCFrames, index), "Value")
    local character = scope:PropertyOf(props.Player, "Character")
    local rootPart = scope:ChildOf(character, "HumanoidRootPart")
    local settings = scope:KeyOf(Dependencies.PlayerData, "Settings")
    local otherCosmeticsEnabled = scope:Fallback(scope:KeyOf(settings, "OtherCosmeticEnabled"), true)
    local cosmeticsEnabled = scope:Computed(function(use)
        if props.CosmeticsEnabled ~= nil then
            return use(props.CosmeticsEnabled)
        end
        return use(props.Player) == Players.LocalPlayer or use(otherCosmeticsEnabled)
    end)
    local isHighlighted = scope:Fallback(props.Highlighted, true)

    -- Scene characters
    local model = scope:Computed(function(use, scope: typeof(scope))
        local player = use(props.Player)
        local source = use(character)
        local root = use(rootPart)
        local sceneModel

        if player and source and root then
            local guiParent = scope:ScreenGui({
                Name = "PartyMemberEmotes",
                DisplayOrder = 9,
                ClipToDeviceSafeArea = false
            })
            local mirror = CharacterMirror.new(source, root, {
                CFrame = (peek(cframe) or CFrame.identity) * defaultRootOffset,
                GuiParent = guiParent,
                CosmeticsEnabled = peek(cosmeticsEnabled),
                IdleAnimation = partyViewAnimations:FindFirstChild("Idle" .. peek(index)) or partyViewAnimations.Idle1,

                CreateBillboard = function(gui, adornee, offset)
                    local billboardScope = Fusion.scoped(Fusion, State, Components)
                    local billboards = billboardScope:Billboards()
                    billboards[adornee] = {
                        Gui = gui,
                        Visible = billboardScope:Value(false),
                        Offset = offset
                    }
                    return function()
                        billboardScope:doCleanup()
                    end
                end
            })
            sceneModel = mirror.Model
            table.insert(scope, function()
                mirror:Destroy()
            end)
            scope:Observer(cframe):onChange(function()
                mirror.CFrame = (peek(cframe) or CFrame.identity) * defaultRootOffset
            end)
            scope:Observer(cosmeticsEnabled):onChange(function()
                mirror:SetCosmeticsEnabled(peek(cosmeticsEnabled))
            end)
        else
            sceneModel = defaultModel:Clone()
            local bodyColors = sceneModel:FindFirstChildOfClass("BodyColors")
            if bodyColors then
                for _, limb in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do
                    bodyColors[limb .. "Color3"] = defaultDescription[limb .. "Color"]
                end
            end
            scope:Hydrate(sceneModel) {
                Archivable = false,
                Parent = workspace
            }
            sceneModel:PivotTo(peek(cframe) or CFrame.identity)
            stepEditModeAnimations(scope, sceneModel)
            local animation = partyViewAnimations:FindFirstChild("Idle" .. peek(index)) or partyViewAnimations.Idle1
            Actions.PlayAnimation(sceneModel, animation, Enum.AnimationPriority.Action4, true)
        end

        scope:Observer(isHighlighted):onBind(function()
            if peek(isHighlighted) then
                sceneModel:AddTag("Highlighted")
            else
                sceneModel:RemoveTag("Highlighted")
            end
        end)
        return sceneModel
    end)
    -- Keep occupied and empty slots mounted even while their action billboards are
    -- hidden.
    scope:Observer(model):onChange(function() end)
    return model
end
