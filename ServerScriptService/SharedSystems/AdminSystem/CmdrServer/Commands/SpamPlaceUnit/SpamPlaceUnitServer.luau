local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

local function Encode(value: any): string
    local success, encoded = pcall(function()
        return HttpService:JSONEncode(value)
    end)
    if success then
        return encoded
    end
    return tostring(value)
end

-- units on map
local function CountUnitsByName(gamePlayer, unitName: string): number
    local count = 0
    for _, unit in gamePlayer.GameUnits do
        if unit:GetUnitName() == unitName then
            count += 1
        end
    end
    for _, unit in gamePlayer.GamePhantoms do
        if unit:GetUnitName() == unitName then
            count += 1
        end
    end
    return count
end

return function(context, player: Player?, slotIndex: number?, count: number?, mode: string?)
    local targetPlayer = player or context.Executor
    local slotIndex = math.floor(slotIndex or 1)
    local count = math.clamp(math.floor(count or 20), 1, 100)
    local mode = string.lower(mode or "Race")

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(targetPlayer)
    if not currentGame then
        return `{targetPlayer.Name} is not in a game.`
    end

    local gamePlayer = currentGame:GetGamePlayer(targetPlayer)
    if not gamePlayer then
        return `No GamePlayer for {targetPlayer.Name}`
    end

    local unitData = gamePlayer.HotbarClass:GetAssetDataFromSlotIndex(slotIndex)
    local unitId = gamePlayer.HotbarClass:GetAssetIDFromSlotIndex(slotIndex)
    if not unitData or not unitData.Asset then
        return `No unit data in slot {slotIndex}`
    end

    local unitName = unitData.Asset

    local preset = gamePlayer:GetAutoPlayPreset()
    if not preset then
        return `No autoplay preset for {targetPlayer.Name}`
    end

    -- units before spam.
    local beforeCount = CountUnitsByName(gamePlayer, unitName)
    local beforePlacementCounts = gamePlayer.Replica.Data.PlacementCounts[unitName] or 0

    local finished = 0
    local placed = 0
    local failed = 0

    -- fire every attempt at the same time (not one after another). NOT real
    -- multithreaded.
    for _ = 1, count do
        task.spawn(function()
            local ok, err = pcall(function()
                -- pick a valid spot the same way autoplay does
                local placementCFrame = gamePlayer:GetAutoPlayPlacementCFrame(unitData, unitId, preset)
                if not placementCFrame then
                    failed += 1
                    return
                end

                if mode == "request" then
                    -- default client path for place unit
                    gamePlayer:Request_PlaceGameUnit(slotIndex, placementCFrame)
                    placed += 1
                elseif mode == "phantom" then
                    -- queue phantom place
                    gamePlayer:Request_PlaceGamePhantom(slotIndex, placementCFrame)
                    placed += 1
                else
                    --[[
                         can i place (placement limit)
                         wait a frame (pretend wait)
                         then place

                    ]]
                    local canPlace, reason = gamePlayer:CanPlaceUnit(unitData, unitId, placementCFrame)
                    task.wait()
                    if not canPlace then
                        failed += 1
                        return
                    end
                    local unit = gamePlayer:PlaceUnit(unitData, unitId, placementCFrame)
                    if unit then
                        placed += 1
                    else
                        failed += 1
                    end
                end
            end)
            if not ok then
                failed += 1
                warn(`[SpamPlaceUnit] {err}`)
            end
            finished += 1
        end)
    end

    -- wait until every spawned attempt has finished.
    while finished < count do
        task.wait()
    end

    local afterCount = CountUnitsByName(gamePlayer, unitName)
    local afterPlacementCounts = gamePlayer.Replica.Data.PlacementCounts[unitName] or 0

    local lines = {
        `--- SpamPlaceUnit ({mode}) for {targetPlayer.Name} ---`,
        `Slot: {slotIndex} | Unit: {unitName} | Attempts: {count}`,
        `Units on map before/after: {beforeCount} -> {afterCount} (gained {afterCount - beforeCount})`,
        `Tracked placement count before/after: {beforePlacementCounts} -> {afterPlacementCounts}`,
        `Attempts that placed={placed} failed={failed}`,
        `All tracked placement counts: {Encode(gamePlayer.Replica.Data.PlacementCounts)}`,
        -- ff true, more units exist than the server thinks it placed
        `Bug suspected (more units on map than tracked count): {afterCount > afterPlacementCounts}`,
        `---`
    }

    local output = table.concat(lines, "\n")
    print(output)
    return output
end
