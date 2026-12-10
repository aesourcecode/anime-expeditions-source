-- Tutorial.Step each HUD element appears at. Unlisted elements always show, and a
-- tutorial that isn't Active shows everything. In the tutorial match the running lesson's
-- step counts too.
local TutorialSteps = require(script.Parent.TutorialSteps)

local TutorialHUD = {}

TutorialHUD.Reveal = {
    -- Tutorial match
    Yen = 12,
    HotbarSlot1 = 12,
    BaseHealth = 13,
    Wave = 13,
    EnemyCount = 13,
    Upgrade = 14,
    Passives = 15,
    HotbarSlot2 = 16,
    YenIncome = 16,
    Targeting = 17,
    AutoUpgrade = 18,
    HotbarSlot3 = 19,
    HotbarSlot4 = 19,
    HotbarSlot5 = 19,
    HotbarSlot6 = 19,

    -- Summon room
    Hotbar = 22,
    UnitInventory = 22,
    ItemInventory = 25,

    -- Pinned quests
    Summon = 30,
    XPBar = 30,
    GameTime = 30,
    StageLabel = 30,
    BackToLobby = 30,
    TopBarDropdown = 30,
    TeleportIcons = 30,

    Quests = 31,
    Play = 31,
    Areas = 31,
    UnitManager = 31,
    StageInfo = 31,
    AutoPlay = 31,
    MatchMenus = 31,
    UnitExtras = 31,

    Shop = 32,
    Events = 32,
    TimedBundle = 32,
    Battlepass = 32,
    HalloweenBattlepass = 32,
    Currencies = 32,
    NpcLabels = 32,

    Guild = 33,
    Profile = 33,
    Calendar = 33,
    Leaderboard = 33,
    UpdateLog = 33,
    -- Lobby rift portals and their alerts, with the RiftShop area
    -- (TutorialSteps.AreaSteps).
    Rifts = 33
} :: { [string]: number }

-- Currencies shown in the lobby before Currencies is revealed.
TutorialHUD.EarlyCurrencies = {
    Gem = true
} :: { [string]: boolean }

-- The step to compare against Reveal, or nil when every element shows.
function TutorialHUD.GetStep(status: string?, step: number?, lessonStep: number?): number?
    if status ~= "Active" then
        return nil
    end
    local current = step or 0
    if lessonStep then
        return math.max(current, lessonStep)
    end
    -- Between lessons, the next unfinished one is about to run.
    for _, lesson in TutorialSteps.Lessons do
        if lesson.Step > current then
            return lesson.Step
        end
    end
    return current
end

function TutorialHUD.IsRevealed(step: number?, element: string): boolean
    local required = TutorialHUD.Reveal[element]
    return step == nil or required == nil or step >= required
end

return TutorialHUD
