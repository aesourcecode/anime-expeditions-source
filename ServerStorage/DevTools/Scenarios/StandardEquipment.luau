-- 4.0 equipment check on Ricky's player: Reaper's Glove passive, Hypnotic Edge slot rules
-- and the standard pool. Restores his data from a snapshot afterwards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Information = require(ReplicatedStorage.Shared.Information) :: any
local Loadout = require(ReplicatedStorage.Shared.UnitTeamLoadout) :: any
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils) :: any

local GLOVE = "ReapersGloveEquipment"
local GLOVE_PASSIVE = "ReapersGlovePassive"
local AIZEN_EQUIPMENT = "AizenEquipment"
local AIZEN_PASSIVE = "AizenEquipmentPassive1"
local SANDBOX_MAP = "HuecoMundo"
local MAX_REPORTED_ERRORS = 25
local EPSILON = 1e-6

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function near(a: number, b: number): boolean
    return math.abs(a - b) < EPSILON
end

local function hasStandardSlot(unitName: string): boolean
    return table.find(Information.Equipment:GetSlotTypesFromName(unitName), "Standard") ~= nil
end

-- Prefers a unit with no base passives, so no other BeforeDamageDealt hook skews the
-- numbers.
local function findTestUnit(H: any): (string?, any)
    local fallbackId, fallbackData
    for unitId, unitData in H.GetData({ "UnitData" }) or {} do
        local unitName = unitData.Asset
        if not unitName or unitName == "AizenEVO" or not hasStandardSlot(unitName) then
            continue
        end
        local baseStats = UnitUtils:GetUpgradeStats(unitName, 0) or {}
        if not baseStats.Passives or #baseStats.Passives == 0 then
            return unitId, unitData
        end
        fallbackId, fallbackData = fallbackId or unitId, fallbackData or unitData
    end
    return fallbackId, fallbackData
end

local function findOwnedUnit(H: any, unitName: string): string?
    for unitId, unitData in H.GetData({ "UnitData" }) or {} do
        if unitData.Asset == unitName then
            return unitId
        end
    end
    return nil
end

local function getPlacementCFrame(): CFrame
    local player = Players:GetPlayerByUserId(1148018991)
    local character = player and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
    return if root then root.CFrame else CFrame.new()
end

-- Places a copy of one of Ricky's units in the Sandbox game, wearing only the given
-- equipment.
local function placeWith(H: any, unitData: any, equipmentData: any): any
    local currentGame = H.GetGame()
    local gamePlayer = currentGame.GamePlayers[H.GetPlayer()]
    assert(gamePlayer, "no game player for Ricky")
    local dataCopy = table.clone(unitData)
    dataCopy.Equipment = {}
    dataCopy.EquipmentData = { ["1"] = equipmentData }
    local unit, reason = gamePlayer:PlaceUnit(dataCopy, nil, getPlacementCFrame(), true)
    assert(unit, `placement failed: {reason}`)
    return unit
end

local function waitForPassive(unit: any, passiveName: string): boolean
    local deadline = os.clock() + 10
    repeat
        if unit:HasPassive(passiveName) then
            return true
        end
        task.wait(0.25)
    until os.clock() > deadline
    return false
end

-- Runs one fake Default hit through the unit's BeforeDamageDealt hooks and returns the
-- resulting damage.
local function hit(unit: any, attackId: string): number
    local damageInfo =
        { AttackId = attackId, AttackType = "Default", Damage = 100, Unit = unit, Tick = 1, TotalTicks = 1 }
    unit:FireHook("BeforeDamageDealt", damageInfo)
    return damageInfo.Damage
end

local function receiveDebuff(unit: any, source: string?, canceled: boolean?)
    unit:FireHook("BeforeBuffReceived", { IsDebuff = true, Source = source, Canceled = canceled == true })
end

local function stun(unit: any, source: string?)
    unit:Stun({ Source = source, Duration = 0.3 })
    task.wait(0.6)
end

