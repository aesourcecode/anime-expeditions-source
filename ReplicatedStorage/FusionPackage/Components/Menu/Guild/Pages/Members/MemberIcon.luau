local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local GuildMemberProcessor = require(Package.Components.Processors.Guild.GuildMember)
local StyledFrame = require(Package.Components.Menu.Guild.Frame)
local Components = {
    StyledFrame = StyledFrame
}

type Properties = StyledFrame.Properties & {
    MemberStates: GuildMemberProcessor.State,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local memberStates = props.MemberStates

    return scope:StyledFrame(Utils.merge(props, {
        Size = props.Size or UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.Black,
        BackgroundTransparency = 0.5,
        StrokeColor3 = Colors.DarkGray,
        StrokeTransparency = 0,
        CornerRadius = UDim.new(0, 6),

        [Children] = {
            props[Children],

            scope:New "UIAspectRatioConstraint" {},

            scope:New "ImageLabel" {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Crop,
                Image = scope:Fallback(memberStates.Thumbnail, ""),

                [Children] = scope:New "UICorner" {
                    CornerRadius = props.CornerRadius
                }
            }
        }
    }))
end
