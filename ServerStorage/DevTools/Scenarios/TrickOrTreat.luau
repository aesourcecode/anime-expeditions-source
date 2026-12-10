-- 5.0 Trick or Treat notification hook on Ricky's player. Step "Treat" or "Trick" fires
-- the server-only node directly. Nothing is granted or saved; this only checks the
-- notification path. Steps "DoorTreat" and "DoorTrick" go through Udi's door code
-- (EventSystem.Events.HalloweenDoors): DoorTreat grants candy corn and expects the toast;
-- DoorTrick opens a real door and expects the TRICK! banner at once and the Trick stage
-- to start >= 4 s later. Both restore Ricky's data and end any match they start. Steps
-- "TeamToggle" and "TeamAutoVote" check the pre-game team choice and restore the same
-- way. "TeamPreviewStart" and "TeamPreviewVote" hold a match open for screenshots: wrap
-- them in BeginSession and EndSession.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes) :: any
local TrickInfo = require(ReplicatedStorage.Shared.Information.Events.HalloweenDoors) :: any

const SETTLE_TIME = 0.3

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

-- Same queue data as the door, with a fixed map so runs are comparable.
local function startTrickMatch(H: any): any
    local player = H.GetPlayer()
    local previousGame = H.GetGame()
    local queueData = TrickInfo:GetTrickQueueData(1)
    queueData.HostUserId = player.UserId
    Nodes.START_GAME:FireSelf({ Players = { player }, QueueData = queueData })

    local deadline = os.clock() + 60
    repeat
        local currentGame = H.GetGame()
        if currentGame and currentGame ~= previousGame then
            local gameMaid = currentGame.Maid.GameMaid
            if currentGame:IsActive() or (gameMaid and gameMaid.VotePrompt) then
                return currentGame
            end
        end
        task.wait(0.25)
    until os.clock() > deadline
    error("the Trick match did not reach its start vote in time")
end

local function isPresetHotbar(hotbar: any): boolean
    local slots = hotbar:GetSlots()
    local count = 0
    for _ in slots do
        count += 1
    end
    if count ~= #TrickInfo.HotbarInfo then
        return false
    end

    for index, unitInfo in TrickInfo.HotbarInfo do
        local slot = slots[tostring(index)]
        if not slot or slot.ID or not slot.Data then
            return false
        end
        if slot.Data.Asset ~= unitInfo.Asset or slot.Data.Trait ~= unitInfo.Trait then
            return false
        end
        if not deepEqual(slot.Data.EquipmentData, unitInfo.EquipmentData) then
            return false
        end
    end
    return true
end

local function isOwnHotbar(hotbar: any, playerClass: any): boolean
    local ids = {}
    for slotIndex, slot in hotbar:GetSlots() do
        ids[slotIndex] = slot.ID
    end
    return deepEqual(ids, playerClass:GetHotbarData())
end

-- Placement position doesn't matter here, so skip the map check for this one call.
local function placePhantom(gamePlayer: any, player: Player, unitData: any, unitId: string?): any
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart
    gamePlayer.VerifyUnitPlacement = function()
        return true
    end
    local phantom, reason = gamePlayer:PlacePhantom(unitData, unitId, root.CFrame)
    gamePlayer.VerifyUnitPlacement = nil
    return phantom, reason
end

