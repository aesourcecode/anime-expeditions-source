local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
-- game.Loaded never fires in edit mode, so stories would hang here
if not game:IsLoaded() and RunService:IsRunning() then
    game.Loaded:Wait()
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
const CameraShaker = require("@packages/CameraShaker")
local Information = require(Shared:WaitForChild("Information"))
local ItemUtils = require(Shared:WaitForChild("ItemUtils"))
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local StatUtils = require(Shared:WaitForChild("UnitUtils"):WaitForChild("StatUtils"))
local UnitUtils = require(Shared:WaitForChild("UnitUtils"))
local Utils = require(Shared:WaitForChild("Utils"))

if RunService:IsRunning() then
    Information:WaitForSync()
end

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local scope = Fusion.scoped(Fusion, State)

local Dependencies = {
    scope = scope,

    Information = Information,
    GeneralUtils = Utils,
    ItemUtils = ItemUtils,
    UnitUtils = UnitUtils,
    StatUtils = StatUtils,
    AssetLoader = AssetLoader,
    CameraShaker = CameraShaker,

    -- Shared States
    RawPlayerData = {},
    PlayerData = scope:Value(),
    SessionData = scope:Value(),
    PartyData = scope:Value(),
    PublicParties = scope:Value({}),
    GuildData = scope:Value(),
    TournamentData = scope:Value({}),
    ChallengeData = scope:Value({}),
    TournamentLeaderboard = scope:Value({}),
    HotbarState = scope:Value(),
    ActiveMountData = scope:Value(),
    EventData = scope:Value(),
    UpdateSchedule = scope:Value({}),
    PlayerOverheadData = scope:Value({}),
    PlayerChatMessages = scope:Value({}),

    -- Lobby States
    ShopData = scope:Value(),
    CalendarData = scope:Value({}),
    BattlepassData = scope:Value({}),
    BannerData = scope:Value(),

    -- Game States
    GameState = scope:Value(),
    GamePlayerState = scope:Value(),
    GameModifiers = scope:Value(),
    MapState = scope:Value(),
    IntermissionStart = scope:Value(),
    IntermissionTime = scope:Value(),

    GameUnits = scope:Value({}),
    GameUnitModels = scope:Value({}),
    GameUnitDPS = scope:Value({}),
    Buffs = scope:Value({}),
    Zones = scope:Value({}),
    Meters = scope:Value({}),
    Counters = scope:Value({}),
    Timers = scope:Value({}),
    Cooldowns = scope:Value({}),
    AbilityInputs = scope:Value({}),
    CardSelector = scope:Value({}),

    -- Sheet Synced
    Assets = scope:Value({}),
    Skins = scope:Value({}),
    Items = scope:Value({}),
    Traits = scope:Value({}),
    Crafting = scope:Value({}),
    Ascensions = scope:Value({}),
    Evolutions = scope:Value({}),
    StatusEffects = scope:Value({}),
    StageDrops = scope:Value({}),
    Equipment = scope:Value({}),
    Passives = scope:Value({}),
    Abilities = scope:Value({}),
    UnitLevelInfo = scope:Value({}),
    PlayerLevelInfo = scope:Value({}),
    Codes = scope:Value({}),
    Titles = scope:Value({}),
    Keywords = scope:Value({}),
    IndexRewards = scope:Value({}),
    Battlepass = scope:Value({}),

    Quests = scope:Value(Information.Quests),

    -- Internal States
    HoveringInstance = scope:Value(),
    SelectedInstance = scope:Value(),
    ForcedTooltipHover = scope:Value(),
    ForcedTooltipContent = scope:Value(),
    ForcedTooltipPosition = scope:Value(),
    ForcedTooltipAnchorPoint = scope:Value(),
    InputActions = scope:Value({})
}

-- Imported States local unitData, setState, setPath = scope:ImportState()
-- Dependencies.UnitData = unitData Dependencies.SetUnitData = setState
-- Dependencies.SetUnitDataPath = setPath

Dependencies.QuestData, Dependencies.SetQuestData, Dependencies.SetQuestDataPath = scope:ImportState()
Dependencies.GameState, Dependencies.SetGameState, Dependencies.SetGameStatePath = scope:ImportState()
Dependencies.GamePlayerState, Dependencies.SetGamePlayerState, Dependencies.SetGamePlayerStatePath = scope:ImportState()
Dependencies.GameUnits, Dependencies.SetGameUnits, Dependencies.SetGameUnitsPath = scope:ImportState()
Dependencies.EventData, Dependencies.SetEventData, Dependencies.SetEventDataPath = scope:ImportState()
Dependencies.EventInfo, Dependencies.SetEventInfo, Dependencies.SetEventInfoPath = scope:ImportState()

for assetType, typeInfo in Information.AssetTypes do
    if not typeInfo.DataKey then
        continue
    end

    local inventoryData, setState, setPath = scope:ImportState()
    Dependencies[typeInfo.DataKey] = inventoryData
    Dependencies[`Set{typeInfo.DataKey}`] = setState
    Dependencies[`Set{typeInfo.DataKey}Path`] = setPath
end

-- Connections
if RunService:IsRunning() then
    Nodes.QUEST_CATEGORY_LOADED:Connect(function()
        Dependencies.Quests:set(Information.Quests)
    end)
    Nodes.QUEST_CATEGORY_UNLOADED:Connect(function()
        Dependencies.Quests:set(Information.Quests)
    end)
    Nodes.LIVE_SYNC_SHEET_CHANGED:Connect(function(changedModule: string)
        if changedModule == "StarQuestData" or changedModule == "UnitQuestData" then
            Dependencies.Quests:set(Information.Quests)
        end
    end)
else
    -- Load mock dependencies when using UI preview plugin
    Dependencies = require(script.Mock)(Dependencies) :: typeof(Dependencies)
end

return Dependencies
