local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local BaseTooltip = require(Package.Components.Tooltips.Base)
local EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
local Components = {
    BaseTooltip = require(Package.Components.Tooltips.Base),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy)
}

type Properties = BaseTooltip.Properties & {
    EnemyStates: EnemyProcessor.State?,
    AssetStates: AssetDataProcessor.State?,
    Asset: Fusion.UsedAs<string>,
    Data: Fusion.UsedAs<{}>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local enemyStates: EnemyProcessor.State = props.EnemyStates or scope:EnemyProcessor(props)

    return scope:BaseTooltip(Utils.merge(props, {
        Title = enemyStates.DisplayName,
        Subtitle = scope:Output(string.format, "%s Enemy", enemyStates.TypeKey),
        SubtitleGradient = enemyStates.Gradient,
        SubtitleGradientRotation = 90,
        Description = scope:Computed(function(use, scope: typeof(scope))
            local maps = use(enemyStates.Maps) or {}
            local toConcat = {}

            for _, info in maps do
                local mapName = info.MapName
                local previewInfo = Dependencies.Information.Maps.PreviewInfo[mapName] or {}
                local mapDisplayName = previewInfo.DisplayName
                if not mapDisplayName then
                    continue
                end

                local gamemodes = info.Gamemodes or {}
                local gamemodeDisplayNames = {}

                for _, gamemode in gamemodes do
                    table.insert(gamemodeDisplayNames, Constants.GamemodeDisplayNames[gamemode] or gamemode)
                end

                local concatGamemodes = table.concat(gamemodeDisplayNames, ", ")
                local formattedName = Utils.transparency(`{mapDisplayName} ({concatGamemodes})`, 0)
                if not table.find(toConcat, formattedName) then
                    table.insert(toConcat, formattedName)
                end
            end

            local output = `Appears in {table.concat(toConcat, ", ")}.`
            local indexChance = use(enemyStates.IndexChance) or 0

            output ..= `\n\n{indexChance}% chance of being indexed when defeated.`
            return output
        end),
        Gradient = enemyStates.Gradient
    }))
end