local function checkTeamToggle(H: any)
    local player = H.GetPlayer()
    local playerClass: index<typeof(require("@game/ServerStorage/Modules/PlayerClasses")), Player> = H.GetPlayerClass()
    local presetBefore = HttpService:JSONEncode(TrickInfo.HotbarInfo)
    H.SetData({ "Settings", "AutoVoteStart" }, false)

    local currentGame = startTrickMatch(H)
    local gamePlayer = currentGame:GetGamePlayer(player)
    local hotbar = gamePlayer.HotbarClass

    local function teamMode(): string?
        return gamePlayer.Replica.Data.TeamMode
    end
    local function request(mode: any)
        currentGame:Request_SetTeamMode(player, mode)
        task.wait(SETTLE_TIME)
    end
    local function isPresetUnchanged(): boolean
        return HttpService:JSONEncode(TrickInfo.HotbarInfo) == presetBefore
    end

    -- Default
    H.Check("starts on Preset", teamMode() == "Preset", tostring(teamMode()))
    H.Check("starts with the preset hotbar", isPresetHotbar(hotbar))
    H.Check("Preset can't be edited", hotbar:IsUnitManagementAllowed() == false)

    -- Saved team edits while on Preset
    local savedSlot, savedUnit = next(playerClass:GetHotbarData())
    H.Check("Ricky has a saved team to test with", savedUnit ~= nil)
    Nodes.UNIT_UNEQUIP:FireSelf(player, savedUnit)
    task.wait(SETTLE_TIME)
    H.Check("Preset refuses a team edit", playerClass:GetHotbarUnit(savedSlot) == savedUnit)
    playerClass:UnequipUnit(savedUnit)
    task.wait(SETTLE_TIME)
    H.Check("a saved team change leaves the preset slots alone", isPresetHotbar(hotbar))
    playerClass:EquipUnit(savedUnit, savedSlot)
    task.wait(SETTLE_TIME)
    H.Check("a saved team equip leaves the preset slots alone", isPresetHotbar(hotbar))

    -- Preset to Own
    local phantom, reason = placePhantom(gamePlayer, player, hotbar:GetAssetDataFromSlotIndex(1), nil)
    H.Check("preset phantom placed", phantom ~= nil, tostring(reason))
    request("Own")
    H.Check("switches to Own", teamMode() == "Own", tostring(teamMode()))
    H.Check("Own hotbar matches the saved team", isOwnHotbar(hotbar, playerClass))
    H.Check("Own can be edited", hotbar:IsUnitManagementAllowed() == true)
    H.Check("switching to Own clears the preset phantom", next(gamePlayer.GamePhantoms) == nil)

    -- Editing in Own
    Nodes.UNIT_UNEQUIP:FireSelf(player, savedUnit)
    task.wait(SETTLE_TIME)
    H.Check("Own edit changes the saved team", playerClass:GetHotbarUnit(savedSlot) == nil)
    H.Check("Own edit changes the hotbar", hotbar:GetSlotData(savedSlot) == nil)
    H.Check("Own edit leaves HotbarInfo unchanged", isPresetUnchanged())

    -- Own to Preset, keeping the edit
    request("Preset")
    H.Check("switches back to Preset", teamMode() == "Preset", tostring(teamMode()))
    H.Check("Preset is restored exactly after an Own edit", isPresetHotbar(hotbar))
    H.Check("Preset can't be edited after switching back", hotbar:IsUnitManagementAllowed() == false)
    H.Check("the Own edit stays on the saved team", playerClass:GetHotbarUnit(savedSlot) == nil)

    -- Back to Own with the edit, then an own unit phantom
    request("Own")
    H.Check("Own reloads the edited team", isOwnHotbar(hotbar, playerClass) and hotbar:GetSlotData(savedSlot) == nil)
    Nodes.UNIT_EQUIP:FireSelf(player, savedUnit, savedSlot)
    task.wait(SETTLE_TIME)
    H.Check("Own equip reaches the hotbar", hotbar:GetAssetIDFromSlotIndex(savedSlot) == savedUnit)
    phantom, reason = placePhantom(gamePlayer, player, hotbar:GetAssetDataFromAssetID(savedUnit), savedUnit)
    H.Check("own phantom placed", phantom ~= nil, tostring(reason))
    request("Preset")
    H.Check("switching to Preset clears the own phantom", next(gamePlayer.GamePhantoms) == nil)

    -- Refused requests
    local mark = H.Mark()
    local savedTeam = table.clone(playerClass:GetHotbarData())
    H.SetData({ "HotbarData" }, {})
    request("Own")
    H.Check("an empty saved team can't pick Own", teamMode() == "Preset" and isPresetHotbar(hotbar))
    H.Check("an empty saved team gets a warning", #H.GetNotifications(mark, "any units equipped") == 1)
    H.SetData({ "HotbarData" }, savedTeam)
    for _, badMode in { "Bogus", 5, {}, false } do
        request(badMode)
    end
    currentGame:Request_SetTeamMode(player, nil)
    H.Check("bad modes are refused", teamMode() == "Preset" and isPresetHotbar(hotbar))

    -- Game start
    request("Own")
    currentGame.Maid.GameMaid.VotePrompt:Request_Response(player, true)
    local deadline = os.clock() + 20
    while not currentGame:IsActive() and os.clock() < deadline do
        task.wait(0.1)
    end
    H.Check("the vote starts the game", currentGame:IsActive())
    task.wait(SETTLE_TIME)
    H.Check("Own can't be edited after the game starts", hotbar:IsUnitManagementAllowed() == false)
    request("Preset")
    H.Check("a switch is refused after the game starts", teamMode() == "Own" and isOwnHotbar(hotbar, playerClass))
    H.Check("HotbarInfo is unchanged at the end", isPresetUnchanged())
end

-- The start vote stays honoured here, so the match goes straight in on Preset.
local function checkTeamAutoVote(H: any)
    local mark = H.Mark()
    H.SetData({ "Settings", "AutoVoteStart" }, true)
    local currentGame = startTrickMatch(H)
    local gamePlayer = currentGame:GetGamePlayer(H.GetPlayer())
    local deadline = os.clock() + 20
    while not currentGame:IsActive() and os.clock() < deadline do
        task.wait(0.1)
    end
    H.Check("AutoVoteStart starts the game on its own", currentGame:IsActive())
    H.Check(
        "AutoVoteStart stays on Preset",
        gamePlayer.Replica.Data.TeamMode == "Preset" and isPresetHotbar(gamePlayer.HotbarClass)
    )
    H.Check("AutoVoteStart isn't refused for an empty hotbar", #H.GetNotifications(mark, "units equipped") == 0)
end

local function runRestoringData(H: any, check: (H: any) -> ())
    local mark = H.Mark()
    local snapshot = H.SnapshotData()
    H.CaptureNotifications()
    local ok, err = pcall(check, H)
    if not ok then
        H.Check(`scenario ran without throwing: {tostring(err)}`, false)
    end
    H.StopCapture()

    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
    task.wait(1)
    local restored = H.RestoreData(snapshot)
    local remaining = H.DiffData(snapshot)
    H.Check("data restored to the snapshot", #remaining == 0, table.concat(remaining, ", "))

    local errors = {}
    for _, entry in H.GetErrors(mark) do
        table.insert(errors, entry.Message)
    end
    return { Restored = restored, Remaining = remaining, Summary = H.Summary(), Errors = errors }
end

return function(H: any, step: string)
    local mark = H.Mark()
    local player = H.GetPlayer()
    if step == "Treat" then
        H.CaptureNotifications()
        Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Treat", 25)
        task.wait(0.5)
        local found = false
        for _, note in H.GetNotifications(nil, "Treat!") do
            found = true
        end
        H.StopCapture()
        H.Check("treat notification sent", found)
    elseif step == "Trick" then
        Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Trick")
        Nodes.TRICK_OR_TREAT_RESULT:FireSelf(player, "Bogus")
        Nodes.TRICK_OR_TREAT_RESULT:FireSelf("not a player", "Treat", 5)
        task.wait(0.5)
    elseif step == "TeamToggle" then
        return runRestoringData(H, checkTeamToggle)
    elseif step == "TeamAutoVote" then
        return runRestoringData(H, checkTeamAutoVote)
    elseif step == "TeamPreviewStart" then
        H.SetData({ "Settings", "AutoVoteStart" }, false)
        startTrickMatch(H)
        local playerGui = player:WaitForChild("PlayerGui")
        if not playerGui:FindFirstChild("EventActionProbe") then
            ServerStorage.DevTools.EventActionProbe:Clone().Parent = playerGui
        end
        return { Started = true }
    elseif step == "TeamPreviewVote" then
        local currentGame = H.GetGame()
        currentGame.Maid.GameMaid.VotePrompt:Request_Response(player, true)
        local deadline = os.clock() + 20
        while not currentGame:IsActive() and os.clock() < deadline do
            task.wait(0.1)
        end
        return { Active = currentGame:IsActive() }
    elseif step == "DoorTreat" or step == "DoorTrick" then
        local event = Nodes.EVENT_GET:InvokeSelf("HalloweenDoors")
        H.Check("HalloweenDoors event loaded", event ~= nil)
        if not event then
            return { Summary = H.Summary() }
        end
        H.Check("HalloweenDoors active", event:IsActive() == true)
        local snapshot = H.SnapshotData()
        local report: any = {}
        local warningNode = Nodes.SEND_GAME_WARNING
        local rawFireClient = rawget(warningNode, "FireClient")
        local ok, err = pcall(function()
            if step == "DoorTreat" then
                H.CaptureNotifications()
                local amount = event.EventInfo.DoorTreatAmount or 25
                local before = H.GetItemAmount("CandyCorn")
                event:GiveTreat(player)
                task.wait(0.5)
                report.CandyBefore = before
                report.CandyAfter = H.GetItemAmount("CandyCorn")
                H.Check(
                    "candy corn granted by the door",
                    report.CandyAfter == before + amount,
                    `{before} -> {report.CandyAfter}`
                )
                H.Check(`toast "Treat! +{amount}" sent`, #H.GetNotifications(nil, `Treat! +{amount}`) == 1)
                H.StopCapture()
                return
            end

            local doorName = next(event.Doors)
            H.Check("a door is spawned", doorName ~= nil)
            if not doorName then
                return
            end
            report.Door = doorName
            report.TrickChance = event.EventInfo.TrickChance

            local warnings = {}
            local originalFireClient = warningNode.FireClient
            warningNode.FireClient = function(self: any, target: any, data: any, ...: any)
                if target == player and typeof(data) == "table" then
                    table.insert(warnings, {
                        Time = os.clock(),
                        Label = data.Label,
                        Duration = (data.EndTime or 0) - (data.StartTime or 0)
                    })
                end
                return originalFireClient(self, target, data, ...)
            end
            local trickAt: number? = nil
            local originalStartTrick = event.StartTrick
            event.StartTrick = function(self: any, target: Player)
                trickAt = os.clock()
                return originalStartTrick(self, target)
            end

            local previousGame = H.GetGame()
            local openedAt = os.clock()
            event:OpenDoor(player, doorName)
            local deadline = os.clock() + 10
            while not trickAt and os.clock() < deadline do
                task.wait(0.1)
            end
            local newGame = nil
            deadline = os.clock() + 30
            repeat
                local currentGame = H.GetGame()
                if currentGame and currentGame ~= previousGame then
                    newGame = currentGame
                end
                task.wait(0.25)
            until newGame or os.clock() > deadline

            local trickWarning = nil
            for _, entry in warnings do
                if entry.Label == "TRICK!" then
                    trickWarning = entry
                    break
                end
            end
            report.BannerDelay = trickWarning and trickWarning.Time - openedAt
            report.BannerDuration = trickWarning and trickWarning.Duration
            report.TrickDelay = trickAt and trickAt - openedAt
            report.Gamemode = newGame and newGame:GetGamemode()
            H.Check(
                "TRICK! banner sent when the door opens",
                trickWarning ~= nil and trickWarning.Time - openedAt < 0.5
            )
            H.Check("trick teleport waits for the banner (>= 4 s)", trickAt ~= nil and trickAt - openedAt >= 3.9)
            H.Check("Trick stage started", report.Gamemode == "HalloweenTrick", tostring(report.Gamemode))
        end)
        if not ok then
            H.Check(`scenario ran without throwing: {tostring(err)}`, false)
        end

        warningNode.FireClient = rawFireClient
        event.StartTrick = nil
        H.StopCapture()
        local currentGame = H.GetGame()
        if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
            H.DestroyGame()
        end
        task.wait(1)
        report.Restored = H.RestoreData(snapshot)
        local remaining = H.DiffData(snapshot)
        H.Check("data restored to the snapshot", #remaining == 0, table.concat(remaining, ", "))
        local errors = {}
        for _, entry in H.GetErrors(mark) do
            table.insert(errors, entry.Message)
        end
        report.Summary = H.Summary()
        report.Errors = errors
        return report
    end
    local errors = {}
    for _, entry in H.GetErrors(mark) do
        table.insert(errors, entry.Message)
    end
    return { Summary = H.Summary(), Errors = errors }
end
