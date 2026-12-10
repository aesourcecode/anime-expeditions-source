-- Engine-independent authoritative match state. No client values determine costs,
-- rewards, elapsed time, heat requirements, or forge completion.
local State = {}

export type Recipe = { Name: string, Cost: number, Duration: number, RequiredHeat: number }
export type Config = {
    InitialHeatRequirement: number,
    HeatRequirementGrowth: number,
    HealthGrowthPerHeat: number,
    CandyGrowthPerHeat: number,
    MaxSafeInteger: number,
    BasePathCount: number,
    MaxAdditionalPaths: number,
    FinalBossCandyMultiplier: number,
    FinalBossCandyBonus: number,
    SharedCandyRate: number,
    ForgeQueueSize: number,
    SoulDrops: { [string]: number },
    CandyDrops: { [string]: { Chance: number, Min: number, Max: number } },
    Breakthroughs: { [string]: number },
    Recipes: { [string]: Recipe }
}
export type Job = {
    Id: number,
    Owner: string,
    RecipeId: string,
    Cost: number,
    Duration: number,
    -- Set when the job reaches the front of its owner's queue.
    StartedAt: number?,
    ReadyAt: number?
}
export type Boosts = { [string]: number }
-- Candy is from the player's own kills; SharedCandy is the full roll of every other kill
-- they were in the match for.
export type Wallet = {
    Souls: number,
    EarnedSouls: number,
    Candy: number,
    SharedCandy: number,
    Boosts: Boosts,
    -- Auto-forge: recipeId → priority 1..Max. Cursor is the recipe currently being saved
    -- for.
    AutoForgePriorities: { [string]: number },
    AutoForgeCursor: string?
}
export type Match = {
    Config: Config,
    Active: boolean,
    HeatLevel: number,
    HeatSouls: number,
    TotalSouls: number,
    AdditionalPaths: number,
    FinalBossDefeated: boolean,
    NextJobId: number,
    Wallets: { [string]: Wallet },
    Queues: { [string]: { Job } }
}

local function isFinite(value: number): boolean
    return value == value and value > -math.huge and value < math.huge
end

local function isInteger(value: number): boolean
    return isFinite(value) and value >= 0 and value % 1 == 0
end

local function cappedPower(base: number, growth: number, level: number, cap: number): number
    return math.min(cap, base * growth ^ level)
end

function State.new(config: Config): Match
    assert(isInteger(config.InitialHeatRequirement) and config.InitialHeatRequirement > 0, "Invalid heat requirement")
    assert(isFinite(config.HeatRequirementGrowth) and config.HeatRequirementGrowth > 1, "Heat must scale exponentially")
    assert(
        isInteger(config.MaxSafeInteger) and config.MaxSafeInteger >= config.InitialHeatRequirement,
        "Invalid numeric ceiling"
    )
    assert(isFinite(config.HealthGrowthPerHeat) and config.HealthGrowthPerHeat >= 1, "Invalid health growth")
    assert(isFinite(config.CandyGrowthPerHeat) and config.CandyGrowthPerHeat >= 1, "Invalid candy growth")
    assert(
        isFinite(config.SharedCandyRate) and config.SharedCandyRate >= 0 and config.SharedCandyRate <= 1,
        "Invalid shared candy rate"
    )
    assert(isInteger(config.ForgeQueueSize) and config.ForgeQueueSize > 0, "Invalid forge queue size")
    for _, recipe in config.Recipes do
        assert(isInteger(recipe.Cost) and recipe.Cost <= config.MaxSafeInteger, "Invalid recipe cost")
        assert(isFinite(recipe.Duration) and recipe.Duration > 0, "Invalid forge time")
        assert(isInteger(recipe.RequiredHeat), "Invalid recipe gate")
    end
    return {
        Config = config,
        Active = true,
        HeatLevel = 0,
        HeatSouls = 0,
        TotalSouls = 0,
        AdditionalPaths = 0,
        FinalBossDefeated = false,
        NextJobId = 0,
        Wallets = {},
        Queues = {}
    }
end

