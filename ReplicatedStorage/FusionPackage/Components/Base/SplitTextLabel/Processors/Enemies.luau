local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local SplitTextLabel = require(Package.Components.Base.SplitTextLabel)
local Components = {
    ButtonBase = require(Package.Components.Base.Button),
    Sizeless = require(Package.Components.Base.Sizeless),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local enemies = Dependencies.Information.Enemies.List
    local stableKeys = scope:StableKeys(enemies)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), enemyName: string)
        local key = string.gsub(enemyName, " ", "")

        return `${key}`,
            function(scope: typeof(scope), textProps: SplitTextLabel.TextProperties)
                local scope = innerScope(scope, Fusion, State, Components)
                local enemyStates = scope:EnemyProcessor({
                    Asset = enemyName
                })

                return {
                    GuiObject = scope:StyledTextLabel({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        Text = scope:Computed(function(use, scope: typeof(scope))
                            local name = use(enemyStates.DisplayName)
                            return Utils.weight(Utils.underline(name), "ExtraBold")
                        end),
                        TextGradient = scope:ScrollingGradient({
                            ColorSequence = enemyStates.Gradient,
                            Keypoints = 4
                        }),
                        GradientRotation = 0,
                        TextSize = textProps.TextSize,
                        FontFace = textProps.FontFace,
                        [Keys.Tooltip] = function(scope: typeof(scope))
                            local scope = innerScope(scope, Fusion, State, Components)

                            return scope:BaseTooltip({
                                Title = enemyStates.DisplayName,
                                Subtitle = scope:Output(string.format, "%s Enemy", enemyStates.TypeKey),
                                SubtitleGradient = enemyStates.Gradient,
                                SubtitleGradientRotation = 90,
                                Description = scope:Computed(function(use, scope: typeof(scope))
                                    local maps = use(enemyStates.Maps) or {}
                                    local toConcat = {}

                                    for _, mapInfo in maps do
                                        local mapName = mapInfo.MapName
                                        if not mapName then
                                            continue
                                        end

                                        local displayName = Dependencies.Information.Maps:GetMapDisplayName(mapName)
                                        local gamemodeDisplayNames = {}
                                        for _, gamemode in mapInfo.Gamemodes or {} do
                                            table.insert(
                                                gamemodeDisplayNames,
                                                Constants.GamemodeDisplayNames[gamemode] or gamemode
                                            )
                                        end

                                        local stageName = displayName
                                        if #gamemodeDisplayNames > 0 then
                                            stageName = `{displayName} ({table.concat(gamemodeDisplayNames, ", ")})`
                                        end

                                        local formattedName = Utils.transparency(stageName, 0)
                                        if not table.find(toConcat, formattedName) then
                                            table.insert(toConcat, formattedName)
                                        end
                                    end
                                    return `Appears in {table.concat(toConcat, ", ")}.`
                                end),
                                Gradient = enemyStates.Gradient
                            })
                        end
                    })
                }
            end
    end)
end
