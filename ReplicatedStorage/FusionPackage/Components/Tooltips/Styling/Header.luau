local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = Block.Properties & {
    Title: Fusion.UsedAs<string>,
    Subtitle: Fusion.UsedAs<string>?,
    TitleTextSize: Fusion.UsedAs<number>?,
    TitleGradient: Fusion.UsedAs<ColorSequence>?,
    TitleGradientRotation: Fusion.UsedAs<number>?,
    SubtitleGradient: Fusion.UsedAs<ColorSequence>?,
    SubtitleGradientRotation: Fusion.UsedAs<number>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local hasSubtitle = scope:IsValid(props.Subtitle, "string")

    return scope:Block(Utils.merge(props, {
        FillDirection = Enum.FillDirection.Horizontal,

        [Children] = {
            props[Children],

            scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Title = scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = props.Title,
                        TextSize = props.TitleTextSize or 24,
                        TextGradient = props.TitleGradient,
                        GradientRotation = props.TitleGradientRotation,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextWrapped = true
                    }),
                    Subtitle = scope:Computed(function(use, scope: typeof(scope))
                        if use(hasSubtitle) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = props.Subtitle,
                                TextSize = 18,
                                TextGradient = props.SubtitleGradient,
                                GradientRotation = props.SubtitleGradientRotation or 0,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = Enum.TextXAlignment.Left
                            })
                        end
                    end)
                }
            })
        }
    }))
end