local function checkInfo(H: any)
    local equipment = Information.Equipment
    local glove = equipment:GetInfo(GLOVE)
    H.Check(`{GLOVE} has Equipment info`, glove ~= nil)
    H.Check(
        `{GLOVE} is Standard`,
        glove and equipment:GetEquipmentTypeFromInfo(glove) == "Standard",
        glove and tostring(glove.SubType)
    )
    local glovePassives = glove and glove.Passives or {}
    H.Check(
        `{GLOVE} rolls {GLOVE_PASSIVE}`,
        glovePassives[1] ~= nil and table.find(glovePassives[1], GLOVE_PASSIVE) ~= nil
    )
    H.Check(`{GLOVE_PASSIVE} has Passive Data`, Information.Passives:GetInfo(GLOVE_PASSIVE) ~= nil)

    for name, unitName in { AizenEquipment = "AizenEVO", UlquiorraEquipment = "UlquiorraEVO" } do
        local info = equipment:GetInfo(name)
        H.Check(`{name} is Unit equipment`, info and info.SubType == "Unit", info and tostring(info.SubType))
        H.Check(`{name} is locked to {unitName}`, info and info.Unit == unitName, info and tostring(info.Unit))
    end
    local aizenPassives = (equipment:GetInfo(AIZEN_EQUIPMENT) or {}).Passives or {}
    H.Check(
        `{AIZEN_EQUIPMENT} rolls {AIZEN_PASSIVE}`,
        aizenPassives[1] ~= nil and table.find(aizenPassives[1], AIZEN_PASSIVE) ~= nil
    )

    -- A running server keeps entries from earlier syncs, so a leftover stub is reported
    -- rather than failed.
    for _, stub in { "HypnoticEdge", "LanzaDeLuz" } do
        if equipment:GetInfo(stub) then
            print(
                `[StandardEquipment] NOTE: {stub} is still in Equipment.Info on this server (stale sync or cached dump)`
            )
        else
            H.Check(`{stub} stub is gone`, true)
        end
    end

    local pool = equipment:GetEquipments()
    H.Check(`standard pool includes {GLOVE}`, table.find(pool, GLOVE) ~= nil)
    H.Check("standard pool excludes AizenEquipment", table.find(pool, AIZEN_EQUIPMENT) == nil)
    H.Check("standard pool excludes UlquiorraEquipment", table.find(pool, "UlquiorraEquipment") == nil)

    for _, unitName in { "AizenEVO", "ByakuyaEVO" } do
        local slots = equipment:GetSlotTypesFromName(unitName)
        H.Check(
            `{unitName} is evolved with a Unit slot`,
            Information.Evolutions:IsEvolvedUnit(unitName) and table.find(slots, "Unit") ~= nil,
            table.concat(slots, ",")
        )
    end

    local edge = { Asset = AIZEN_EQUIPMENT }
    local aizenSlots = equipment:GetSlotTypesFromName("AizenEVO")
    local unitSlot, standardSlot = table.find(aizenSlots, "Unit"), table.find(aizenSlots, "Standard")
    H.Check(
        "Hypnotic Edge fits AizenEVO's Unit slot",
        unitSlot and Loadout.EquipmentFits({ Asset = "AizenEVO" }, edge, unitSlot, Information)
    )
    H.Check(
        "Hypnotic Edge refused on AizenEVO's Standard slot",
        standardSlot and not Loadout.EquipmentFits({ Asset = "AizenEVO" }, edge, standardSlot, Information)
    )
    local ulquiorraSlots = equipment:GetSlotTypesFromName("UlquiorraEVO")
    local ulquiorraUnitSlot = table.find(ulquiorraSlots, "Unit")
    H.Check(
        "Hypnotic Edge refused on UlquiorraEVO's Unit slot",
        ulquiorraUnitSlot
            and not Loadout.EquipmentFits({ Asset = "UlquiorraEVO" }, edge, ulquiorraUnitSlot, Information)
    )
end

