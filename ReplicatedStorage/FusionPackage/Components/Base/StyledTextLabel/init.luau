local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    AutomaticSize: Fusion.UsedAs<Enum.AutomaticSize>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    Text: Fusion.UsedAs<string>?,
    TextColor3: Fusion.UsedAs<Color3>?,
    TextTransparency: Fusion.UsedAs<number>?,
    TextSize: Fusion.UsedAs<number>?,
    TextScaled: Fusion.UsedAs<boolean>?,
    TextWrapped: Fusion.UsedAs<boolean>?,
    TextTruncate: Fusion.UsedAs<Enum.TextTruncate>?,
    RichText: Fusion.UsedAs<boolean>?,
    FontFace: Fusion.UsedAs<Font>?,
    Font: Fusion.UsedAs<Enum.Font>?,
    AutoLocalize: Fusion.UsedAs<boolean>?,
    TextXAlignment: Fusion.UsedAs<Enum.TextXAlignment>?,
    TextYAlignment: Fusion.UsedAs<Enum.TextYAlignment>?,
    MaxVisibleGraphemes: Fusion.UsedAs<number>?,
    LineHeight: Fusion.UsedAs<number>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,

    TextGradient: Fusion.UsedAs<ColorSequence>?,
    GradientRotation: Fusion.UsedAs<number>?,
    GradientTransparency: Fusion.UsedAs<NumberSequence>?,
    StrokeColor: Fusion.UsedAs<Color3>?,
    StrokeGradient: Fusion.UsedAs<ColorSequence>?,
    StrokeGradientRotation: Fusion.UsedAs<number>?,
    StrokeTransparency: Fusion.UsedAs<number>?,
    StrokeThickness: Fusion.UsedAs<number>?,
    StrokeThicknessAmplifier: Fusion.UsedAs<number>?,
    StrokeSizingMode: Fusion.UsedAs<Enum.StrokeSizingMode>?,
    LineJoinMode: Fusion.UsedAs<Enum.LineJoinMode>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State)

    local textSize = props.TextSize or Constants.TextDefaults.TextSize
    local textGradient = props.TextGradient or not props.TextWrapped and Colors.Gradients.SolidWhite or nil
    local hasTextGradient = props.TextGradient ~= nil or props.GradientTransparency ~= nil

    local strokeThickness = scope:Computed(function(use, scope: typeof(scope))
        local thickness = use(props.StrokeThickness)
        if thickness then
            return thickness
        end

        local textSize = use(textSize)
        local strokeThicknessAmplifier = use(props.StrokeThicknessAmplifier) or 1
        return math.max(textSize / 12, 2.5) * strokeThicknessAmplifier
    end)
    local isStrokeless = scope:IsEqual(strokeThickness, 0)

    return scope:New "TextLabel" {
        Size = props.Size or UDim2.new(),
        AutomaticSize = props.AutomaticSize,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Rotation = props.Rotation,
        AutoLocalize = props.AutoLocalize,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        BackgroundColor3 = props.BackgroundColor3,
        Text = scope:Fallback(props.Text, ""),
        TextColor3 = props.TextColor3 or Constants.TextDefaults.TextColor3,
        TextTransparency = props.TextTransparency,
        TextSize = textSize,
        TextScaled = props.TextScaled,
        FontFace = props.FontFace or Font.fromName("FredokaOne"),
        Font = props.Font,
        TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Center,
        TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center,
        TextWrapped = props.TextWrapped,
        TextTruncate = props.TextTruncate,
        RichText = if props.RichText ~= false then true else false,
        MaxVisibleGraphemes = props.MaxVisibleGraphemes,
        LineHeight = props.LineHeight,
        Visible = props.Visible,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,

        [Fusion.Out("Text")] = props[Fusion.Out("Text")],
        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props[Children],

            UIStroke = scope:Computed(function(use, scope: typeof(scope))
                if not use(isStrokeless) then
                    local strokeColor = props.StrokeColor or Colors.Black
                    local isStrokeBlack = scope:IsEqual(strokeColor, Colors.Black)

                    return scope:New "UIStroke" {
                        Color = strokeColor,
                        Thickness = strokeThickness,
                        Transparency = props.StrokeTransparency or 0,
                        LineJoinMode = props.LineJoinMode,
                        StrokeSizingMode = props.StrokeSizingMode,

                        [Children] = scope:Computed(function(use, scope: typeof(scope))
                            if not use(isStrokeBlack) then
                                return scope:New "UIGradient" {
                                    Color = props.StrokeGradient,
                                    Rotation = props.StrokeGradientRotation
                                }
                            end
                        end)
                    }
                end
            end),
            if hasTextGradient
                then scope:New "UIGradient" {
                    Color = textGradient,
                    Transparency = props.GradientTransparency,
                    Rotation = props.GradientRotation or 90
                }
                else nil
        }
    }
end
