-- Weathered Sword end-to-end check on Ricky's player. Restores his data from a snapshot
-- afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Nodes = require(ReplicatedStorage.Nodes) :: any
local Information = require(ReplicatedStorage.Shared.Information) :: any

local TRIAL = "WeatheredSword"
local REQUIRED_UNIT = "KenpachiEVO"
local TRIAL_EQUIPMENT = "KenpachiEquipment2"
local SOURCE_EQUIPMENT = "KenpachiEquipment"
local INEPT = "IneptWeatheredSword"
local EX_PASSIVES = { "KenpachiEquipment2Passive1", "KenpachiEquipment2Passive2" }
local OVERRIDDEN_PASSIVES = { "KenpachiPassive2", "KenpachiPassive3", "KenpachiPassive4" }
local MAX_REPORTED_ERRORS = 25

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

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function countAsset(playerClass: any, asset: string): number
    local count = 0
    for _, data in playerClass:Get({ "EquipmentData" }) or {} do
        if data.Asset == asset then
            count += 1
        end
    end
    return count
end

local function findEquipmentIds(playerClass: any, asset: string): { [string]: true }
    local ids = {}
    for id, data in playerClass:Get({ "EquipmentData" }) or {} do
        if data.Asset == asset then
            ids[id] = true
        end
    end
    return ids
end

-- True when every roll Value in Stats, Passives and Abilities equals `value`.
local function allRollsEqual(equipmentData: any, value: number): (boolean, string)
    local seen = 0
    for _, key in { "Stats", "Passives", "Abilities" } do
        for index, entry in equipmentData[key] or {} do
            local rolls = if key == "Stats" then { entry.Value } else entry.Values or {}
            for _, roll in rolls do
                seen += 1
                if roll ~= value then
                    return false, `{key}[{index}] = {roll}`
                end
            end
        end
    end
    return seen > 0, `{seen} rolls`
end

local function waitFor(timeout: number, predicate: () -> boolean): boolean
    local deadline = os.clock() + timeout
    repeat
        if predicate() then
            return true
        end
        task.wait(0.25)
    until os.clock() > deadline
    return predicate()
end

local function startTrial(H: any, player: Player): any
    local previous = H.GetGame()
    -- Same handler the client's Enter button reaches; StartGame is the fallback if
    -- FireSelf cannot reach it.
    pcall(function()
        Nodes.ENTER_UNIT_TRIAL:FireSelf(player, TRIAL)
    end)
    local started = waitFor(15, function()
        local currentGame = H.GetGame()
        return currentGame ~= nil and currentGame ~= previous
    end)
    if not started then
        local mapData = Information.UnitTrials:GetTrialMapData(TRIAL)
        Nodes.START_GAME:FireSelf({
            Players = { player },
            QueueData = {
                Gamemode = mapData.Gamemode or "Trial",
                MapName = mapData.MapName,
                Difficulty = "Hard",
                HostUserId = player.UserId,
                TrialUnit = TRIAL
            }
        })
        waitFor(45, function()
            local currentGame = H.GetGame()
            return currentGame ~= nil and currentGame ~= previous
        end)
    end
    return H.GetGame(), started
end

