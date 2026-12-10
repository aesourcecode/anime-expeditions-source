-- Studio-only tutorial match test on Ricky's player, driven step by step through the
-- bridge: bridge:Invoke("Scenario", "Tutorial", action, ...) Actions: Begin, Status,
-- Place(slot), Upgrade, Ack(name), Targeting, AutoUpgrade, Win, Quit, End. Lobby (AE-20):
-- BeginLobby, LobbyStatus, LobbySummon(simulated), LobbyRealSummon, ShowResults,
-- PromptClosed, LobbyEquipBest, LobbyFeed. Quests (AE-23): BeginQuests(step),
-- QuestStatus, Progress(type, amount, conditions), Teleport(area). Quit (AE-27): QuitNow
-- (fires QUIT_TUTORIAL twice), TryUnpin(quest). Begin snapshots Ricky's data and makes
-- him a new player; End restores the snapshot. Each Begin also saves Tutorial.TestRestore
-- in the profile, so Recover(force?) can undo a test whose snapshot was lost because play
-- stopped before End.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GEM = "Gem"
local QUEST_CATEGORY = "Tutorial"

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

-- The tutorial fields a test changes, as they were before it started.
local function testRecord(H: any): { [string]: any }
    local tutorial = deepCopy(H.GetData({ "Tutorial" }))
    if tutorial and tutorial.TestRestore then
        return tutorial.TestRestore
    end
    return {
        Tutorial = tutorial,
        NewPlayer = H.GetData({ "NewPlayer" }) == true,
        Quests = deepCopy(H.GetData({ "QuestData", QUEST_CATEGORY })),
        Gems = H.GetItemAmount(GEM)
    }
end

-- Tutorial captions are unit dialogue lines (PlayerClass:SendDialogue), which the harness
-- notification capture doesn't see, so each Begin records them here too.
local dialogue: { { Time: number, Message: string } } = {}
local stopDialogue: (() -> ())? = nil

local function captureDialogue(H: any)
    if stopDialogue then
        return
    end
    local playerClass = H.GetPlayerClass()
    assert(rawget(playerClass, "SendDialogue") == nil, "SendDialogue is already overridden")
    local original = playerClass.SendDialogue
    table.clear(dialogue)
    playerClass.SendDialogue = function(self: any, line: any, ...: any)
        table.insert(dialogue, { Time = os.clock(), Message = tostring(line and line.Text) })
        return original(self, line, ...)
    end
    stopDialogue = function()
        playerClass.SendDialogue = nil
    end
end

local function stopDialogueCapture()
    if stopDialogue then
        stopDialogue()
        stopDialogue = nil
    end
end

-- Notifications and dialogue lines since the session began, oldest first.
local function getCaptions(H: any): { string }
    local entries = {}
    for _, entry in H.GetNotifications(0) do
        table.insert(entries, entry)
    end
    for _, entry in dialogue do
        table.insert(entries, entry)
    end
    table.sort(entries, function(a, b)
        return a.Time < b.Time
    end)
    local captions = {}
    for _, entry in entries do
        table.insert(captions, entry.Message)
    end
    return captions
end

local function getNodes(): any
    return require(ReplicatedStorage.Nodes) :: any
end

local function getGamePlayer(H: any): any
    local currentGame = H.GetGame()
    return currentGame and currentGame:GetGamePlayer(H.GetPlayer())
end

local function findUnit(gamePlayer: any, asset: string): any
    for _, unit in gamePlayer.GameUnits do
        local data = unit:GetUnitData()
        if data and data.Asset == asset and not unit:IsClone() and not unit:IsSubUnit() then
            return unit
        end
    end
    return nil
end

local function status(H: any): { [string]: any }
    local currentGame = H.GetGame()
    local gamePlayer = getGamePlayer(H)
    local units = {}
    if gamePlayer then
        for _, unit in gamePlayer.GameUnits do
            local data = unit:GetUnitData()
            table.insert(units, `{data and data.Asset or "?"} U{unit:GetUpgrade()} {unit:GetTargetPriority()}`)
        end
    end
    return {
        Gamemode = currentGame and currentGame:GetGamemode(),
        Active = currentGame and currentGame:IsActive(),
        State = currentGame and currentGame:GetCurrentGameState(),
        Wave = currentGame and currentGame:GetWave(),
        BaseHealth = currentGame and currentGame:GetBaseHealth(),
        Tutorial = H.GetData({ "Tutorial" }),
        NewPlayer = H.GetData({ "NewPlayer" }),
        Held = H.GetPlayer():GetAttribute("FirstMatchGuideHeldGame") ~= nil,
        Yen = gamePlayer and gamePlayer:GetYen(),
        Kills = gamePlayer and gamePlayer.Replica.Data.TotalKills,
        Hotbar = gamePlayer and gamePlayer.HotbarClass.Replica.Data.Slots,
        Units = units,
        Gems = H.GetItemAmount(GEM),
        Captions = getCaptions(H)
    }
