local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)
local TutorialSteps = require(ReplicatedStorage.Shared.Information.TutorialSteps)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Billboards = require(Package.Components.Base.Billboards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    TeleportIcon = require(Package.Components.Base.Button.TeleportIcon),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SettingProcessor = require(Package.Components.Processors.Setting),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = {
    Player: Fusion.UsedAs<Player>?,
    Detailed: Fusion.UsedAs<boolean>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8),
    Offset = 3,
    MaxDistance = 50,
    LabelGradient = Colors.Gradients.SolidWhite
}
local Parameters = {
    VisibleDistance = 1200,
    MaxTransparentDistance = 75,
    MinTransparentDistance = 50
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States

    local billboardStates = scope:Billboards()
    local areaHelpersEnabled = scope:KeyOf(scope:SettingProcessor("AreaHelpersEnabled"), "Value")
    local tutorialStep = scope:TutorialStep()
    local teleportPoints = scope:ChildrenOf(workspace:WaitForChild("TeleportPoints"))

    -- Functions
    local function teleportToArea(areaName: string)
        Actions.TeleportToArea(areaName)
    end

    return scope:ForValues(teleportPoints, function(use, scope: typeof(scope), teleportPoint: Attachment)
        local area = teleportPoint.Name
        local isVisible = scope:Value(true)
        local generalIsVisible = scope:Computed(function(use)
            local tutorialStep = use(tutorialStep)
            local areaStep = TutorialSteps.AreaSteps[area]
            local isRevealed = TutorialHUD.IsRevealed(tutorialStep, "TeleportIcons")
                and (tutorialStep == nil or areaStep == nil or tutorialStep >= areaStep)
            return use(isVisible) and use(areaHelpersEnabled) and isRevealed
        end)

        local distance = scope:Value(0)

        local transparency = scope:Computed(function(use, scope: typeof(scope))
            local distance = use(distance) or 0
            local range = Parameters.MaxTransparentDistance - Parameters.MinTransparentDistance
            return math.clamp((Parameters.MaxTransparentDistance - distance) / range, 0, 1)
        end)
        local isInteractable = scope:IsLessThan(transparency, 0.5)

        local gui = scope:Computed(function(use, scope: typeof(scope))
            if use(generalIsVisible) then
                return scope:Frame({
                    Size = UDim2.fromOffset(160, 160),
                    AnchorPoint = Vector2.new(0.5, 0.5),

                    [Children] = {
                        scope:New "UIScale" {},

                        scope:TeleportIcon({
                            Size = UDim2.fromScale(1, 1),
                            Area = area,
                            Transparency = transparency,
                            Interactable = isInteractable,

                            [OnEvent("Activated")] = function()
                                teleportToArea(area)
                            end
                        })
                    }
                })
            end
        end)

        billboardStates[teleportPoint] = {
            Gui = gui,
            Visible = isVisible,
            Distance = distance,
            ScaleFactor = 0.8,
            MaxVisibleDistance = Parameters.VisibleDistance,
            MaxDetailedDistance = Parameters.DetailedDistance
        }

        table.insert(scope, function()
            billboardStates[teleportPoint] = nil
        end)
        return gui
    end)
end
