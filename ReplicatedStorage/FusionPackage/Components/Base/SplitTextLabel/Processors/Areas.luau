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
    AreaProcessor = require(Package.Components.Processors.Area),
    AreaTooltip = require(Package.Components.Tooltips.Base.Area)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local areas = Dependencies.Information.Areas.List
    local stableKeys = scope:StableKeys(areas)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), key: string)
        return `$Area_{key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local areaStates = scope:AreaProcessor({
                    Area = key
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(areaStates.DisplayName)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = areaStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return scope:AreaTooltip({
                                        AreaStates = areaStates
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    Actions.TeleportToArea(key)
                                    Actions.CloseObtainments()
                                end
                            })
                        })
                    })
                }
            end
    end)
end
