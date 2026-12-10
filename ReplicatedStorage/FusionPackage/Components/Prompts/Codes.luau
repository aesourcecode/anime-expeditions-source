local Players = game:GetService("Players")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    DarkTag = require(Package.Components.Labels.DarkTag),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    IsInGroup = require(Package.Components.Processors.IsInGroup),
    PromptMenu = require(Package.Components.Base.Prompt.Menu)
}

type Properties = {
    [any]: any
}
local DefaultProperties = {
    CornerRadius = Constants.CornerRadius.Menu,
    Gradient = Colors.Gradients.Green
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    -- States
    local textInput = scope:Value("")
    local groupId = Dependencies.Information.GroupId
    local isInGroup = scope:IsInGroup(Players.LocalPlayer, groupId)
    local isBusy = scope:Value(false)

    local isEmpty = scope:Computed(function(use, scope: typeof(scope))
        local textInput = use(textInput) or ""
        local toCheck = string.gsub(textInput, " ", "")
        return toCheck == ""
    end)

    -- Styling
    local intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Actions
    local function redeemCode()
        isBusy:set(true)
        Actions.RedeemCode(peek(textInput))
        isBusy:set(false)
    end
    local function promptJoinGroup()
        isBusy:set(true)
        Actions.PromptJoinGroup(peek(groupId))
        isBusy:set(false)
    end

    scope:PromptMenu({
        Size = UDim2.fromOffset(640, 360),
        AutomaticSize = Enum.AutomaticSize.None,
        BackgroundTransparency = 1,
        Title = "Codes",
        HeaderHeight = 64,
        Gradient = gradient,
        SinkInput = false,

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,

            [Children] = {
                scope:Block({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Center,
                    Padding = UDim.new(0, 16),

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 32),
                            PaddingRight = UDim.new(0, 32)
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Join the official Discord server and Roblox group for exclusive codes!",
                            TextSize = 24,
                            TextTransparency = 0.25,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            TextWrapped = true
                        }),
                        scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Redeem codes for AMAZING rewards!",
                            TextSize = 28,
                            TextGradient = scope:ScrollingGradient({
                                ColorSequence = props.Gradient
                            }),
                            GradientRotation = 0,
                            TextXAlignment = Enum.TextXAlignment.Center,
                            TextWrapped = true
                        }),
                        scope:TextBox({
                            Size = UDim2.new(1, 0, 0, 56),
                            Text = textInput,
                            TextSize = 24,
                            PlaceholderText = "Enter Code...",
                            LayoutOrder = 10
                        })
                    }
                }),
                scope:StyledBlock({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    FillDirection = Enum.FillDirection.Horizontal,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 8),
                            PaddingLeft = UDim.new(0, 8),
                            PaddingRight = UDim.new(0, 8)
                        },
                        Redeem = scope:PrimaryButton({
                            Size = UDim2.new(0.5, -4, 0, 64),
                            Text = "Redeem Code",
                            TextSize = 24,
                            Gradient = Colors.Gradients.Green,
                            Disabled = scope:Or(isEmpty, isBusy),

                            [OnEvent("Activated")] = redeemCode,

                            [Children] = scope:New "UISizeConstraint" {
                                MaxSize = Vector2.new(320, math.huge)
                            }
                        }),
                        Group = scope:Computed(function(use, scope: typeof(scope))
                            if use(isInGroup) == false then
                                local button = scope:Value()
                                local _buttonStates = scope:ButtonStates(button, 25, 1)

                                local intro = scope:Intro(12)
                                local gradient = scope:ScrollingGradient({
                                    ColorSequence = scope:Output(Utils.overlay, props.Gradient),
                                    Keypoints = 3,
                                    StepTime = 1 / 25
                                })
                                local rotation = scope:Spring(scope:Value(0), 15)

                                table.insert(
                                    scope,
                                    task.spawn(function()
                                        while true do
                                            task.wait(1)
                                            rotation:addVelocity(if math.random() < 0.5 then 180 else -180)
                                        end
                                    end)
                                )

                                return button:set(scope:PrimaryButton({
                                    Size = scope:Lerp(UDim2.new(0.25, -4, 0, 64), UDim2.new(0.5, -4, 0, 64), intro),
                                    Text = "Join Group",
                                    TextSize = 24,
                                    Gradient = gradient,
                                    Disabled = isBusy,
                                    LayoutOrder = 10,

                                    [OnEvent("Activated")] = promptJoinGroup,

                                    [Children] = scope:DarkTag({
                                        Position = UDim2.fromScale(0.5, 0),
                                        Rotation = scope:Lerp(15, rotation, intro),
                                        AnchorPoint = scope:Lerp(Vector2.new(0.5, 0), Vector2.new(0.5, 0.6), intro),
                                        Text = "Earn FREE Rewards!",
                                        TextSize = 18,
                                        Gradient = gradient,
                                        TextGradient = gradient,
                                        VerticalPadding = UDim.new(0, 6)
                                    })
                                }))
                            end
                        end)
                    },
                    Styling = scope:RoundFrame({
                        CornerRadius = props.CornerRadius,
                        CornerPosition = Vector2.new(0.5, 1),
                        BackgroundColor3 = Colors.DarkerGray
                    })
                })
            }
        })
    })
    return scope
end
