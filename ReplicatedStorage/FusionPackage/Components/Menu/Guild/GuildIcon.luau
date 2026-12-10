local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GuildProcessor = require(Package.Components.Processors.Guild)
local StyledFrame = require(Package.Components.Menu.Guild.Frame)
local Components = {
    StyledFrame = StyledFrame
}

type Properties = StyledFrame.Properties & {
    GuildStates: GuildProcessor.State?,
    Image: Fusion.UsedAs<string>?,
    Color: Fusion.UsedAs<Color3>?,
    Colored: Fusion.UsedAs<boolean>?,
    Loaded: Fusion.Value<boolean>?,
    [any]: any
}
local DefaultProperties = {
    Size = UDim2.fromOffset(100, 100),
    CornerRadius = UDim.new(0, 8)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local guildStates = props.GuildStates or {}

    local isColored = scope:Fallback(props.Colored, guildStates.ColoredImage)
    local guildColor = scope:Fallback(props.Color, guildStates.HighlightColor)

    return scope:StyledFrame(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {},
            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Crop,
                Image = scope:Fallback(props.Image, guildStates.Image, ""),
                ImageColor3 = scope:Spring(
                    scope:Switch(isColored)({
                        Default = Colors.White,
                        [true] = guildColor
                    }),
                    25
                ),

                [Keys.IsLoaded] = props[Keys.IsLoaded],

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    }))
end
