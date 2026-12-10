local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local HeaderDirectory = Package.Components.Game.CardSelectionPrompt.Header
local ContentDirectory = Package.Components.Game.CardSelectionPrompt.Content
local StylingDirectory = Package.Components.Game.CardSelectionPrompt.Styling

local ButtonBase = require(Package.Components.Base.Button)
local GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade)
local Components = {
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    ButtonBase = require(Package.Components.Base.Button),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    UnitTextProcessors = require(Package.Components.Base.SplitTextLabel.Processors.UnitProcessors),
    Stroke = require(Package.Components.Base.Stroke),
    Image = require(Package.Components.Base.Image),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    SparkleDecal = require(Package.Components.Decals.Sparkle),
    ShineDecal = require(Package.Components.Decals.ShineDecal),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    DivinityOutline = require(Package.Components.Decals.DivinityOutline),
    BorderGlow = require(Package.Components.Decals.BorderGlow),
    Checkered = require(Package.Components.Patterns.Checkered),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GradientShine = require(Package.Components.Effects.GradientShine),
    ShineSwipe = require(Package.Components.Effects.ShineSwipe),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingStars = require(Package.Components.Effects.ScrollingStars),
    SparkleBurst = require(Package.Components.Effects.SparkleBurst),
    SparkleRing = require(Package.Components.Effects.Flipbook.SparkleRing),
    GameUpgradeProcessor = require(Package.Components.Processors.GameUpgrade),
    PlayerIcon = require(Package.Components.Notifications.VoteWindow.PlayerIcon),
    FooterInputs = require(Package.Components.Tooltips.Styling.Footer.Inputs),
    SetLabel = require(Package.Components.Gamemodes.Expedition.Set.SetLabel),
    SetBonusLabel = require(Package.Components.Gamemodes.Expedition.Set.SetBonusLabel),
    SetProcessor = require(Package.Components.Gamemodes.Expedition.Set.SetProcessor)
}

