local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    UserThumbnailFromUserID = require(Package.Components.Processors.UserThumbnailFromUserID)
}

type Properties = {
    Player: Fusion.UsedAs<Player?>,
    UserId: Fusion.UsedAs<number>?,
    BackgroundColor3: Fusion.UsedAs<Color3>?,
    BackgroundTransparency: Fusion.UsedAs<number>?,
    ImageTransparency: Fusion.UsedAs<number>?,
    ThumbnailSize: Fusion.UsedAs<Enum.ThumbnailSize>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local userId = scope:Fallback(props.UserId, scope:PropertyOf(props.Player, "UserId"))
    local userThumbnail = scope:UserThumbnailFromUserID(userId, props.ThumbnailSize)

    return scope:New "ImageLabel" {
        Size = props.Size,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        BackgroundColor3 = props.BackgroundColor3 or Colors.DarkerGray,
        Image = scope:Fallback(userThumbnail, ""),
        ImageTransparency = props.ImageTransparency,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        [Keys.Tooltip] = props[Keys.Tooltip],
        [Keys.TooltipPosition] = props[Keys.TooltipPosition],

        [Children] = {
            props[Children]
        }
    }
end
