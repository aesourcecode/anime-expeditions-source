local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local UpgradeProcessor = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeProcessor)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    ButtonBase = require(Package.Components.Base.Button),
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    RequirementScroller = require(Package.Components.Base.VirtualScroller.Requirements),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    Shine = require(Package.Components.Effects.Shine),
    Burst = require(Package.Components.Effects.Burst),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Ring = require(Package.Components.Effects.Flipbook.Ring),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ItemProcessor = require(Package.Components.Processors.Asset.Item),
    RequirementProcessor = require(Package.Components.Processors.Requirements),
    UpgradeProcessor = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeProcessor),
    UpgradeTooltip = require(Package.Components.Expeditions.ExpeditionUpgrades.UpgradeTooltip)
}

type Properties = {
    UpgradeStates: UpgradeProcessor.State,
    Selected: Fusion.UsedAs<boolean>?,

    Position: Fusion.UsedAs<UDim2>,
    AnchorPoint: Fusion.UsedAs<Vector2>,
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(100, 86)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: UpgradeProcessor.State = props.UpgradeStates
    local selectedUpgradeStates = scope:GetState("SelectedExpeditionUpgradeStates")
    local hasIcon = scope:IsValid(upgradeStates.Icon, "string")
    local isSelected = scope:IsEqual(selectedUpgradeStates, upgradeStates)
    local preferredInput = scope:PreferredInput()

    -- Styling
    local button = scope:Value()
    local shineParent = scope:Value()
    local buttonStates = scope:ButtonStates(button)
    local scaleSpring = scope:Intro(12, 0.5)
    local brightGradient = scope:Output(Utils.overlay, upgradeStates.Gradient)

    scope:Observer(upgradeStates.NextUpgradeKey):onChange(function()
        scope:Burst({
            Size = UDim2.fromScale(4, 4),
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Gradient = upgradeStates.Gradient,
            Count = 12,
            Lifetime = 2,
            Parent = button
        })
        scope:Ring({
            Size = UDim2.fromScale(1.5, 1.5),
            Gradient = upgradeStates.Gradient,
            Cleanup = true,
            Parent = shineParent
        })
        scaleSpring:addVelocity(10)
    end)
    scope:Observer(buttonStates.Pressing):onChange(function()
        scope:ShineSwipe({
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Image = "rbxassetid://99743946494417",
            ScaleType = Enum.ScaleType.Fit,
            Gradient = upgradeStates.StatusGradient,
            Lifetime = 1,
            Rotation = 45,
            Parent = shineParent
        })
    end)

    -- SFX
    local lastLevel = peek(upgradeStates.CurrentLevel)
    scope:Observer(upgradeStates.CurrentLevel):onChange(function()
        local newLevel = peek(upgradeStates.CurrentLevel) or 0
        if newLevel > lastLevel then
            scope:PlaySound("ResearchUpgradeUnlock", 0.1)
        end
        lastLevel = newLevel
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        Rotation = -90,

        [OnEvent("Activated")] = function()
            if peek(preferredInput) == Enum.PreferredInput.KeyboardAndMouse then
                if props[OnEvent("Activated")] then
                    props[OnEvent("Activated")]()
                end
            else
                if peek(selectedUpgradeStates) == upgradeStates then
                    selectedUpgradeStates:set(nil)
                else
                    selectedUpgradeStates:set(upgradeStates)
                end
            end
        end,
        [Keys.Tooltip] = function(scope: typeof(scope))
            local scope = innerScope(scope, Fusion, State, Components)

            return scope:UpgradeTooltip(Utils.merge(props, {
                UpgradeStates = upgradeStates
            }))
        end,

        Content = {
            scope:New "UIScale" {
                Scale = scope:Lerp(0, scope:Lerp(1, 1.2, buttonStates.Spring), scaleSpring)
            },
            shineParent:set(scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Image = "rbxassetid://94806870923321",
                ScaleType = Enum.ScaleType.Fit,

                [Children] = scope:New "UIGradient" {
                    Color = upgradeStates.StatusGradient,
                    Rotation = 45
                }
            }),

            Icon = scope:Computed(function(use, scope: typeof(scope))
                if not use(hasIcon) then
                    return
                end

                return scope:New "ImageLabel" {
                    Size = UDim2.fromOffset(64, 64),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    Image = scope:KeyOf(scope:Fallback(upgradeStates.UpgradeInfo, upgradeStates.NextInfo), "Icon"),
                    ImageColor3 = scope:Computed(function(use, scope: typeof(scope))
                        if use(upgradeStates.IsUnlocked) then
                            return Colors.White
                        end
                        return Colors.Gray
                    end),
                    ZIndex = 10,

                    [Children] = scope:New "UIGradient" {
                        Color = brightGradient,
                        Rotation = 45
                    }
                }
            end),

            Locked = scope:Computed(function(use, scope: typeof(scope))
                local lockedReason = use(upgradeStates.LockedReason)
                if lockedReason == "Locked" or lockedReason == "BuildingUpgrade" or lockedReason == "Requirement" then
                    return scope:Icon_26px({
                        Size = UDim2.fromOffset(26, 26),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Icon = Images.Icons_26px.Locked,
                        ImageTransparency = 0,
                        ZIndex = 20
                    })
                end
            end),

            Selected = scope:Computed(function(use, scope: typeof(scope))
                if use(buttonStates.Hovering) or use(isSelected) then
                    return scope:New "ImageLabel" {
                        Size = UDim2.new(1, 4, 1, 4),
                        Position = UDim2.fromScale(0.5, 0.5),
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        BackgroundTransparency = 1,
                        Image = "rbxassetid://126295546334321",
                        ZIndex = -10
                    }
                end
            end),

            Upgrades = scope:Block({
                Position = UDim2.fromScale(0.5, 1),
                AnchorPoint = Vector2.new(0.5, 1),
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 0),
                ZIndex = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingBottom = UDim.new(0, 6)
                    },
                    scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Output(string.format, "%i/%i", upgradeStates.CurrentLevel, upgradeStates.MaxLevel),
                        TextColor3 = Colors.White,
                        TextSize = 14,
                        StrokeThickness = 1.5,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                        LayoutOrder = 10
                    })
                }
            })
        }
    })))
end
