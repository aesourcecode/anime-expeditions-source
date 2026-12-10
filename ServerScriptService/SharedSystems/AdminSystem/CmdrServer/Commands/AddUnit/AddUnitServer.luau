local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Information = require(ReplicatedStorage.Shared.Information)

local function addAsset(
    player: Player,
    assetName: string,
    traitName: string,
    level: number,
    isShiny: boolean,
    ascension: number,
    minStatPotential: string
)
    local playerClass = PlayerClasses[player]
    playerClass:AddUnit(assetName, {
        Trait = if traitName == "None" then nil else traitName,
        Level = level,
        EXP = Information.UnitLevelInfo:GetTotalLevelEXP(level),
        Ascension = Information.Ascensions:IsAscensionAllowed(assetName) and ascension,
        Shiny = isShiny,
        StatPotential = Information.StatPotential:RollAllPotentials(minStatPotential),
        Source = "Command"
    })
    playerClass:RefreshQuestStateObjective("OwnAsset")
end

local function getFailureReason(player: Player, assetName: string, includeHidden: boolean): string
    local unitInfo = Information.Units[assetName]
    local assetInfo = Information:GetAsset(assetName)
    local isTrusted = Information:IsTrusted(player)
    local hasFutureAccess = Information:HasFutureAccess(player)

    if not unitInfo then
        if assetInfo then
            return `Failed to add {assetName}: found in Assets as Type "{assetInfo.Type or "nil"}", but not in Units sheet data`
        end
        return `Failed to add {assetName}: not found in Units or Assets (missing sheet rows / CachedSheetData dump?)`
    end

    if unitInfo.Hidden and (not isTrusted or not includeHidden) then
        return `Failed to add {assetName}: unit is Hidden (trusted={isTrusted}, includeHidden={includeHidden})`
    end

    local unitUpdate = tonumber(unitInfo.Update)
    if unitUpdate and unitUpdate > Information.Update and not hasFutureAccess then
        return `Failed to add {assetName}: gated behind Update {unitUpdate} (current Update={Information.Update}, hasFutureAccess={hasFutureAccess})`
    end

    return `Failed to add {assetName}: not in GetAllowedAssets for {player.Name} (Units entry exists; check Hidden/Update filters)`
end

return function(context, player, assetName, ...)
    local includeHidden = assetName ~= "All"
    local allowedAssets = Information:GetAllowedAssets(player, "Unit", includeHidden)

    local updateString = string.match(assetName, "^Update([%d%.]+)$")
    if updateString then
        local requiredUpdate = tonumber(updateString)
        if not requiredUpdate then
            return "Invalid update format"
        end
        for unitName in allowedAssets do
            local assetInfo = Information.Units[unitName]
            if not assetInfo then
                continue
            end
            if tonumber(assetInfo.Update) ~= requiredUpdate then
                continue
            end
            addAsset(player, unitName, ...)
        end
        return `Successfully added {assetName}`
    elseif assetName == "All" or assetName == "AllHidden" then
        for unitName in allowedAssets do
            addAsset(player, unitName, ...)
        end
        return `Successfully added {assetName}`
    elseif allowedAssets[assetName] then
        addAsset(player, assetName, ...)
        return `Successfully added {assetName}`
    end

    local failureReason = getFailureReason(player, assetName, includeHidden)
    warn(`[AddUnit] {failureReason}`)
    return failureReason
end
