local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ProfileBannerProcessor = require(Package.Components.Processors.Asset.ProfileBanner)
}

type Properties = {
    BannerStates: ProfileBannerProcessor.State?,
    AssetStates: AssetDataProcessor.State,

    DisplayType: Fusion.UsedAs<"Hotbar" | "Inventory" | "Labeled" | "Textless">,
    Selected: Fusion.UsedAs<boolean>,
    Disabled: Fusion.UsedAs<boolean>?,
    Fusing: Fusion.UsedAs<boolean>?,
    Claimed: Fusion.UsedAs<boolean>?,
    Animated: Fusion.UsedAs<boolean>?,
    Hidden: Fusion.UsedAs<boolean>?,

    UIScale: Fusion.Spring<number>,
    ViewportScale: Fusion.Spring<number>,
    InnerChildren: Fusion.Child,

    [any]: any
}
local DefaultProperties: Properties = {
    HoverSpring = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- Viewport/Model
    local bannerStates = props.BannerStates or scope:ProfileBannerProcessor(props)
    local _showObtainments = scope:IsInvalid(props[OnEvent("Activated")])

    return {
        Header = "",

        Content = {
            Viewport = scope:AssetIcon({
                Size = UDim2.fromScale(0.8, 0.8),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                AssetStates = bannerStates,
                ImageColor3 = scope:Computed(function(use, scope: typeof(scope))
                    if use(props.Disabled) then
                        return Colors.Gray
                    end
                    return Colors.White
                end),
                HideText = true,
                ZIndex = 4,

                [Children] = scope:New "UIScale" {
                    Scale = props.ViewportScale
                }
            })
        }
    }
end
