-- Saved Tutorial.Step values and the first match lesson list. Gaps leave room to insert
-- steps.
export type Lesson = {
    Step: number,
    Kind: "Place" | "Fight" | "Upgrade" | "Passives" | "Targeting" | "AutoUpgrade",
    Text: string,
    -- Said after the player's action, with a Continue button the lesson waits for.
    Explain: string?,
    Slot: number?,
    Kills: number?,
    Captions: { string }?
}

local TutorialSteps = {}

TutorialSteps.Steps = {
    NotStarted = 0,
    MatchStarted = 10,
    PlaceUnit = 12,
    WatchFight = 13,
    Upgrade = 14,
    Passives = 15,
    Farm = 16,
    Targeting = 17,
    AutoUpgrade = 18,
    MatchWon = 19,
    SummonRoom = 20,
    Summoned = 21,
    EquippedBest = 22,
    FarmGiven = 23,
    InventoryTour = 24,
    Fed = 25,
    Quests = 30,
    FirstStageCleared = 31,
    TierOneDone = 32,
    TierTwoDone = 33,
    TierThreeDone = 34
}

export type TourStop = {
    Text: string,
    Ack: string?,
    Dwell: number?
}

TutorialSteps.Lobby = {
    Area = "SummonArea",
    Banner = "Standard",
    SummonCount = 10,
    -- Topped up once if the player can't afford the guided summon.
    SummonGems = 500,
    SummonCost = 400,
    FarmUnit = "Ichiraku",
    -- EXP worth of the cheapest food item granted once when the player owns none.
    FeedExp = 100
}

TutorialSteps.InventoryTour = {
    { Ack = "UnitsOpened", Text = "This is your unit inventory. Every unit you own is here." },
    { Dwell = 5, Text = "Your equipped units are your team. Only they can be placed in battle." },
    { Dwell = 5, Text = "Select a unit to see its stats, passives and level." },
    { Ack = "UnitsClosed", Text = "Close the menu when you're ready to move on." }
} :: { TourStop }

TutorialSteps.Match = {
    Gamemode = "Tutorial",
    MapName = "SchoolGrounds",
    ActName = "Act 1",
    Difficulty = "Normal",
    MaxWave = 6,
    -- Loaned for the match only; nothing is added to the inventory. It has one passive
    -- for the passives lesson.
    Unit = "Sabo",
    FarmUnit = "Ichiraku",
    -- Given to a player who skips before their first summon, so they still have a unit.
    FallbackUnit = "Goku"
}

-- Said once per match when an enemy gets past every placed unit. The match waits until
-- the player places another.
TutorialSteps.Reinforce = {
    Slot = 1,
    -- How far past the units' reach, along the path, the placement marker goes.
    Ahead = 8,
    Text = "Uh oh! Enemies are getting past your unit. Place another one further down to clean them up!"
}

TutorialSteps.Lessons = {
    {
        Step = TutorialSteps.Steps.PlaceUnit,
        Kind = "Place",
        Slot = 1,
        Text = "Battle paused! Click me in your hotbar, then place me on the gold circle."
    },
    {
        Step = TutorialSteps.Steps.WatchFight,
        Kind = "Fight",
        Kills = 6,
        Text = "I attack enemies in my range on my own.",
        Captions = {
            "Enemies walk along the path toward your base.",
            "Enemies that reach the end damage your base.",
            "Clear every wave to win the stage!"
        }
    },
    {
        Step = TutorialSteps.Steps.Upgrade,
        Kind = "Upgrade",
        Text = "Click me on the field, then press Upgrade to make me stronger. The yen is on me!"
    },
    {
        Step = TutorialSteps.Steps.Passives,
        Kind = "Passives",
        Text = "Click me on the field, then press Passives to see my special powers!",
        Explain = "Passives are special powers. My Wildfire spreads my burn to nearby enemies, so I melt big groups!"
    },
    {
        Step = TutorialSteps.Steps.Farm,
        Kind = "Place",
        Slot = 2,
        Text = "Ichiraku is a farm unit. He earns extra yen every wave! Click him in your hotbar, then place him on the gold circle."
    },
    {
        Step = TutorialSteps.Steps.Targeting,
        Kind = "Targeting",
        Text = "Click me on the field, then press Targeting and pick who I attack first.",
        Explain = "Now I go after the enemy you picked first. Change it any time to fit the fight!"
    },
    {
        Step = TutorialSteps.Steps.AutoUpgrade,
        Kind = "AutoUpgrade",
        Text = "Click me on the field, then press Auto Upgrade so I upgrade on my own.",
        Explain = "Auto Upgrade spends your yen on my next upgrade as soon as you can afford it. No clicking needed!"
    }
} :: { Lesson }

-- Phase 3: pinned quests from the Information.Quests.Tutorial category. Each tier is
-- added and pinned at Step and finishes at Done once all its quests are claimed. The
-- first unclaimed quest is forced.
TutorialSteps.QuestCategory = "Tutorial"
TutorialSteps.QuestTiers = {
    { Step = 30, Done = 31, Quests = { "Stage1" } },
    { Step = 31, Done = 32, Quests = { "Stage2", "FeedUnit", "IndexReward" } },
    { Step = 32, Done = 33, Quests = { "Stage3", "Summon", "Achievement" } },
    { Step = 33, Done = 34, Quests = { "Stage5", "HardStage", "NextMap" } }
}

-- Lobby areas locked until the tutorial reaches this step. Unlisted areas are always
-- open, and Skipped or Completed tutorials unlock everything.
TutorialSteps.AreaSteps = {
    Spawn = 30,
    Story = 30,

    Upgrades = 31,
    Evolve = 31,
    Index = 31,
    LevelMilestones = 31,
    Showcase = 31,

    GoldShop = 32,
    Crafting = 32,
    TraitReroll = 32,
    StatReroll = 32,
    Raid = 32,
    RaidShop = 32,

    Tower = 33,
    Tournament = 33,
    BossRush = 33,
    Leaderboards = 33,
    AFKChamber = 33,
    Guild = 33,
    ShinyTransfer = 33,
    UnitAscension = 33,
    RiftShop = 33,

    Expedition = 34,
    ResourceDrill = 34,
    TrainingGrounds = 34,
    GoldMine = 34,
    ExpeditionCenter = 34,
    ExpeditionShop = 34,
    ResearchLab = 34,
    Armory = 34,
    QuestBoard = 34
} :: { [string]: number }

function TutorialSteps.IsMatchPending(tutorial: { Status: string, Step: number }?): boolean
    return tutorial ~= nil and tutorial.Status == "Active" and tutorial.Step < TutorialSteps.Steps.MatchWon
end

return TutorialSteps