function State.AddPlayer(state: Match, userId: string): Wallet
    local wallet = state.Wallets[userId]
    if not wallet then
        wallet = {
            Souls = 0,
            EarnedSouls = 0,
            Candy = 0,
            SharedCandy = 0,
            Boosts = { Damage = 0, Range = 0, SPA = 0 },
            AutoForgePriorities = {},
            AutoForgeCursor = nil
        }
        state.Wallets[userId] = wallet
        state.Queues[userId] = {}
    end
    return wallet
end

function State.GetBoost(state: Match, owner: string, stat: string): number
    local wallet = state.Wallets[owner]
    local boosts = wallet and wallet.Boosts
    return if boosts then (boosts[stat] or 0) else 0
end

-- Permanent match-long forge boost. Caps at `cap`; returns false when already maxed.
function State.AddBoost(state: Match, owner: string, stat: string, amount: number, cap: number): (boolean, number)
    local wallet = state.Wallets[owner]
    if not state.Active or not wallet or not isFinite(amount) or amount <= 0 or not isFinite(cap) or cap <= 0 then
        return false, State.GetBoost(state, owner, stat)
    end
    local current = wallet.Boosts[stat] or 0
    if current >= cap then
        return false, current
    end
    local nextValue = math.min(cap, current + amount)
    wallet.Boosts[stat] = nextValue
    return true, nextValue
end

function State.GetHeatRequirement(state: Match): number
    local config = state.Config
    return math.ceil(
        cappedPower(config.InitialHeatRequirement, config.HeatRequirementGrowth, state.HeatLevel, config.MaxSafeInteger)
    )
end

function State.GetHealthMultiplier(state: Match): number
    return cappedPower(1, state.Config.HealthGrowthPerHeat, state.HeatLevel, state.Config.MaxSafeInteger)
end

function State.GetCandyMultiplier(state: Match): number
    return cappedPower(1, state.Config.CandyGrowthPerHeat, state.HeatLevel, state.Config.MaxSafeInteger)
end

function State.GetForgeTier(state: Match): number
    if state.HeatLevel >= state.Config.Breakthroughs.ForgeTierIII then
        return 3
    elseif state.HeatLevel >= state.Config.Breakthroughs.ForgeTierII then
        return 2
    end
    return 1
end

-- Gain is shared: every wallet gets the full amount, while heat counts it once. Spending
-- stays per wallet.
function State.AddSouls(state: Match, amount: number): (boolean, { number })
    -- Reject overflow without partial wallet/heat mutation.
    for _, wallet in state.Wallets do
        if wallet.Souls > state.Config.MaxSafeInteger - amount then
            return false, {}
        end
    end
    local accepted, levels = State.AddHeatSouls(state, amount)
    if not accepted then
        return false, {}
    end
    for _, wallet in state.Wallets do
        wallet.Souls += amount
        wallet.EarnedSouls += amount
    end
    return true, levels
end

-- The furnace takes the souls as heat, but no wallet is paid.
function State.AddHeatSouls(state: Match, amount: number): (boolean, { number })
    if not state.Active or not isInteger(amount) or amount == 0 or amount > state.Config.MaxSafeInteger then
        return false, {}
    end
    if state.TotalSouls > state.Config.MaxSafeInteger - amount then
        return false, {}
    end
    state.TotalSouls += amount
    local levels = {}
    -- Subtract before adding to preserve integer precision near the safety ceiling.
    local remaining = amount
    while remaining >= State.GetHeatRequirement(state) - state.HeatSouls do
        remaining -= State.GetHeatRequirement(state) - state.HeatSouls
        state.HeatSouls = 0
        state.HeatLevel += 1
        table.insert(levels, state.HeatLevel)
    end
    state.HeatSouls += remaining
    return true, levels
end

-- One player's refund (e.g. trashing a forged unit). Not shared and never counts toward
-- heat.
function State.AddWalletSouls(state: Match, owner: string, amount: number): boolean
    local wallet = state.Wallets[owner]
    if not state.Active or not wallet or not isInteger(amount) or amount <= 0 then
        return false
    end
    if wallet.Souls > state.Config.MaxSafeInteger - amount then
        return false
    end
    wallet.Souls += amount
    return true
end

