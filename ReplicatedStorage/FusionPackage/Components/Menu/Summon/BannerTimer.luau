local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    MultiLabeledBar = require(Package.Components.Base.Bar.MultiLabeled),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    BannerProcessor = require(Package.Components.Processors.Banner)
}

type Properties = {
    BannerID: Fusion.UsedAs<string>?,

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local osTime = scope:ServerTime()
    local bannerInfo = scope:BannerProcessor({
        Banner = props.BannerID
    })

    return scope:MultiLabeledBar({
        Size = props.Size or UDim2.new(1, 0, 0, 14),
        Gradient = bannerInfo.Gradient,
        Progress = scope:Computed(function(use, scope: typeof(scope))
            local refreshTime = use(bannerInfo.RefreshTime) or 60 * 60
            local osTime = use(osTime)
            local timeLeft = refreshTime - osTime % refreshTime
            return timeLeft / refreshTime
        end),
        Labels = {
            [1] = {
                Text = "Banner Change",
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            },
            [2] = {
                Text = scope:Computed(function(use, scope: typeof(scope))
                    local refreshTime = use(bannerInfo.RefreshTime) or 60 * 60
                    local osTime = use(osTime)
                    return Utils.formatTime(refreshTime - osTime % refreshTime, 2, "Short")
                end),
                TextSize = 18,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }
        }
    })
end
