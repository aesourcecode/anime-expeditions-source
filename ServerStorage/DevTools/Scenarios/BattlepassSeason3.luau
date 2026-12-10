-- Battlepass Season 3 end-to-end check on Ricky's player. Restores his data from a
-- snapshot afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any
local ConfigModule = ReplicatedStorage.Shared.Information.Config

local SEASON = "Season3"
local UNIT = "RockLee"
local CLAIM_SETTLE = 0.4
local DEFERRED_SETTLE = 1
local EXP_TO_ADD = 2500
local MAX_REPORTED_ERRORS = 25

local function deepEqual(a: any, b: any): boolean
    if type(a) ~= "table" or type(b) ~= "table" then
        return a == b
    end
    for key, value in a do
        if not deepEqual(value, b[key]) then
            return false
        end
    end
    for key in b do
        if a[key] == nil then
            return false
        end
    end
    return true
end

local function deepCopy(value: any): any
    if type(value) ~= "table" then
        return value
    end
    local result = {}
    for key, nested in value do
        result[key] = deepCopy(nested)
    end
    return result
end

local function getSeasonData(H: any): any
    return H.GetData({ "BattlepassData", SEASON })
end

local function getUnitIds(H: any): { [string]: boolean }
    local ids = {}
    for unitId, unitData in H.GetData({ "UnitData" }) or {} do
        if type(unitData) == "table" and unitData.Asset == UNIT then
            ids[unitId] = unitData.Shiny == true
        end
    end
    return ids
end

local function claim(player: Player, level: number, tier: string): any
    local result = Nodes.CLAIM_BATTLEPASS_REWARD:InvokeSelf(player, SEASON, level, tier)
    task.wait(CLAIM_SETTLE)
    return result
end

local function isClaimed(H: any, level: number, tier: string): boolean
    local data = getSeasonData(H)
    local claimed = data and data.Claimed and data.Claimed[tier]
    return claimed ~= nil and claimed[tostring(level)] == true
end

