local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    LabeledBar = require(Package.Components.Base.Bar.Labeled),
    Icon_26px = require(Package.Components.Icons.Icon_26px)
}

type Properties = Block.Properties
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(560, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 16),
    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Computed(function(use, scope: typeof(scope))
        if use(Shared.HasAbilityInput) then
            -- States
            local states = {
                Title = scope:KeyOf(Shared.AbilityInput, "Title"),
                Description = scope:KeyOf(Shared.AbilityInput, "Description"),
                EndTime = scope:KeyOf(Shared.AbilityInput, "EndTime")
            }
            local hasTitle = scope:IsValid(states.Title)
            local hasEndTime = scope:IsValid(states.EndTime)

            -- Styling
            local osClock = scope:OsClock(false)
            local gradient = props.Gradient

            return scope:Block(Utils.merge(props, {
                [Children] = {
                    scope:StyledBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = props.AutomaticSize,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = props.HorizontalAlignment,
                        VerticalAlignment = props.VerticalAlignment,
                        Padding = props.Padding,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 16),
                                PaddingBottom = UDim.new(0, 16),
                                PaddingLeft = UDim.new(0, 32),
                                PaddingRight = UDim.new(0, 32)
                            },
                            scope:Block({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                HorizontalAlignment = props.HorizontalAlignment,
                                VerticalAlignment = props.VerticalAlignment,
                                Padding = props.Padding,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    },
                                    Text = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasTitle) then
                                            return
                                        end

                                        return scope:Block({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = props.AutomaticSize,
                                            HorizontalAlignment = props.HorizontalAlignment,

                                            [Children] = {
                                                Title = scope:GlowTextLabel({
                                                    AutomaticSize = Enum.AutomaticSize.XY,
                                                    Text = states.Title,
                                                    TextSize = 28,
                                                    TextGradient = gradient,
                                                    GradientRotation = 90
                                                }),
                                                Description = scope:StyledTextLabel({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Text = states.Description,
                                                    TextSize = 20,
                                                    TextTransparency = 0.25,
                                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                    TextWrapped = true,
                                                    TextXAlignment = scope:Switch(props.HorizontalAlignment)({
                                                        Default = Enum.TextXAlignment.Center,
                                                        [Enum.HorizontalAlignment.Left] = Enum.TextXAlignment.Left,
                                                        [Enum.HorizontalAlignment.Right] = Enum.TextXAlignment.Right
                                                    }),
                                                    LayoutOrder = 10
                                                })
                                            }
                                        })
                                    end),
                                    Timer = scope:Computed(function(use, scope: typeof(scope))
                                        if not use(hasEndTime) then
                                            return
                                        end

                                        local now = Shared.GameStates.GameTime
                                        local startTime = scope:Computed(function(use)
                                            local endTime = use(states.EndTime)
                                            return peek(now) or 0
                                        end)
                                        local duration = scope:Computed(function(use, scope: typeof(scope))
                                            local startTime = use(startTime)
                                            local endTime = use(states.EndTime) or startTime
                                            return endTime - startTime
                                        end)
                                        local timeLeft = scope:Computed(function(use, scope: typeof(scope))
                                            local now = use(now) or use(startTime)
                                            local endTime = use(states.EndTime) or now
                                            return math.max(endTime - now, 0)
                                        end)

                                        return scope:LabeledBar({
                                            Size = UDim2.new(1, 0, 0, 10),
                                            Gradient = gradient,
                                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                                local duration = use(duration)
                                                local startTime = use(startTime)
                                                local now = use(now) or startTime
                                                return 1 - (now - startTime) / duration
                                            end),
                                            Text = scope:Output(string.format, "Auto-canceling in %is", timeLeft),
                                            TextSize = 20,
                                            HorizontalAlignment = props.HorizontalAlignment,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            LayoutOrder = 10
                                        })
                                    end)
                                }
                            }),
                            Cancel = scope:PrimaryButton({
                                Size = UDim2.fromOffset(56, 0),
                                Gradient = Colors.Gradients.Grey,
                                Icon = Images.Icons_26px.Close,
                                TextSize = 22,
                                LayoutOrder = 20,

                                [Keys.Tooltip] = "Cancel",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = Actions.CancelAbilityInput,

                                [Children] = scope:New "UIFlexItem" {
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                }
                            })
                        },
                        Styling = {
                            scope:Frame({
                                Size = UDim2.new(1, 120, 1, 0),
                                Position = UDim2.fromScale(0.5, 0),
                                AnchorPoint = Vector2.new(0.5, 0),
                                BackgroundColor3 = Colors.Black,
                                BackgroundTransparency = 0.5,
                                ZIndex = 100,

                                [Children] = scope:New "UIGradient" {
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.2, 0),
                                        NumberSequenceKeypoint.new(0.8, 0),
                                        NumberSequenceKeypoint.new(1, 1)
                                    })
                                }
                            }),
                            scope:Frame({
                                Size = UDim2.new(1, 120, 1, -6),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                BackgroundTransparency = scope:Computed(function(use)
                                    local osClock = use(osClock) or 0
                                    local alpha = osClock * 1 % 1
                                    return math.lerp(0.9, 0.75, math.sin(alpha * math.pi))
                                end),
                                ZIndex = 100,

                                [Children] = scope:New "UIGradient" {
                                    Color = gradient,
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.2, 0),
                                        NumberSequenceKeypoint.new(0.8, 0),
                                        NumberSequenceKeypoint.new(1, 1)
                                    })
                                }
                            })
                        }
                    })
                }
            }))
        end
    end)
end
