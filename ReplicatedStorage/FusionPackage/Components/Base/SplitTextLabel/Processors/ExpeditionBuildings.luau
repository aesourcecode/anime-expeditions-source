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
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local buildings = Dependencies.Information.Expeditions.Buildings
    local stableKeys = scope:StableKeys(buildings)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), key: string)
        return `$ExpeditionBuilding_{key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)

                local buildingStates = scope:ExpeditionBuildingProcessor({
                    Building = key
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(buildingStates.Name)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = buildingStates.Gradient,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,

                        [Children] = scope:Sizeless({
                            [Children] = scope:ButtonBase({
                                [Keys.Tooltip] = function(scope: typeof(scope))
                                    local scope = innerScope(scope, Fusion, State, Components)

                                    return scope:BaseTooltip({
                                        Title = buildingStates.Name,
                                        Subtitle = scope:Output(string.format, "%s Building", buildingStates.Type),
                                        SubtitleGradient = buildingStates.Gradient,
                                        SubtitleGradientRotation = 90,
                                        Description = buildingStates.Description,
                                        Gradient = buildingStates.Gradient
                                    })
                                end,

                                [OnEvent("Activated")] = function()
                                    if not Dependencies.Information.Areas.List[key] then
                                        return
                                    end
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