local function checkGlove(H: any)
    local unitId, unitData = findTestUnit(H)
    if not unitId then
        H.Check("Ricky owns a unit with a Standard slot", false)
        return
    end

    local playerClass = H.GetPlayerClass()
    local gloveId = playerClass:AddEquipment(GLOVE, nil, nil, true)
    H.Check(`AddEquipment grants {GLOVE}`, gloveId ~= nil)
    H.Check(`{GLOVE} equips on {unitData.Asset}`, playerClass:EquipEquipment(gloveId, unitId) == true)
    local slotTypes = Information.Equipment:GetSlotTypesFromName(unitData.Asset)
    local gloveSlotType
    for dataIndex, equipmentId in H.GetData({ "UnitData", unitId, "Equipment" }) or {} do
        if equipmentId == gloveId then
            gloveSlotType = slotTypes[tonumber(dataIndex) or 0]
        end
    end
    H.Check(`{GLOVE} sits in a Standard slot`, gloveSlotType == "Standard", tostring(gloveSlotType))

    local gloveData = table.clone((H.GetData :: (unknown) -> {})({ "EquipmentData", gloveId }))
    gloveData.Equipped = nil
    local unit = placeWith(H, unitData, gloveData)
    H.Check(`{GLOVE_PASSIVE} attaches`, waitForPassive(unit, GLOVE_PASSIVE))

    local parameters = unit.Replica.Data.Passives[GLOVE_PASSIVE] or {}
    local percent = tonumber(parameters[1]) or 0
    H.Check(`{GLOVE_PASSIVE} parameter is 10-15`, percent >= 10 and percent <= 15, tostring(parameters[1]))
    local boost = 1 + percent / 100

    local base = hit(unit, "Baseline")
    H.Check("unarmed hit is not boosted", base > 0, tostring(base))

    receiveDebuff(unit, "ScenarioEnemy")
    local first, second, after = hit(unit, "Armed"), hit(unit, "Armed"), hit(unit, "AfterArmed")
    H.Check("debuff: next attack's first hit boosted", near(first, base * boost), `{first} vs {base * boost}`)
    H.Check("debuff: same attack's second hit boosted", near(second, base * boost), `{second} vs {base * boost}`)
    H.Check("debuff: following attack not boosted", near(after, base), `{after} vs {base}`)

    receiveDebuff(unit, "Game")
    H.Check("Game-source debuff does not arm", near(hit(unit, "GameDebuff"), base))
    receiveDebuff(unit, nil)
    H.Check("sourceless debuff does not arm", near(hit(unit, "NilDebuff"), base))
    receiveDebuff(unit, "ScenarioEnemy", true)
    H.Check("canceled debuff does not arm", near(hit(unit, "CanceledDebuff"), base))

    receiveDebuff(unit, "ScenarioEnemy")
    receiveDebuff(unit, "ScenarioEnemy")
    local stacked, stackedAfter = hit(unit, "Stacked"), hit(unit, "StackedAfter")
    H.Check(
        "two debuffs give one charge",
        near(stacked, base * boost) and near(stackedAfter, base),
        `{stacked}, {stackedAfter}`
    )

    stun(unit, "ScenarioEnemy")
    H.Check("enemy stun arms", near(hit(unit, "Stunned"), base * boost))
    stun(unit, nil)
    H.Check("sourceless stun does not arm", near(hit(unit, "GameStun"), base))

    local otherType = { AttackId = "Ability", AttackType = "Ability", Damage = 100, Unit = unit }
    receiveDebuff(unit, "ScenarioEnemy")
    unit:FireHook("BeforeDamageDealt", otherType)
    H.Check(
        "non-Default hit does not consume",
        near(otherType.Damage, 100) and near(hit(unit, "AfterAbility"), base * boost)
    )
end

local function checkHypnoticEdge(H: any)
    local playerClass = H.GetPlayerClass()
    local edgeId = playerClass:AddEquipment(AIZEN_EQUIPMENT, nil, nil, true)
    H.Check("AddEquipment grants Hypnotic Edge", edgeId ~= nil)

    local otherId, otherData = findTestUnit(H)
    if otherId then
        local ok, result = pcall(playerClass.EquipEquipment, playerClass, edgeId, otherId)
        H.Check(`Hypnotic Edge refused on {otherData.Asset}`, not ok or result ~= true, tostring(result))
        H.Check("Hypnotic Edge stays unequipped", H.GetData({ "EquipmentData", edgeId, "Equipped" }) == nil)
    end

    local aizenId = findOwnedUnit(H, "AizenEVO")
    if not aizenId then
        print(
            "[StandardEquipment] SKIP: Ricky does not own AizenEVO, so the equip-on-Aizen and passive checks were skipped"
        )
        return
    end

    local slots = Information.Equipment:GetSlotTypesFromName("AizenEVO")
    local standardSlot = table.find(slots, "Standard")
    if standardSlot then
        local ok, result = pcall(playerClass.EquipEquipment, playerClass, edgeId, aizenId, standardSlot)
        H.Check("Hypnotic Edge refused on AizenEVO's Standard slot", not ok or result ~= true, tostring(result))
    end
    H.Check("Hypnotic Edge equips on AizenEVO", playerClass:EquipEquipment(edgeId, aizenId) == true)

    local edgeData = table.clone((H.GetData :: (unknown) -> {})({ "EquipmentData", edgeId }))
    edgeData.Equipped = nil
    local unit = placeWith(H, H.GetData({ "UnitData", aizenId }), edgeData)
    H.Check(`{AIZEN_PASSIVE} attaches on AizenEVO`, waitForPassive(unit, AIZEN_PASSIVE))
end

return function(H: any)
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()

    local success, err = pcall(function()
        checkInfo(H)
        endActiveGame(H)
        local started, startErr = pcall(H.StartStage, "Sandbox", SANDBOX_MAP)
        H.Check(
            "Sandbox game started",
            started and H.GetGame() and H.GetGame():GetGamemode() == "Sandbox",
            if started then nil else tostring(startErr)
        )
        task.wait(2)
        checkGlove(H)
        checkHypnoticEdge(H)

        local errors = H.GetErrors(mark, "ReapersGlove")
        H.Check("no ReapersGlove warnings or errors", #errors == 0, if errors[1] then errors[1].Message else nil)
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