type Properties = ButtonBase.Properties & GameUpgradeProcessor.Properties & {
    UpgradeStates: GameUpgradeProcessor.State?,
    RerollAmount: Fusion.UsedAs<number>?,
    Index: number?,
    Players: Fusion.UsedAs<{ Player }>,
    Selected: Fusion.UsedAs<boolean>?,
    Confirmed: Fusion.UsedAs<boolean>?,
    CornerRadius: Fusion.UsedAs<UDim>?,
    Intro: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(280, 400),
    CornerRadius = UDim.new(0, 8),
    DisableScaling = true
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local upgradeStates: GameUpgradeProcessor.State = props.UpgradeStates or scope:GameUpgradeProcessor(props)
    local hasRerolls = scope:IsValid(props.RerollAmount)
    local hasPlayers = scope:IsFilled(props.Players)

    -- Styling
    local button = scope:Value()
    local gradient = upgradeStates.Gradient
    local buttonStates = scope:ButtonStates(button, 20, 0.5)

    local cardStyle = scope:KeyOf(props.Data, "CardStyle")
    local headerConstructor = scope:Fallback(scope:ChildOf(HeaderDirectory, cardStyle), HeaderDirectory.Default)
    local contentConstructor = scope:Fallback(scope:ChildOf(ContentDirectory, cardStyle), ContentDirectory.Default)
    local stylingConstructor = scope:Fallback(scope:ChildOf(StylingDirectory, cardStyle), StylingDirectory.Default)
    local stylingContent = scope:Construct(
        stylingConstructor,
        Utils.merge(props, {
            UpgradeStates = upgradeStates,
            ButtonStates = buttonStates
        })
    )

    local maxSize = scope:Spring(
        scope:Switch(props.Selected)({
            Default = UDim2.new(1, 12, 1, 24),
            [true] = UDim2.new(1, 24, 1, 48)
        }),
        45
    )

    scope:Observer(upgradeStates.Name):onChange(function()
        buttonStates.HoverSelectionSpring:addVelocity(20)
    end)

    return button:set(scope:ButtonBase(Utils.merge(props, {
        BackgroundTransparency = 1,

        Content = {

            scope:StyledBlock({
                Size = scope:Lerp(UDim2.fromScale(1, 1), maxSize, buttonStates.HoverSelectionSpring),
                AutomaticSize = Enum.AutomaticSize.None,
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                HorizontalAlignment = Enum.HorizontalAlignment.Center,

                Content = {
                    Header = scope:Construct(
                        headerConstructor,
                        Utils.merge(props, {
                            UpgradeStates = upgradeStates,
                            ButtonStates = buttonStates
                        })
                    ),
                    Content = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:Construct(
                                contentConstructor,
                                Utils.merge(props, {
                                    UpgradeStates = upgradeStates,
                                    ButtonStates = buttonStates
                                })
                            )
                        }
                    }),
                    Inputs = scope:Computed(function(use, scope: typeof(scope))
                        if use(props.Interactable) ~= false then
                            return scope:FooterInputs({
                                Inputs = {
                                    MouseLeftButton = {
                                        Text = "Select Upgrade"
                                    }
                                }
                            })
                        end
                    end)
                },
                Styling = {
                    scope:KeyOf(stylingContent, "Styling"),

                    StackLayers = scope:Computed(function(use, scope: typeof(scope))
                        if not use(props.DisplayStack) or not use(upgradeStates.IsStackable) then
                            return
                        end

                        local stack = use(upgradeStates.Stack) or 1
                        if stack <= 1 then
                            return
                        end

                        local stackGradient = scope:ScrollingGradient({
                            ColorSequence = gradient,
                            Keypoints = 5
                        })
                        local layers = {}
                        -- Keep large stacks inside the collection's card spacing.
                        for layer = 1, math.min(stack - 1, 2) do
                            local zIndex = -100 - layer * 10
                            table.insert(
                                layers,
                                scope:New "Frame" {
                                    Name = "StackLayer" .. layer,
                                    Size = UDim2.fromScale(1, 1),
                                    Position = UDim2.fromOffset(layer * 6, -layer * 6),
                                    BackgroundColor3 = Colors.DarkGray,
                                    BorderSizePixel = 0,
                                    Interactable = false,
                                    ZIndex = zIndex,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = props.CornerRadius
                                        },
                                        scope:New "UIGradient" {
                                            Color = gradient,
                                            Rotation = 45
                                        },
                                        scope:Stroke({
                                            Color = Colors.Black,
                                            Thickness = 5,
                                            CornerRadius = props.CornerRadius,
                                            ZIndex = zIndex
                                        }),
                                        scope:Stroke({
                                            Color = Colors.Gray,
                                            Thickness = 2,
                                            CornerRadius = props.CornerRadius,
                                            ZIndex = zIndex + 1,

                                            [Children] = scope:New "UIGradient" {
                                                Color = stackGradient,
                                                Transparency = NumberSequence.new({
                                                    NumberSequenceKeypoint.new(0, 0),
                                                    NumberSequenceKeypoint.new(0.5, 0.5),
                                                    NumberSequenceKeypoint.new(1, 0)
                                                }),
                                                Rotation = 90
                                            }
                                        })
                                    }
                                }
                            )
                        end
                        return layers
                    end),

                    Reroll = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasRerolls) then
                            return
                        end

                        return scope:DarkGrayButton({
                            Size = UDim2.fromOffset(160, 48),
                            Position = UDim2.new(0.5, 0, 1, 16),
                            AnchorPoint = Vector2.new(0.5, 0),
                            Icon = Images.Icons_26px.Change,
                            Gradient = Colors.Gradients.Green,
                            Text = scope:Output(string.format, "Reroll (%i)", props.RerollAmount),
                            TextSize = 20,
                            Visible = scope:IsGreaterThan(props.RerollAmount, 0),
                            ZIndex = 1000,

                            [OnEvent("Activated")] = props.OnReroll
                        })
                    end)
                },
                Overlay = {
                    scope:KeyOf(stylingContent, "Overlay"),

                    SetBonusLabels = scope:Computed(function(use, scope: typeof(scope))
                        if not use(upgradeStates.HasSets) then
                            return
                        end
                        if use(props.Confirmed) or not use(buttonStates.HoveringOrSelected) then
                            return
                        end

                        local stack = use(upgradeStates.Stack) or 0
                        if stack > 0 then
                            return
                        end

                        local labels = scope:ForPairs(
                            scope:StableKeys(upgradeStates.Sets),
                            function(use, scope: typeof(scope), index: number)
                                local setStates = scope:SetProcessor({
                                    Set = scope:KeyOf(upgradeStates.Sets, index)
                                })

                                return index,
                                    scope:Computed(function(use, scope: typeof(scope))
                                        if use(setStates.HasBonusNextUpgrade) then
                                            return scope:SetBonusLabel({
                                                SetStates = setStates,
                                                UpgradeKey = setStates.NextBonusKey,
                                                LayoutOrder = index
                                            })
                                        end
                                    end)
                            end
                        )
                        local hasLabels = scope:Computed(function(use, scope: typeof(scope))
                            for _, label in use(labels) do
                                if use(label) ~= nil then
                                    return true
                                end
                            end
                            return false
                        end)

                        return scope:Computed(function(use, scope: typeof(scope))
                            if use(hasLabels) then
                                return scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Position = UDim2.new(0.5, 0, 0, -24),
                                    AnchorPoint = Vector2.new(0.5, 1),
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 8),

                                    [Children] = labels
                                })
                            end
                        end)
                    end),
                    PlayerIcons = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPlayers) then
                            return scope:StyledBlock({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Position = UDim2.new(1, -8, 0, 8),
                                AnchorPoint = Vector2.xAxis,
                                FillDirection = Enum.FillDirection.Vertical,
                                Padding = UDim.new(0, -12),
                                Wraps = true,
                                ZIndex = 100,

                                Content = {
                                    scope:New "UIPadding" {
                                        PaddingLeft = UDim.new(0, 6),
                                        PaddingRight = UDim.new(0, 6),
                                        PaddingTop = UDim.new(0, 4),
                                        PaddingBottom = UDim.new(0, 4)
                                    },
                                    scope:ForPairs(
                                        scope:StableKeys(props.Players),
                                        function(use, scope: typeof(scope), index: number)
                                            local player = scope:KeyOf(props.Players, index)

                                            return index,
                                                scope:PlayerIcon({
                                                    Size = UDim2.fromOffset(36, 36),
                                                    Player = player,
                                                    Response = true,

                                                    [Keys.Tooltip] = false
                                                })
                                        end
                                    )
                                }
                            })
                        end
                    end)
                }
            })
        }
    })))
end
