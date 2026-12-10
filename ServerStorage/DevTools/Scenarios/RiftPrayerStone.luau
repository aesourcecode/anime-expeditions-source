-- Rift Prayer Stone check on Ricky's player. Restores his data from a snapshot
-- afterwards.
local ServerScriptService = game:GetService("ServerScriptService")

local UNIT = "Starrk"
local STONE = "PrayerStoneStarrk"
local PITY_PATH = { "CompletedMaps", "Rift", "StarrkRift", "Act 1", "Hard", "PityData", UNIT }
local PASSIVES = { "StarrkPassive1", "StarrkPassive2", "StarrkPassive3", "StarrkEquipmentPassive1" }
local ABILITIES = { "StarrkAbility1" }
local MAX_REPORTED_ERRORS = 25

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function countUnits(H: any): number
    local count = 0
    for _, unitData in H.GetData({ "UnitData" }) or {} do
        if type(unitData) == "table" and (unitData.Asset == UNIT or unitData.Name == UNIT) then
            count += 1
        end
    end
    return count
end

return function(H: any)
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()

    local success, err = pcall(function()
        local unitClass = ServerScriptService.GameSystems.UnitSystem.UnitClass
        for _, name in PASSIVES do
            H.Check(`Passives finds {name}`, unitClass.Passives:FindFirstChild(name, true) ~= nil)
        end
        for _, name in ABILITIES do
            H.Check(`Abilities finds {name}`, unitClass.Abilities:FindFirstChild(name, true) ~= nil)
        end

        endActiveGame(H)
        H.SetData({ "RiftClears" }, nil)
        local playerClass = H.GetPlayerClass()
        playerClass:ReconcileSet(PITY_PATH, { Pity = 7, Claimed = true })

        local stonesBefore = H.GetItemAmount(STONE)
        H.Check(`GiveItem grants one {STONE}`, H.GiveItem(STONE, 1) == 1)
        H.Check(`{STONE} amount is {stonesBefore + 1}`, H.GetItemAmount(STONE) == stonesBefore + 1)
        local unitsBefore = countUnits(H)

        pcall(H.StartStage, "Rift", "StarrkRift", 1, "Hard")
        task.wait(1)
        H.Check("Rift game started", H.GetGame() ~= nil and H.GetGame():GetGamemode() == "Rift")
        H.WinNow()
        task.wait(3)

        H.Check(`{STONE} consumed`, H.GetItemAmount(STONE) == stonesBefore, `amount: {H.GetItemAmount(STONE)}`)
        local unitsAfter = countUnits(H)
        H.Check(`{UNIT} granted`, unitsAfter == unitsBefore + 1, `before {unitsBefore}, after {unitsAfter}`)
        local pity = H.GetData(PITY_PATH) or {}
        H.Check(
            "pity kept at 7 and Claimed true",
            pity.Pity == 7 and pity.Claimed == true,
            `Pity {tostring(pity.Pity)}, Claimed {tostring(pity.Claimed)}`
        )
    end)
    if not success then
        H.Check("scenario ran without throwing", false, tostring(err))
    end

    H.StopCapture()
    pcall(endActiveGame, H)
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
        ErrorCount = #allErrors,
        Errors = errors,
        Notifications = notifications,
        Restored = restored
    }
end