return function(H: any)
    -- KenpachiEquipment2 and its passives only exist once the Equipment and Passives
    -- sheets have synced.
    Information:WaitForSync()
    local synced = waitFor(60, function()
        if not Information.Equipment:GetInfo(TRIAL_EQUIPMENT) then
            return false
        end
        for _, name in EX_PASSIVES do
            if not Information.Passives:GetInfo(name) then
                return false
            end
        end
        return true
    end)
    local player = H.GetPlayer()
    local playerClass = H.GetPlayerClass()
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()
    local report: { [string]: any } = {}
    H.Check("KenpachiEquipment2 and its passives are synced", synced)

    local success, err = pcall(function()
        endActiveGame(H)
        if not playerClass:HasAsset(REQUIRED_UNIT) then
            playerClass:AddReward(REQUIRED_UNIT, 1)
            task.wait(0.3)
        end
        H.Check(`Ricky owns {REQUIRED_UNIT}`, playerClass:HasAsset(REQUIRED_UNIT))

        -- Special Trials list data
        local listed = nil
        for _, option in Information.UnitTrials:GetSpecialTrialOptions() do
            if option.TrialUnit == TRIAL then
                listed = option
            end
        end
        H.Check("GetSpecialTrialOptions lists WeatheredSword", listed ~= nil)
        H.Check("WeatheredSword requires KenpachiEVO", listed ~= nil and listed.RequiredUnit == REQUIRED_UNIT)

        local equipmentBefore = deepCopy(playerClass:Get({ "EquipmentData" }) or {})
        local unitsBefore = deepCopy(playerClass:Get({ "UnitData" }) or {})
        local ineptBefore = countAsset(playerClass, INEPT)

        -- Enter and inspect the trial
        local currentGame, viaEnterNode = startTrial(H, player)
        report.EnteredViaEnterUnitTrial = viaEnterNode
        H.Check("trial game started", currentGame ~= nil and currentGame:GetGamemode() ~= "Lobby")
        if not currentGame then
            error("trial did not start")
        end
        task.wait(1)

        local params = currentGame:GetParameters() or {}
        H.Check("game is the WeatheredSword trial", params.TrialUnit == TRIAL, tostring(params.TrialUnit))
        H.Check(
            "trial has 15 waves",
            currentGame.Waves ~= nil and #currentGame.Waves == 15,
            tostring(currentGame.Waves and #currentGame.Waves)
        )
        local speedy = currentGame.GameModifiers and currentGame.GameModifiers.Replica.Data.Speedy
        H.Check("Speedy is active at 25", speedy == 25, tostring(speedy))

        local allArmored = true
        for waveIndex, wave in currentGame.Waves or {} do
            for _, batch in wave do
                if not table.find(batch.Modifiers or {}, "Armored") then
                    allArmored = false
                    report.UnarmoredBatch = `wave {waveIndex} {batch.Type}`
                end
            end
        end
        H.Check("every wave batch is Armored", allArmored, report.UnarmoredBatch)

        -- Trial Kenpachi equipment and passives
        local gamePlayer = currentGame:GetGamePlayer(player)
        local hotbar = gamePlayer.HotbarClass
        local slot = hotbar.Replica.Data.Slots and hotbar.Replica.Data.Slots["1"]
        local slotData = slot and slot.Data
        local trialEquipment = slotData and slotData.EquipmentData and slotData.EquipmentData["1"]
        H.Check("slot 1 is the owned KenpachiEVO", slotData ~= nil and slotData.Asset == REQUIRED_UNIT)
        H.Check(
            "trial Kenpachi has KenpachiEquipment2",
            trialEquipment ~= nil and trialEquipment.Asset == TRIAL_EQUIPMENT
        )
        if trialEquipment then
            local fullRolls, detail = allRollsEqual(trialEquipment, 1)
            H.Check("every trial equipment roll Value is 1", fullRolls, detail)
        end

        -- Accept the start vote the same way the AutoVoteStart setting does, then let
        -- wave 1 spawn.
        local votePrompt = waitFor(15, function()
            return currentGame.Maid.GameMaid ~= nil and currentGame.Maid.GameMaid.VotePrompt ~= nil
        end) and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            votePrompt:Request_Response(player, true)
        end
        H.Check(
            "trial match becomes active",
            waitFor(20, function()
                return currentGame:IsActive()
            end)
        )
        H.SetSpeed(3)

        -- Enemies carry Armored
        local armoredEnemy = waitFor(45, function()
            for _, enemy in currentGame.Enemies or {} do
                local modifiers = enemy.Replica and enemy.Replica.Data.Modifiers
                if modifiers and (table.find(modifiers, "Armored") or modifiers.Armored) then
                    return true
                end
            end
            return false
        end)
        local enemyCount = 0
        for _ in currentGame.Enemies or {} do
            enemyCount += 1
        end
        H.Check("spawned enemies carry Armored", armoredEnemy, `{enemyCount} enemies seen`)

        -- Placed after waves start; units placed during match start-up are cleared.
        local function placeTrialKenpachi()
            if slotData then
                local origin = CFrame.new(0, 5, 0)
                local unit = gamePlayer:CreateUnit(deepCopy(slotData), nil, origin, true)
                H.Check("trial Kenpachi can be placed", unit ~= nil)
                if unit then
                    unit:Initialize()
                    gamePlayer:AddGameUnit(unit, { IgnorePlacementStats = true, AutoUpgradeDisabled = true })
                    task.wait(1)
                    report.StateAtPlacement = currentGame.Replica.Data.CurrentGameState
                    if not H.Check("trial Kenpachi stays placed", unit.Replica ~= nil) then
                        return
                    end
                    local passives = unit.Replica.Data.Passives or {}
                    report.PassiveParameters = {}
                    for _, name in EX_PASSIVES do
                        H.Check(`{name} is loaded`, passives[name] ~= nil)
                        report.PassiveParameters[name] = passives[name]
                    end
                    for _, name in OVERRIDDEN_PASSIVES do
                        H.Check(`{name} is removed`, passives[name] == nil)
                    end
                    H.Check("Demons Presence zone is exposed", (unit :: any).DemonsPresenceZone ~= nil)

                    -- EX P1/P2: a stun is cleansed at once and starts Berserk
                    local zone = (unit :: any).DemonsPresenceZone
                    local sizeBefore = zone and zone:GetSizeMultiplier()
                    unit:Stun({ Duration = 3 })
                    task.wait(0.5)
                    H.Check("stun is cleansed immediately", not unit:IsStunned())
                    if zone then
                        report.PresenceSize = { Before = sizeBefore, DuringStunBerserk = zone:GetSizeMultiplier() }
                        H.Check(
                            "stun Berserk resizes Demons Presence",
                            zone:GetSizeMultiplier() ~= sizeBefore,
                            `{sizeBefore} -> {zone:GetSizeMultiplier()}`
                        )
                    end

                    -- EX P2: buffs from another source are refused
                    local buffsBefore = #unit.ReceivedBuffs
                    local outside = unit:ApplyBuff(
                        unit,
                        {
                            Source = "WeatheredSwordScenario",
                            Stat = "Damage",
                            Value = 0.1,
                            Type = "Multiply",
                            Duration = 1
                        } :: any
                    )
                    H.Check("external buff is refused", outside == nil and #unit.ReceivedBuffs == buffsBefore)
                    if outside then
                        outside:Destroy()
                    end
                end
            end
        end

        placeTrialKenpachi()

        -- Owned equipment is untouched
        H.Check(
            "owned equipment unchanged by the trial",
            deepEqual(playerClass:Get({ "EquipmentData" }) or {}, equipmentBefore)
        )
        H.Check("owned units unchanged by the trial", deepEqual(playerClass:Get({ "UnitData" }) or {}, unitsBefore))

        -- Win grants the Inept sword
        H.WinNow()
        task.wait(2)
        H.Check(
            "WinNow grants IneptWeatheredSword x1",
            countAsset(playerClass, INEPT) == ineptBefore + 1,
            `{ineptBefore} -> {countAsset(playerClass, INEPT)}`
        )
        endActiveGame(H)

        -- Combine: Hair Bells + Inept sword -> Weathered Sword with rolls carried over
        if countAsset(playerClass, INEPT) == 0 then
            playerClass:AddEquipment(INEPT)
        end
        local sourceInfo = Information.Equipment:GetInfo(SOURCE_EQUIPMENT)
        local sourceStats = {}
        for index in sourceInfo.Stats do
            sourceStats[index] = { Type = 1, Value = math.round((0.11 + index * 0.27) * 100) / 100 }
        end
        local sourceId = playerClass:AddEquipment(SOURCE_EQUIPMENT, nil, { Stats = sourceStats })
        H.Check("granted a Hair Bells to combine", sourceId ~= nil)

        local before = {
            Source = countAsset(playerClass, SOURCE_EQUIPMENT),
            Inept = countAsset(playerClass, INEPT),
            Result = countAsset(playerClass, TRIAL_EQUIPMENT)
        }
        local resultIdsBefore = findEquipmentIds(playerClass, TRIAL_EQUIPMENT)
        local recipe = Information.Crafting:GetRecipe(TRIAL_EQUIPMENT, 1, "Armory Forge")
        H.Check("Armory Forge has the transfer recipe", recipe ~= nil and recipe.EquipmentTransfer ~= nil)
        local craftResult = Nodes.CRAFT_CUSTOM_RECIPE:InvokeSelf(player, TRIAL_EQUIPMENT, recipe, 1, sourceId)
        task.wait(0.5)
        H.Check(
            "craft returned a result",
            type(craftResult) == "table" and craftResult[1] ~= nil,
            tostring(craftResult)
        )
        H.Check("craft consumed one Hair Bells", countAsset(playerClass, SOURCE_EQUIPMENT) == before.Source - 1)
        H.Check("craft consumed one Inept sword", countAsset(playerClass, INEPT) == before.Inept - 1)
        H.Check("craft gave one KenpachiEquipment2", countAsset(playerClass, TRIAL_EQUIPMENT) == before.Result + 1)

        local newId = nil
        for id in findEquipmentIds(playerClass, TRIAL_EQUIPMENT) do
            if not resultIdsBefore[id] then
                newId = id
            end
        end
        local newData = newId and playerClass:GetEquipmentData(newId)
        if newData then
            for index = 1, 2 do
                local inherited = newData.Stats[index] and newData.Stats[index].Value
                local expected = sourceStats[index] and sourceStats[index].Value
                H.Check(
                    `slot {index} roll carried over`,
                    expected ~= nil and inherited == expected,
                    `{inherited} vs {expected}`
                )
            end
        end

        -- Equip restriction
        if newId then
            local otherUnitId = nil
            for id, data in playerClass:Get({ "UnitData" }) or {} do
                if data.Asset ~= REQUIRED_UNIT and data.Asset ~= "Kenpachi" then
                    otherUnitId = id
                    break
                end
            end
            if otherUnitId then
                pcall(function()
                    playerClass:EquipEquipment(newId, otherUnitId, 1)
                end)
                H.Check(
                    "KenpachiEquipment2 refuses a non-Kenpachi unit",
                    playerClass:Get({ "EquipmentData", newId, "Equipped" }) == nil
                )
            else
                H.Check("found a non-Kenpachi unit to test equipping", false)
            end
        end

        -- Status effect details for the Dismember factor key
        local dismember = Information.StatusEffects
            and Information.StatusEffects.Effects
            and Information.StatusEffects.Effects.Dismember
        if dismember then
            report.DismemberInfo = {}
            for key, value in dismember do
                if type(value) ~= "table" and type(value) ~= "userdata" then
                    report.DismemberInfo[key] = value
                end
            end
        end

        for _, tag in { "KenpachiEquipment2", "WeatheredSword", "TrialHotbar", "EquipmentTransfer", "UnitTrial" } do
            local errors = H.GetErrors(mark, tag)
            H.Check(`no {tag} warnings or errors`, #errors == 0, if errors[1] then errors[1].Message else nil)
        end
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
        Restored = restored,
        Report = report
    }
end
