local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local TooltipFooter = require(Package.Components.Tooltips.Styling.Footer)
local TooltipHeader = require(Package.Components.Tooltips.Styling.Header)
local TooltipLabel = require(Package.Components.Tooltips.Styling.Label)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    SoftGlow = require(Package.Components.Decals.SoftGlow),
    TooltipBackground = require(Package.Components.Tooltips.Styling.Background),
    TooltipHeader = require(Package.Components.Tooltips.Styling.Header),
    TooltipLabel = require(Package.Components.Tooltips.Styling.Label),
    TooltipFooter = require(Package.Components.Tooltips.Styling.Footer)
}

export type Properties = TooltipHeader.Properties & TooltipFooter.Properties & StyledBlock.Properties & {
    Description: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    PreviewSize: Fusion.UsedAs<UDim2>?,
    PreviewContent: Fusion.Child?,
    HeaderContent: Fusion.Child?,
    FooterContent: Fusion.Child?,
    BackgroundContent: Fusion.Child?,
    Labels: Fusion.UsedAs<{ Fusion.UsedAs<TooltipLabel.Properties> }>?,
    ShowObtainments: Fusion.UsedAs<boolean>?,
    HidePreview: Fusion.UsedAs<boolean>?,
    TooltipAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    UIScale: Fusion.UsedAs<number>?
}
local DefaultProperties = {
    Size = UDim2.fromOffset(360, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Vertical,
    VerticalAlignment = Enum.VerticalAlignment.Top,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    CornerRadius = UDim.new(0, 16)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local hasDescription = scope:IsValid(props.Description)
    local hasPreviewContent = scope:IsValid(props.PreviewContent)
    local _hasFooterContent = scope:IsValid(props.FooterContent)

    local hasLabels = scope:Computed(function(use, scope: typeof(scope))
        local labels = use(props.Labels) or {}

        for _, labelProps in labels do
            local labelProps = use(labelProps)
            if labelProps and use(labelProps.Text) then
                return true
            end
        end
        return false
    end)

    -- Styling
    local intro = scope:Intro(12, 0.5)

    return scope:StyledBlock(Utils.merge(props, {
        Content = {
            Content = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingRight = UDim.new(0, 16),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Padding = props.ItemPadding or UDim.new(0, 8),
                        ZIndex = 10,

                        [Children] = {
                            props.Content,

                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            scope:TooltipHeader(Utils.merge(props, {
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                LayoutOrder = -100,

                                [Children] = props.HeaderContent
                            })),
                            Description = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasDescription) then
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = props.Description,
                                        TextSize = 18,
                                        TextTransparency = 0.35,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true
                                    })
                                end
                            end),
                            Labels = scope:Computed(function(use, scope: typeof(scope))
                                if use(hasLabels) then
                                    local isSingleLabel = scope:IsEqual(scope:Length(props.Labels), 1)
                                    local labels = scope:Fallback(props.Labels, {})

                                    return scope:Block({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        FillDirection = Enum.FillDirection.Horizontal,
                                        Padding = UDim.new(0, 4),
                                        Wraps = scope:Not(isSingleLabel),
                                        LayoutOrder = 100,

                                        [Children] = {
                                            scope:ForPairs(labels, function(
                                                use,
                                                scope: typeof(scope),
                                                index: number,
                                                labelProps: TooltipLabel.Properties
                                            )
                                                local text = labelProps.Text
                                                local hasText = scope:IsValid(text)

                                                return index,
                                                    scope:Computed(function(use, scope: typeof(scope))
                                                        if use(hasText) then
                                                            return scope:TooltipLabel(
                                                                Utils.merge(labelProps, {
                                                                    LayoutOrder = index
                                                                })
                                                            )
                                                        end
                                                    end)
                                            end)
                                        }
                                    })
                                end
                            end)
                        }
                    }),
                    Preview = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasPreviewContent) then
                            return scope:New "Frame" {
                                Size = props.PreviewSize or UDim2.fromOffset(100, 0),
                                AutomaticSize = Enum.AutomaticSize.None,
                                BackgroundTransparency = 1,
                                LayoutOrder = 10,

                                [Children] = scope:StyledBlock({
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Content = props.PreviewContent,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,

                                    Styling = {
                                        scope:Shine({
                                            Size = UDim2.fromScale(2, 2),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            Transparency = scope:Lerp(1, 0.5, intro),
                                            Gradient = scope:ScrollingGradient({
                                                ColorSequence = props.Gradient
                                            }),
                                            GradientRotation = 45,
                                            ZIndex = -110
                                        }),
                                        scope:SoftGlow({
                                            Size = UDim2.fromScale(2, 2),
                                            Position = UDim2.fromScale(0.5, 0.5),
                                            AnchorPoint = Vector2.new(0.5, 0.5),
                                            ImageTransparency = scope:Lerp(1, 0.5, intro),
                                            ZIndex = -150,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:ScrollingGradient({
                                                    ColorSequence = props.Gradient
                                                }),
                                                Rotation = 45
                                            }
                                        })
                                    }
                                })
                            }
                        end
                    end)
                }
            }),
            Footer = scope:TooltipFooter({
                Inputs = props.Inputs,
                Content = props.FooterContent,
                ShowObtainments = props.ShowObtainments
            })
        },
        Styling = {
            props.Styling,

            scope:TooltipBackground({
                Gradient = props.Gradient,
                Shiny = props.Shiny,

                [Children] = props.BackgroundContent
            })
        },

        [Children] = {
            props[Children],

            scope:New "UIScale" {
                Scale = props.UIScale or scope:DeviceScale()
            }
        }
    }))
end