return function(H: any)
    local player = H.GetPlayer()
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()

    local info = {
        ConfigUpdate = ConfigModule:GetAttribute("Update"),
        CurrentSeason = Information.Battlepass.CurrentSeason,
        AddedSeason3Instance = false,
        InitialSeason3Data = nil :: any,
        Boost = nil :: any
    }

    local success, err = pcall(function()
        local season2Before = deepCopy(H.GetData({ "BattlepassData", "Season2" }))

        local unitInfo = Information:GetAsset(UNIT)
        H.Check(
            `GetAsset("{UNIT}").Type is Unit`,
            unitInfo ~= nil and unitInfo.Type == "Unit",
            `Type = {unitInfo and tostring(unitInfo.Type) or "nil asset"}`
        )

        local battlepass = Nodes.GET_BATTLEPASS:InvokeSelf(SEASON)
        if not battlepass then
            battlepass = Nodes.ADD_BATTLEPASS:InvokeSelf(SEASON)
            info.AddedSeason3Instance = true
            task.wait(0.5)
        end
        H.Check("Season3 battlepass is instantiated", battlepass ~= nil)
        H.Check(
            "Season3 has 50 tiers",
            battlepass ~= nil and battlepass:GetMaxLevel() == 50,
            battlepass and `MaxLevel = {battlepass:GetMaxLevel()}` or nil
        )
        H.Check("Season3 is active (no end date)", battlepass ~= nil and battlepass:IsActive())

        local initial = getSeasonData(H)
        info.InitialSeason3Data = deepCopy(initial)
        H.Check("BattlepassData.Season3 exists", initial ~= nil)
        if info.AddedSeason3Instance then
            H.Check(
                "BattlepassData.Season3 starts at Level 0, EXP 0",
                initial ~= nil and initial.Level == 0 and initial.EXP == 0
            )
        end

        -- Start from a clean Season 3 so the checks below are deterministic.
        Nodes.RESET_BATTLEPASS_DATA:InvokeSelf(player, SEASON)
        task.wait(0.2)

        -- EXP: levels at ExpPerLevel (2000) after the global boost.
        local boosted = battlepass:GetBoostedEXP(EXP_TO_ADD)
        info.Boost = boosted / EXP_TO_ADD
        local expPerLevel = battlepass:GetExpPerLevel()
        H.Check("ExpPerLevel is 2000", expPerLevel == 2000, `ExpPerLevel = {expPerLevel}`)
        Nodes.ADD_BATTLEPASS_EXP:InvokeSelf(player, SEASON, EXP_TO_ADD)
        task.wait(DEFERRED_SETTLE)
        local expectedLevel = math.min(math.floor(boosted / expPerLevel), 50)
        local expectedExp = boosted - expectedLevel * expPerLevel
        local afterExp = getSeasonData(H) or {}
        H.Check(
            "EXP raises level",
            afterExp.Level == expectedLevel,
            `Level = {afterExp.Level}, expected {expectedLevel}`
        )
        H.Check(
            "EXP remainder kept",
            type(afterExp.EXP) == "number" and math.abs(afterExp.EXP - expectedExp) < 0.01,
            `EXP = {afterExp.EXP}, expected {expectedExp}`
        )

        -- Max level and premium.
        Nodes.SET_BATTLEPASS_LEVEL:InvokeSelf(player, SEASON, 50)
        Nodes.SET_BATTLEPASS_PREMIUM:InvokeSelf(player, SEASON, true)
        task.wait(DEFERRED_SETTLE)
        local maxed = getSeasonData(H) or {}
        H.Check("Level set to 50", maxed.Level == 50, `Level = {maxed.Level}`)
        H.Check("Premium set", maxed.Premium == true)

        -- Tier 1 rewards.
        local gems = H.GetItemAmount("Gem")
        claim(player, 1, "Free")
        H.Check(
            "Tier 1 Free gives 100 Gems",
            H.GetItemAmount("Gem") - gems == 100,
            `delta = {H.GetItemAmount("Gem") - gems}`
        )
        H.Check("Tier 1 Free marked claimed", isClaimed(H, 1, "Free"))
        gems = H.GetItemAmount("Gem")
        claim(player, 1, "Premium")
        H.Check(
            "Tier 1 Premium gives 200 Gems",
            H.GetItemAmount("Gem") - gems == 200,
            `delta = {H.GetItemAmount("Gem") - gems}`
        )
        H.Check("Tier 1 Premium marked claimed", isClaimed(H, 1, "Premium"))

        -- Tier 50 rewards: one normal and one shiny RockLee.
        local unitsBefore = getUnitIds(H)
        claim(player, 50, "Free")
        claim(player, 50, "Premium")
        local newUnits, shinyCount = 0, 0
        for unitId, isShiny in getUnitIds(H) do
            if unitsBefore[unitId] ~= nil then
                continue
            end
            newUnits += 1
            if isShiny then
                shinyCount += 1
            end
        end
        H.Check(`Tier 50 gives two new {UNIT} units`, newUnits == 2, `new = {newUnits}`)
        H.Check(`Exactly one new {UNIT} is shiny`, shinyCount == 1, `shiny = {shinyCount}`)
        H.Check("Tier 50 Free and Premium marked claimed", isClaimed(H, 50, "Free") and isClaimed(H, 50, "Premium"))

        -- Claiming tier 50 again is refused.
        local since = H.Mark()
        local unitsBeforeRepeat = getUnitIds(H)
        local repeatResult = claim(player, 50, "Premium")
        local repeatNew = 0
        for unitId in getUnitIds(H) do
            if unitsBeforeRepeat[unitId] == nil then
                repeatNew += 1
            end
        end
        H.Check("Repeat tier 50 claim returns false", repeatResult == false, `result = {tostring(repeatResult)}`)
        H.Check(
            "Repeat tier 50 claim warns already claimed",
            #H.GetNotifications(since, "You already claimed this reward!") > 0
        )
        H.Check("Repeat tier 50 claim grants nothing", repeatNew == 0, `new = {repeatNew}`)

        H.Check("Season2 data unchanged", deepEqual(H.GetData({ "BattlepassData", "Season2" }), season2Before))

        local errors = H.GetErrors(mark, "Battlepass")
        H.Check("no Battlepass warnings or errors", #errors == 0, if errors[1] then errors[1].Message else nil)
    end)
    if not success then
        H.Check("scenario ran without throwing", false, tostring(err))
    end

    H.StopCapture()
    local restored = H.RestoreData(snapshot)
    local remaining = H.DiffData(snapshot)
    H.Check(
        "data restored to the snapshot",
        #remaining == 0,
        `restored: {table.concat(restored, ", ")}; still different: {table.concat(remaining, ", ")}`
    )

    local errors = {}
    local allErrors = H.GetErrors(mark)
    for index, entry in allErrors do
        if index > MAX_REPORTED_ERRORS then
            break
        end
        table.insert(errors, `{entry.Type}: {entry.Message}`)
    end
    local notifications = {}
    for _, entry in H.GetNotifications(0) do
        table.insert(notifications, `{entry.Kind}: {entry.Message}`)
    end
    return {
        Summary = H.Summary(),
        Info = info,
        ErrorCount = #allErrors,
        Errors = errors,
        Notifications = notifications,
        Restored = restored
    }
end
