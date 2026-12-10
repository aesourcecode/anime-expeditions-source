local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    BannerProcessor = require(Package.Components.Processors.Banner),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local banners = Dependencies.BannerData
    local stableKeys = scope:StableKeys(banners)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), key: string)
        return `$Banner_{key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local bannerStates = scope:BannerProcessor({
                    Banner = key
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(bannerStates.Name)
                            return Utils.weight(Utils.underline(`{name} Banner`), "ExtraBold")
                        end),
                        TextGradient = bannerStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return scope:BaseTooltip({
                                        Title = scope:Output(string.format, "%s Banner", bannerStates.Name),
                                        Subtitle = "Summon Banner",
                                        SubtitleGradient = bannerStates.Gradient,
                                        SubtitleGradientRotation = 90,
                                        Description = bannerStates.FullDescription,
                                        Gradient = bannerStates.Gradient
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    Actions.ViewSummonBanner(key)
                                    Actions.CloseObtainments()
                                end
                            })
                        })
                    })
                }
            end
    end)
end