function State.GetEnemyClass(enemyType: string): string
    local name = string.lower(enemyType)
    if string.find(name, "miniboss", 1, true) or string.find(name, "mini boss", 1, true) then
        return "Miniboss"
    elseif string.find(name, "boss", 1, true) then
        return "Boss"
    elseif string.find(name, "elite", 1, true) then
        return "Elite"
    end
    return "Basic"
end

-- RNG inputs come only from the server; injectable for deterministic local tests.
function State.RollCandy(state: Match, enemyClass: string, chanceRoll: number, amountRoll: number): number
    local drop = state.Config.CandyDrops[enemyClass]
    if
        not drop
        or not isFinite(chanceRoll)
        or not isFinite(amountRoll)
        or chanceRoll < 0
        or chanceRoll >= 1
        or amountRoll < 0
        or amountRoll >= 1
        or chanceRoll >= drop.Chance
    then
        return 0
    end
    local amount = drop.Min + math.floor(amountRoll * (drop.Max - drop.Min + 1))
    return math.min(state.Config.MaxSafeInteger, math.floor(amount * State.GetCandyMultiplier(state)))
end

-- The killer gets the full amount; every other recipient earns SharedCandyRate of it. A
-- nil killer shares with everyone.
function State.AddCandy(state: Match, killer: string?, amount: number, recipients: { string }): boolean
    if not state.Active or not isInteger(amount) then
        return false
    end
    local cap = state.Config.MaxSafeInteger
    -- Reject overflow without partial wallet mutation.
    for _, userId in recipients do
        local wallet = state.Wallets[userId]
        local total = if wallet and userId == killer then wallet.Candy elseif wallet then wallet.SharedCandy else 0
        if total > cap - amount then
            return false
        end
    end
    for _, userId in recipients do
        local wallet = state.Wallets[userId]
        if not wallet then
            continue
        end
        if userId == killer then
            wallet.Candy += amount
        else
            wallet.SharedCandy += amount
        end
    end
    return true
end

-- Shared credit is derived from the running total, so the rounded-off half carries over
-- to the next kill.
local function getEarnedCandy(state: Match, wallet: Wallet): number
    return math.min(
        state.Config.MaxSafeInteger,
        wallet.Candy + math.floor(wallet.SharedCandy * state.Config.SharedCandyRate)
    )
end

function State.GetCandyReward(state: Match, userId: string): number
    local wallet = state.Wallets[userId]
    if not wallet then
        return 0
    end
    local earned = getEarnedCandy(state, wallet)
    if state.FinalBossDefeated then
        return math.min(
            state.Config.MaxSafeInteger,
            math.floor(earned * state.Config.FinalBossCandyMultiplier) + state.Config.FinalBossCandyBonus
        )
    end
    return earned
end

function State.DefeatFinalBoss(state: Match): boolean
    if not state.Active or state.FinalBossDefeated then
        return false
    end
    state.FinalBossDefeated = true
    return true
end

-- Paths already opened, plus OpenPath / ClosePath jobs still in every player's queue.
-- Used when deciding whether another path recipe can be queued (not when finishing one).
function State.GetProjectedAdditionalPaths(state: Match): number
    local projected = state.AdditionalPaths
    for _, queue in state.Queues do
        for _, job in queue do
            if job.RecipeId == "OpenPath" then
                projected += 1
            elseif job.RecipeId == "ClosePath" then
                projected -= 1
            end
        end
    end
    return projected
end

-- includeQueued reserves forge jobs that have not applied yet, so players cannot queue
-- more Unlock Path buys than MaxAdditionalPaths (or more closes than opens). Finish-time
-- checks pass includeQueued = false; the active job is still in Queues.
function State.CanChangePath(state: Match, recipeId: string, includeQueued: boolean?): boolean
    local additionalPaths = if includeQueued then State.GetProjectedAdditionalPaths(state) else state.AdditionalPaths
    if recipeId == "OpenPath" then
        return additionalPaths < state.Config.MaxAdditionalPaths
    elseif recipeId == "ClosePath" then
        return additionalPaths > 0
    end
    return true
end

