local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    SummonRemake = require(script.Parent.SummonRemake),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

-- Banners with model styling, ordered like the game data
local banners = {}
for bannerId, styling in Dependencies.Information.BannerInfo.Styling do
    if styling.Models then
        table.insert(banners, bannerId)
    end
end
table.sort(banners, function(a, b)
    local stylingA = Dependencies.Information.BannerInfo.Styling[a]
    local stylingB = Dependencies.Information.BannerInfo.Styling[b]
    return (stylingA.LayoutOrder or 100) < (stylingB.LayoutOrder or 100)
end)

return {
    fusion = Fusion,
    controls = {
        Banner = UILabs.Choose(banners, table.find(banners, "Standard") or 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        scope:New "Frame" {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Parent = props.target,

            [Children] = scope:Computed(function(use, scope: typeof(scope))
                return scope:SummonRemake({
                    Banners = banners,
                    SelectedBanner = use(props.controls.Banner),
                    OnClose = function() end
                })
            end)
        }
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
