local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local ProfileProcessor = require(Package.Components.Processors.Profile)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    ModelDisplay = require(Package.Components.Base.ModelDisplay),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    CanScroll = require(Package.Components.Processors.CanScroll),
    EmoteProcessor = require(Package.Components.Processors.Asset.Emote),
    EmoteWheelPrompt = require(Package.Components.Prompts.EmoteWheel)
}
type Properties = {
    ProfileStates: ProfileProcessor.State,
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8),
    Gradient = Colors.Gradients.BrightBlue
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local profileStates = props.ProfileStates

    -- States
    local selectedPage = scope:GetState("ProfilePage", "Profile")
    local selectedEmote = scope:Value()

    local emoteStates = scope:EmoteProcessor({
        Asset = selectedEmote
    })

    -- Styling
    local intro = scope:Intro(12)
    local modelIntro = scope:Intro(12)
    local component = scope:GetState("ProfileComponent")
    local inputPosition = scope:Spring(scope:InputPosition(component), 60)

    local gradient = emoteStates.Gradient
    local hasGradient = scope:Switch(gradient)({
        [Colors.Gradients.White] = false,
        Default = true
    })

    scope:Observer(emoteStates.Animation):onChange(function()
        modelIntro:setPosition(0)
    end)

    -- Functions
    local function back()
        selectedPage:set("Profile")
    end
    local function viewWheel()
        scope:EmoteWheelPrompt({
            Editing = true,
            OnSelect = function(slotIndex: number)
                Actions.UnequipEmoteFromSlotIndex(slotIndex)
            end
        })
    end
    local function equipEmote()
        if peek(emoteStates.Equipped) then
            Actions.UnequipEmoteFromSlotIndex(peek(emoteStates.EquippedIndex))
        else
            scope:EmoteWheelPrompt({
                Equipping = true,
                OnSelect = function(slotIndex: number)
                    Actions.EquipEmote(peek(emoteStates.Asset), slotIndex)
                end
            })
        end
    end

    return {
        Title = "Emotes",

        Content = {
            Body = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 24),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 8),
                        PaddingLeft = UDim.new(0, 8),
                        PaddingRight = UDim.new(0, 8)
                    },
                    Left = scope:Block({
                        Size = UDim2.new(0, 360, 1, 0),
                        AutomaticSize = Enum.AutomaticSize.None,
                        VerticalAlignment = Enum.VerticalAlignment.Bottom,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 24),
                                PaddingBottom = UDim.new(0, 24)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Previewing Emote",
                                TextSize = 22,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true
                            }),
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = scope:Fallback(emoteStates.Name, "No Emote"),
                                TextSize = 32,
                                TextGradient = scope:ScrollingGradient({
                                    ColorSequence = gradient,
                                    Disabled = scope:Not(hasGradient)
                                }),
                                GradientRotation = scope:Switch(hasGradient)({
                                    [false] = 90,
                                    [true] = 0
                                }),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                TextWrapped = true,
                                LayoutOrder = 10
                            })
                        }
                    }),
                    Right = scope:StyledBlock({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        Content = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Emotes = scope:AssetGrid({
                                Size = UDim2.new(1, -4, 1, 0),
                                AssetType = "Emote",
                                SelectedID = selectedEmote,
                                Gradient = profileStates.Gradient,
                                SlotSize = 132,

                                [Children] = {
                                    scope:New "UIPadding" {
                                        PaddingTop = scope:Lerp(UDim.new(0, 48), UDim.new(0, 16), intro),
                                        PaddingBottom = UDim.new(0, 16),
                                        PaddingLeft = UDim.new(0, 16)
                                    }
                                }
                            })
                        },
                        Styling = scope:New "Frame" {
                            Size = UDim2.fromScale(1, 1),
                            BackgroundColor3 = Colors.Black,
                            BackgroundTransparency = 0.5,

                            [Children] = scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 8)
                            }
                        },
                        Overlay = scope:Stroke({
                            Thickness = 3,
                            Inset = 3,
                            Transparency = 0.5,
                            CornerRadius = UDim.new(0, 8)
                        }),

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            })
        },
        Footer = {
            Back = scope:PrimaryButton({
                Size = UDim2.fromScale(0, 1),
                Text = "Back",
                TextSize = 24,
                Gradient = Colors.Gradients.Grey,

                [OnEvent("Activated")] = back
            }),
            Equip = scope:PrimaryButton({
                Size = UDim2.fromScale(0, 1),
                Text = scope:Switch(emoteStates.Owned)({
                    [false] = "Locked",
                    [true] = scope:Switch(emoteStates.Equipped)({
                        [false] = "Equip",
                        [true] = "Unequip"
                    })
                }),
                TextSize = 24,
                Gradient = scope:Switch(emoteStates.Equipped)({
                    [false] = Colors.Gradients.Green,
                    [true] = Colors.Gradients.Red
                }),
                Disabled = scope:Not(emoteStates.Owned),
                LayoutOrder = 10,

                [OnEvent("Activated")] = equipEmote,

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Custom,
                    GrowRatio = 2
                }
            }),
            View = scope:PrimaryButton({
                Size = UDim2.fromScale(0, 1),
                Text = "Emote Wheel",
                TextSize = 24,
                Gradient = props.Gradient,
                LayoutOrder = 20,

                [OnEvent("Activated")] = viewWheel
            })
        },
        Styling = {
            Character = scope:ModelDisplay({
                Size = UDim2.fromScale(0.5, 1),
                Position = UDim2.fromScale(0, 0),
                AnchorPoint = Vector2.new(0.2, 0.1),
                Model = profileStates.Model,
                CameraDistance = 12.5,
                CameraOffset = Vector3.new(0, 0.75, 0),
                CameraRotation = scope:Computed(function(use, scope: typeof(scope))
                    local inputPosition = use(inputPosition) or Vector2.zero
                    return -0.5 + inputPosition.X * -0.75
                end),
                Animation = emoteStates.Animation,
                IntroSpring = modelIntro,
                ZIndex = 10000
            })
        }
    }
end