function State.CanQueueForge(state: Match, owner: string, recipeId: string): (boolean, string?)
    local recipe = state.Config.Recipes[recipeId]
    local wallet = state.Wallets[owner]
    if not state.Active then
        return false, "MatchInactive"
    end
    if not wallet then
        return false, "NotParticipant"
    end
    if not recipe then
        return false, "UnknownRecipe"
    end
    if #state.Queues[owner] >= state.Config.ForgeQueueSize then
        return false, "QueueFull"
    end
    if state.HeatLevel < recipe.RequiredHeat then
        return false, "HeatLocked"
    end
    if not State.CanChangePath(state, recipeId, true) then
        return false, "PathLimit"
    end
    if wallet.Souls < recipe.Cost then
        return false, "InsufficientSouls"
    end
    return true, nil
end

-- Paid on queue; refunded if it is cancelled or cannot apply when it finishes.
function State.QueueForge(state: Match, owner: string, recipeId: string): (Job?, string?)
    local allowed, reason = State.CanQueueForge(state, owner, recipeId)
    if not allowed then
        return nil, reason
    end
    local recipe = state.Config.Recipes[recipeId]
    state.NextJobId += 1
    local job: Job = {
        Id = state.NextJobId,
        Owner = owner,
        RecipeId = recipeId,
        Cost = recipe.Cost,
        Duration = recipe.Duration
    }
    state.Wallets[owner].Souls -= recipe.Cost
    table.insert(state.Queues[owner], job)
    return table.clone(job), nil
end

-- Starts the clock on the front job, if it has not started already.
function State.StartNextForge(state: Match, owner: string, now: number): Job?
    local job = state.Queues[owner] and state.Queues[owner][1]
    if not state.Active or not job or not isFinite(now) then
        return nil
    end
    job.StartedAt = job.StartedAt or now
    job.ReadyAt = job.ReadyAt or now + job.Duration
    return table.clone(job)
end

function State.GetActiveForge(state: Match, owner: string): Job?
    local queue = state.Queues[owner]
    local job = queue and queue[1]
    return if job and job.ReadyAt then job else nil
end

function State.CancelForge(state: Match, owner: string, jobId: number): boolean
    local queue = state.Queues[owner] or {}
    for index, job in queue do
        if job.Id == jobId then
            table.remove(queue, index)
            state.Wallets[owner].Souls += job.Cost
            return true
        end
    end
    return false
end

function State.ClearForges(state: Match, owner: string)
    local queue = state.Queues[owner] or {}
    for _, job in queue do
        state.Wallets[owner].Souls += job.Cost
    end
    table.clear(queue)
end

-- Consumes a job once. Effect handlers must run synchronously after this call. Failed
-- effect application is refunded by the adapter, never automatically retried.
function State.TakeFinishedForge(state: Match, owner: string, jobId: number, now: number): (Job?, string?)
    local job = State.GetActiveForge(state, owner)
    if not state.Active then
        return nil, "MatchInactive"
    end
    if not job or job.Id ~= jobId then
        return nil, "StaleJob"
    end
    if not isFinite(now) or now < (job.ReadyAt :: number) then
        return nil, "NotReady"
    end
    if not State.CanChangePath(state, job.RecipeId) then
        State.CancelForge(state, owner, jobId)
        return nil, "PathLimit"
    end
    table.remove(state.Queues[owner], 1)
    if job.RecipeId == "OpenPath" then
        state.AdditionalPaths += 1
    end
    if job.RecipeId == "ClosePath" then
        state.AdditionalPaths -= 1
    end
    return table.clone(job), nil
end

function State.Stop(state: Match)
    state.Active = false
    for owner in state.Queues do
        State.ClearForges(state, owner)
    end
end

function State.GetSnapshot(state: Match)
    return {
        HeatLevel = state.HeatLevel,
        HeatSouls = state.HeatSouls,
        HeatRequired = State.GetHeatRequirement(state),
        TotalSouls = state.TotalSouls,
        ForgeTier = State.GetForgeTier(state),
        AdditionalPaths = state.AdditionalPaths,
        HealthMultiplier = State.GetHealthMultiplier(state),
        CandyMultiplier = State.GetCandyMultiplier(state),
        FinalBossDefeated = state.FinalBossDefeated
    }
end

return State