end

local function findPlacement(H: any, gamePlayer: any, slotIndex: number): (any, any, CFrame?)
    local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils) :: any
    local AutoPlayUtils = require(ReplicatedStorage.Shared.Information.AutoPlayUtils) :: any
    local currentGame = H.GetGame()
    local hotbar = gamePlayer.HotbarClass
    local data = hotbar:GetAssetDataFromSlotIndex(slotIndex)
    local id = hotbar:GetAssetIDFromSlotIndex(slotIndex)
    local paths = currentGame.MapClass:GetPaths()
    local _, path = next(paths)
    local origin = path[1]:Lerp(path[2], 0.4)
    local halfHeight = UnitUtils:GetUnitBoundingBoxSize(data.Asset).Y / 2
    local random = Random.new(7)
    for attempt = 1, 80 do
        local cframe = AutoPlayUtils:GetRandomPlacementCFrame(
            CFrame.new(origin),
            0,
            6 + attempt,
            halfHeight,
            currentGame.MapClass:GetMap(),
            random
        )
        if cframe and gamePlayer:CanPlaceUnit(data, id, cframe, false) == true then
            return data, id, cframe
        end
    end
    return data, id, nil
end

local actions = {}

function actions.Begin(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
    local record = testRecord(H)
    H.BeginSession()
    captureDialogue(H)
    H.SetData({ "NewPlayer" }, true)
    H.SetData({ "Tutorial" }, { Status = "Active", Step = 0, TestRestore = record })
    getNodes().PLAYER_REPLICA_RECEIVED:FireSelf(H.GetPlayer())

    local deadline = os.clock() + 40
    repeat
        task.wait(0.5)
        currentGame = H.GetGame()
    until (currentGame and currentGame:GetGamemode() == "Tutorial" and currentGame:IsActive()) or os.clock() > deadline
    task.wait(1.5)
    return status(H)
end

function actions.Status(H: any)
    return status(H)
end

function actions.Place(H: any, slotIndex: number)
    local gamePlayer = getGamePlayer(H)
    local data, id, cframe = findPlacement(H, gamePlayer, slotIndex)
    assert(cframe, "no legal placement found")
    local unit, reason = gamePlayer:PlaceUnit(data, id, cframe)
    task.wait(1)
    local result = status(H)
    result.Placed = unit ~= nil
    result.Reason = reason
    return result
end

function actions.Upgrade(H: any)
    local gamePlayer = getGamePlayer(H)
    local Steps = require(ReplicatedStorage.Shared.Information.TutorialSteps) :: any
    local unit = findUnit(gamePlayer, Steps.Match.Unit)
    assert(unit, "tutorial unit not placed")
    local upgraded = gamePlayer:UpgradeUnit(unit.ID, unit:GetUpgrade() + 1)
    task.wait(1)
    local result = status(H)
    result.Upgraded = upgraded
    return result
end

function actions.Ack(H: any, name: string)
    getNodes().TUTORIAL_ACKNOWLEDGE:FireSelf(H.GetPlayer(), name)
    task.wait(1)
    return status(H)
end

function actions.Targeting(H: any)
    local gamePlayer = getGamePlayer(H)
    local Steps = require(ReplicatedStorage.Shared.Information.TutorialSteps) :: any
    local unit = findUnit(gamePlayer, Steps.Match.Unit)
    gamePlayer:ChangeUnitPriority(unit.ID)
    task.wait(1)
    return status(H)
end

function actions.AutoUpgrade(H: any)
    local gamePlayer = getGamePlayer(H)
    local Steps = require(ReplicatedStorage.Shared.Information.TutorialSteps) :: any
    local unit = findUnit(gamePlayer, Steps.Match.Unit)
    gamePlayer:ChangeUnitAutoUpgradePriority(unit.ID)
    task.wait(1)
    return status(H)
end

-- DEV-149: moves the leading live enemy near the end of its path, past the placed units,
-- so the tutorial's "enemies are getting past" pause can be checked without waiting for a
-- real leak.
function actions.Escape(H: any, waypointsFromEnd: number?)
    local currentGame = H.GetGame()
    local moved
    for _, enemy in currentGame.Enemies do
        if enemy.Alive and enemy.Replica and not enemy.Replica.Data.Finished then
            local path = currentGame.MapClass:GetPath(enemy:GetPathIndex())
            local waypoint = math.max(1, #path - 1 - (waypointsFromEnd or 1))
            enemy:SetPathPosition(waypoint, 0.5)
            moved = `{enemy:GetPathIndex()}:{waypoint}/{#path}`
            break
        end
    end
    task.wait(2)
    local result = status(H)
    result.Moved = moved
    return result
end

function actions.Win(H: any)
    local before = H.GetItemAmount(GEM)
    H.WinNow()
    task.wait(3)
    local result = status(H)
    result.GemsGained = H.GetItemAmount(GEM) - before
    return result
end

-- Skip from mid-tutorial, twice: rewards and the fallback unit must arrive once.
function actions.Quit(H: any)
    H.SetData({ "NewPlayer" }, true)
    H.SetData({ "Tutorial" }, { Status = "Active", Step = 12, TestRestore = testRecord(H) })
    local before = H.GetItemAmount(GEM)
    local nodes = getNodes()
    nodes.QUIT_TUTORIAL:FireSelf(H.GetPlayer())
    task.wait(0.5)
    local afterFirst = H.GetItemAmount(GEM)
    nodes.QUIT_TUTORIAL:FireSelf(H.GetPlayer())
    task.wait(0.5)
    local result = status(H)
    result.FirstQuitGems = afterFirst - before
    result.SecondQuitGems = H.GetItemAmount(GEM) - afterFirst
    result.Equipped = H.GetPlayerClass():GetHotbarData()
    return result
end

local function lobbyStatus(H: any): { [string]: any }
    local playerClass = H.GetPlayerClass()
    local hotbar = {}
    for slot, unitId in playerClass:GetHotbarData() do
        local data = playerClass:GetUnitData(unitId)
        hotbar[tostring(slot)] = data and `{data.Asset} L{data.Level or 1} E{data.EXP or 0}` or unitId
    end
    local character = H.GetPlayer().Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    return {
        Tutorial = H.GetData({ "Tutorial" }),
        Gems = H.GetItemAmount(GEM),
        Hotbar = hotbar,
        Position = root and tostring(root.Position) or nil,
        Cutscene = playerClass:IsCutscenePlaying(),
        Captions = getCaptions(H)
    }
end

-- Lobby steps start from a won tutorial match with an empty team, like a new player.
function actions.BeginLobby(H: any)
    local record = testRecord(H)
    H.BeginSession()
    captureDialogue(H)
    H.SetData({ "NewPlayer" }, false)
    H.SetData({ "Tutorial" }, { Status = "Active", Step = 19, RewardsGranted = true, TestRestore = record })
    getNodes().UNIT_UNEQUIP_ALL:FireSelf(H.GetPlayer())
    task.wait(1)
    getNodes().PLAYER_REPLICA_RECEIVED:FireSelf(H.GetPlayer())
    task.wait(8)
    return lobbyStatus(H)
end

function actions.LobbyStatus(H: any)
    return lobbyStatus(H)
end

-- Fires the summon event a real 10x Standard summon fires, without rolling units.
function actions.LobbySummon(H: any, count: number?)
    getNodes().BANNER_SUMMONED:FireSelf("Standard", H.GetPlayer(), count or 10)
    task.wait(2)
    return lobbyStatus(H)
end

-- A real Standard summon, as the Summon button sends it: the cutscene and results prompt
-- show on the client.
function actions.LobbyRealSummon(H: any, count: number?)
    getNodes().BANNER_SUMMON:FireSelf(H.GetPlayer(), "Standard", count or 10)
    task.wait(1)
    return lobbyStatus(H)
end

-- Shows the click-through results screen a summon opens. Display only: nothing is
-- granted.
function actions.ShowResults(H: any)
    H.GetPlayerClass():PromptObtainedRewards(
        { { Asset = "Sabo", Amount = 1 }, { Asset = "Ichiraku", Amount = 1 } },
        true
    )
    task.wait(2)
    return lobbyStatus(H)
end

-- What the client sends when the player clicks through the last summoned unit.
function actions.PromptClosed(H: any)
    getNodes().PROMPT_CLOSED:FireSelf(H.GetPlayer(), 0)
    task.wait(1)
    return lobbyStatus(H)
end

function actions.LobbyEquipBest(H: any)
    local Information = require(ReplicatedStorage.Shared.Information) :: any
    local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils) :: any
    local playerClass = H.GetPlayerClass()
    local bestId, bestRank, bestDamage = nil, -1, -1
    for unitId, unitData in playerClass:Get({ "UnitData" }) or {} do
        local info = unitData.Asset and Information:GetAsset(unitData.Asset)
        local hasStats, stats = pcall(UnitUtils.GetUpgradeStats, UnitUtils, unitData.Asset, 0)
        if not info or not hasStats or not stats or stats.HitboxType == "Farm" or (stats.Farm or 0) > 0 then
            continue
        end
        local rank = table.find(Information.OrderedRarities, info.Rarity) or 0
        local damage = stats.Damage or 0
        if rank > bestRank or (rank == bestRank and damage > bestDamage) then
            bestId, bestRank, bestDamage = unitId, rank, damage
        end
    end
    getNodes().UNIT_EQUIP:FireSelf(H.GetPlayer(), bestId)
    task.wait(8)
    local result = lobbyStatus(H)
    result.BestUnit = bestId and playerClass:GetUnitData(bestId).Asset
    return result
end

function actions.LobbyFeed(H: any)
    local Information = require(ReplicatedStorage.Shared.Information) :: any
    local playerClass = H.GetPlayerClass()
    local unitId = playerClass:GetHotbarUnit("1")
    local food
    for itemName, itemData in playerClass:Get({ "ItemData" }) or {} do
        local info = Information:GetAsset(itemName) or {}
        if info.SubType == "Food" and (info.EXP or 0) > 0 and (itemData.Amount or 0) > 0 then
            food = itemName
            break
        end
    end
    assert(unitId and food, "no unit in slot 1 or no food")
    getNodes().UNIT_FEED:FireSelf(H.GetPlayer(), unitId, { [food] = 1 })
    task.wait(2)
    local result = lobbyStatus(H)
    result.Food = food
    return result
end

local function questStatus(H: any): { [string]: any }
    local quests = {}
    for quest, data in H.GetData({ "QuestData", "Tutorial", "Quests" }) or {} do
        quests[quest] = { Pinned = data.Pinned ~= nil, Completed = data.Completed, Claimed = data.Claimed }
    end
    return {
        Tutorial = H.GetData({ "Tutorial" }),
        Quests = quests,
        Gems = H.GetItemAmount(GEM),
        Captions = getCaptions(H)
    }
end

-- Starts the pinned quest phase at a tutorial step (30 = first quest).
function actions.BeginQuests(H: any, step: number?)
    local record = testRecord(H)
    H.BeginSession()
    captureDialogue(H)
    H.SetData({ "NewPlayer" }, false)
    H.SetData({ "Tutorial" }, { Status = "Active", Step = step or 30, RewardsGranted = true, TestRestore = record })
    getNodes().PLAYER_REPLICA_RECEIVED:FireSelf(H.GetPlayer())
    task.wait(5)
    return questStatus(H)
end

function actions.QuestStatus(H: any)
    return questStatus(H)
end

-- Same objective event the game fires, e.g. ("FinishMap", 1, { IsVictory = true, Gamemode =
-- "Story", ... }).
function actions.Progress(H: any, objectiveType: string, amount: number, conditions: {}?)
    getNodes().QUEST_INCREMENT_OBJECTIVE:FireSelf(H.GetPlayer(), objectiveType, amount, conditions or {}, 0)
    task.wait(5)
    return questStatus(H)
end

function actions.QuitNow(H: any)
    local before = H.GetItemAmount(GEM)
    local nodes = getNodes()
    nodes.QUIT_TUTORIAL:FireSelf(H.GetPlayer())
    task.wait(3)
    local afterFirst = H.GetItemAmount(GEM)
    nodes.QUIT_TUTORIAL:FireSelf(H.GetPlayer())
    task.wait(1)
    local currentGame = H.GetGame()
    local result = questStatus(H)
    result.FirstQuitGems = afterFirst - before
    result.SecondQuitGems = H.GetItemAmount(GEM) - afterFirst
    result.InTutorialMatch = currentGame ~= nil
        and currentGame:GetGamemode() == "Tutorial"
        and currentGame:GetGamePlayer(H.GetPlayer()) ~= nil
    result.Held = H.GetPlayer():GetAttribute("FirstMatchGuideHeldGame") ~= nil
    return result
end

function actions.TryUnpin(H: any, quest: string)
    getNodes().QUEST_PIN:FireSelf(H.GetPlayer(), "Tutorial", quest)
    task.wait(0.5)
    return questStatus(H)
end

function actions.OpenMenu(H: any, menu: string)
    getNodes().TOGGLE_MENU:FireClient(H.GetPlayer(), menu, true)
    task.wait(1.5)
    return true
end

function actions.Teleport(H: any, area: string)
    local mark = os.clock()
    local character = H.GetPlayer().Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local before = root and root.Position
    getNodes().TELEPORT_TO_AREA:FireSelf(H.GetPlayer(), area)
    task.wait(2)
    local warnings = {}
    for _, entry in H.GetNotifications(mark) do
        table.insert(warnings, entry.Message)
    end
    return {
        Moved = root ~= nil and before ~= nil and (root.Position - before).Magnitude > 5,
        Messages = warnings
    }
end

-- The tutorial unit's game id and current passives, for driving the unit view lessons.
function actions.UnitInfo(H: any)
    local Steps = require(ReplicatedStorage.Shared.Information.TutorialSteps) :: any
    local unit = findUnit(getGamePlayer(H), Steps.Match.Unit)
    assert(unit, "tutorial unit not placed")
    local passives = {}
    for name in unit.Replica.Data.Passives or {} do
        table.insert(passives, name)
    end
    return { Id = unit.ID, Passives = passives, TargetPriority = unit:GetTargetPriority() }
end

-- Clones DevTools.EventActionProbe into Ricky's PlayerGui, so the client can press unit
-- view buttons through the game's own Actions. RemoveProbe (and End) take it out again.
function actions.InstallProbe(H: any)
    local playerGui = H.GetPlayer():WaitForChild("PlayerGui")
    if not playerGui:FindFirstChild("EventActionProbe") then
        script.Parent.Parent.EventActionProbe:Clone().Parent = playerGui
    end
    return true
end

function actions.RemoveProbe(H: any)
    local probe = H.GetPlayer():WaitForChild("PlayerGui"):FindFirstChild("EventActionProbe")
    if probe then
        probe:Destroy()
    end
    return true
end

function actions.End(H: any)
    stopDialogueCapture()
    actions.RemoveProbe(H)
    return H.EndSession()
end

-- Puts the tutorial fields back from Tutorial.TestRestore when the session snapshot is
-- gone. force resets a record with no TestRestore to an existing player's: Completed, not
-- new, no tutorial quests. Items are left alone; GemsSinceStart reports what changed.
function actions.Recover(H: any, force: boolean?)
    local tutorial = H.GetData({ "Tutorial" }) or {}
    local record = tutorial.TestRestore
    assert(record or force, "no tutorial test record to recover")
    stopDialogueCapture()
    record = record or { Tutorial = { Status = "Completed", Step = 0 }, NewPlayer = false }

    local before = {
        Tutorial = deepCopy(tutorial),
        NewPlayer = H.GetData({ "NewPlayer" }),
        Quests = deepCopy(H.GetData({ "QuestData", QUEST_CATEGORY })),
        Gems = H.GetItemAmount(GEM)
    }
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        pcall(H.DestroyGame)
    end
    H.SetData({ "Tutorial" }, deepCopy(record.Tutorial) or { Status = "Completed", Step = 0 })
    H.SetData({ "NewPlayer" }, record.NewPlayer == true)
    H.SetData({ "QuestData", QUEST_CATEGORY }, deepCopy(record.Quests))
    return {
        Before = before,
        Tutorial = H.GetData({ "Tutorial" }),
        NewPlayer = H.GetData({ "NewPlayer" }),
        Quests = H.GetData({ "QuestData", QUEST_CATEGORY }),
        GemsSinceStart = if record.Gems then H.GetItemAmount(GEM) - record.Gems else nil
    }
end

return function(H: any, action: string, ...: any): any
    local handler = actions[action]
    assert(handler, `unknown action {action}`)
    return handler(H, ...)
end
