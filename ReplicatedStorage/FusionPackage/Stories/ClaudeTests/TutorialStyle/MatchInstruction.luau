local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Background = require(Package.Components.Prompts.Styling.Background),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer),
    Stroke = require(Package.Components.Base.Stroke),
    DarkTag = require(Package.Components.Labels.DarkTag)
}

export type Properties = {
    Title: Fusion.UsedAs<string>,
    Context: Fusion.UsedAs<string>?,
    Text: Fusion.UsedAs<string>,
    -- Lesson parts in order (select then place, select then upgrade); the active one is
    -- highlighted.
    Phases: { string }?,
    ActivePhase: Fusion.UsedAs<number>?,
    Footer: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    Width: number?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    Scale: Fusion.UsedAs<number>?
}

const BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)
const META_FONT = Font.fromName("Montserrat", Enum.FontWeight.Bold)

-- In-match lesson card in the game's prompt window style.
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local gradient = scope:Fallback(props.Gradient, Colors.Gradients.Yellow)
    local brightGradient = scope:Output(Utils.overlayGradient, gradient, Colors.White, 0.5)
    local hasContext = scope:IsValid(props.Context, "string")
    local hasFooter = scope:IsValid(props.Footer, "string")

    local function phaseTile(index: number, label: string)
        local active = scope:Computed(function(use)
            return (use(props.ActivePhase) or 1) == index
        end)
        local done = scope:Computed(function(use)
            return (use(props.ActivePhase) or 1) > index
        end)
        return scope:StyledBlock({
            Name = "Phase" .. index,
            Size = UDim2.fromOffset(0, 72),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 2),
            LayoutOrder = index * 2,

            Content = {
                Status = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = scope:Computed(function(use)
                        if use(active) then
                            return `Step {index} · Now`
                        end
                        return if use(done) then `Step {index} · Done` else `Step {index}`
                    end),
                    TextSize = 18,
                    FontFace = META_FONT,
                    TextGradient = scope:Switch(active)({
                        [true] = brightGradient,
                        [false] = Colors.Gradients.White
                    }),
                    TextTransparency = scope:Switch(active)({
                        [true] = 0,
                        [false] = 0.25
                    }),
                    LayoutOrder = 1
                }),
                Label = scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = label,
                    TextSize = 22,
                    TextTransparency = scope:Switch(active)({
                        [true] = 0,
                        [false] = 0.25
                    }),
                    LayoutOrder = 2
                })
            },
            Styling = {
                scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundColor3 = Colors.DarkerGray,

                    [Children] = scope:New "UICorner" {
                        CornerRadius = UDim.new(0, 6)
                    }
                },
                scope:Stroke({
                    Thickness = scope:Switch(active)({
                        [true] = 3,
                        [false] = 2
                    }),
                    Inset = 2,
                    Color = scope:Switch(active)({
                        [true] = Colors.White,
                        [false] = Colors.DarkGray
                    }),
                    CornerRadius = UDim.new(0, 6),

                    [Children] = scope:Computed(function(use, scope: typeof(scope))
                        if use(active) then
                            return scope:New "UIGradient" {
                                Color = gradient,
                                Rotation = 90
                            }
                        end
                    end)
                })
            },
            [Children] = scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            }
        })
    end

    local middle = nil
    if props.Phases then
        local row = {}
        for index, label in props.Phases do
            row["Phase" .. index] = phaseTile(index, label)
            if index < #props.Phases then
                row["Arrow" .. index] = scope:New "ImageLabel" {
                    Size = UDim2.fromOffset(26, 26),
                    BackgroundTransparency = 1,
                    Image = Images.Icons_26px.RightArrow,
                    LayoutOrder = index * 2 + 1,

                    [Children] = scope:New "UIGradient" {
                        Color = brightGradient,
                        Rotation = 90
                    }
                }
            end
        end
        middle = scope:Block({
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 10),
            LayoutOrder = 3,

            [Children] = row
        })
    end

    return scope:StyledBlock({
        Name = "Instruction",
        Size = UDim2.fromOffset(props.Width or 560, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,

        Content = {
            Header = scope:PromptHeader({
                Text = props.Title,
                Gradient = gradient
            }),
            Body = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingTop = UDim.new(0, 16),
                        PaddingBottom = UDim.new(0, 16),
                        PaddingLeft = UDim.new(0, 20),
                        PaddingRight = UDim.new(0, 20)
                    },
                    Text = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = UDim.new(0, 4),
                        LayoutOrder = 1,

                        [Children] = {
                            Context = scope:Computed(function(use, scope: typeof(scope)): Instance?
                                if not use(hasContext) then
                                    return nil
                                end
                                return scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = props.Context,
                                    TextSize = 20,
                                    FontFace = META_FONT,
                                    TextGradient = brightGradient,
                                    TextWrapped = true,
                                    TextXAlignment = Enum.TextXAlignment.Center,
                                    LayoutOrder = 1
                                })
                            end),
                            Description = scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.Text,
                                TextSize = 22,
                                FontFace = BODY_FONT,
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Center,
                                LayoutOrder = 2
                            })
                        }
                    }),
                    Middle = middle
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope)): Instance?
                if not use(hasFooter) then
                    return nil
                end
                return scope:PromptFooter({
                    Content = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Footer,
                        TextSize = 20,
                        FontFace = BODY_FONT,
                        TextTransparency = 0.25,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Center
                    })
                })
            end)
        },
        Styling = {
            scope:Background({})
        },
        Overlay = {
            Paused = scope:DarkTag({
                Position = UDim2.new(1, -12, 0, 12),
                AnchorPoint = Vector2.new(1, 0),
                Text = "Paused",
                TextSize = 18,
                FontFace = META_FONT,
                Content = scope:New "ImageLabel" {
                    Size = UDim2.fromOffset(20, 20),
                    BackgroundTransparency = 1,
                    Image = Images.Icons_26px.Pause,
                    LayoutOrder = -1
                }
            })
        },
        [Children] = scope:New "UIScale" {
            Scale = props.Scale or scope:DeviceScale()
        }
    })
end
