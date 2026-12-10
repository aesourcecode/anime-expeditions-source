local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local IconList = require(script.IconList)
local Image = require(Package.Components.Base.Image)
local StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Icon = keyof<typeof(IconList)>
export type Properties = StyledTextLabel.Properties & Image.Properties & {
    Icon: Fusion.UsedAs<Icon>,
    Filled: Fusion.UsedAs<boolean>?,
    Gradient: Fusion.UsedAs<ColorSequence>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromOffset(32, 32),
    StrokeThickness = 0,
    TextXAlignment = Enum.TextXAlignment.Center,
    TextYAlignment = Enum.TextYAlignment.Center,
    TextScaled = true,
    AutoLocalize = false
}
local iconFontFamily = "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    return scope:Frame(Utils.merge(props, {
        [Children] = {
            scope:StyledTextLabel(Utils.merge(props, {
                Size = UDim2.fromScale(1, 1),
                Position = UDim2.fromScale(-0.025, -0.025),
                AnchorPoint = Vector2.zero,
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local icon = use(props.Icon) or ""
                    local output = `<font family="{iconFontFamily}">{icon}</font>`

                    local isFilled = use(props.Filled)
                    if isFilled then
                        output = `<b>{output}</b>`
                    end
                    return output
                end),
                TextTransparency = props.ImageTransparency,
                TextColor3 = props.ImageColor3,
                TextGradient = props.Gradient
            }))
        }
    }))
end
