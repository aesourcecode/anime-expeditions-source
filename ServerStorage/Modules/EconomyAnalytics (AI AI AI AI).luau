--[[
    EconomyAnalytics
    ================
    A robust, server-only wrapper around `AnalyticsService:LogEconomyEvent`.
    Why it exists
    -------------
      * The raw API takes 8 positional arguments and the engine has historically
        swapped (amount, endingBalance) between versions. A named-field table makes
        every call site self-documenting and kills that whole class of bug.
      * AnalyticsService shares ONE rate budget across economy / funnel / custom
        events:  120 + 20 * CCU  requests per minute (per server). Going over the
        limit silently drops events. This wrapper meters sends with a CCU-aware token
        bucket and queues the overflow (with bounded retries) instead of losing it.
      * Events only send from a published server. On the client we refuse; in Studio
        we validate and PRINT what would have been sent so you can test integration
        locally without spamming errors.

    Public API (all server-only)
    -----------------------------
      EconomyAnalytics.Source(event)        -> (accepted: boolean, err: string?)
      EconomyAnalytics.Sink(event)          -> (accepted: boolean, err: string?)
      EconomyAnalytics.Configure(overrides) -> ()
      EconomyAnalytics.FlushNow()           -> ()     -- best-effort drain within current budget
      EconomyAnalytics.GetStats()           -> Stats
      EconomyAnalytics.GetQueueSize()       -> number
      EconomyAnalytics.Destroy()            -> ()      -- stop loop + drop queue (tests / teardown)

    `event` shape
    -------------
      {
          player          = <Player>,
          currency        = "Coins",                          -- max ~10 distinct currencies per experience
          amount          = 50,                                -- ALWAYS positive, even for a Sink
          endingBalance   = 100,                               -- wallet balance AFTER the transaction
          transactionType = Enum.AnalyticsEconomyTransactionType.Gameplay, -- enum item OR its .Name string
          itemSku         = "DoubleJumpUpgrade",               -- optional unique item id
          customFields    = { CustomField01 = "Forest" },      -- optional, <=3 keys from Enum.AnalyticsCustomFieldKeys
      }

    Soft limits the dashboard enforces (NOT validated here, just FYI — exceeding them
    groups extra values as "Other" rather than erroring): >10 currencies, >20
    transactionTypes, >100 itemSkus, >8,000 combined custom-field values.
]]

local AnalyticsService = game:GetService("AnalyticsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()
local IS_STUDIO = RunService:IsStudio()

-- //================================================================================== //
-- Types
-- //==================================================================================

export type EconomyEvent = {
    player: Player,
    currency: string,
    amount: number,
    endingBalance: number,
    transactionType: string | EnumItem,
    itemSku: string?,
    customFields: { [string]: any }?
}

export type Config = {
    baseRequestsPerMinute: number, -- the "120" in 120 + 20*CCU
    perPlayerRequestsPerMinute: number, -- the "20"  in 120 + 20*CCU
    rateLimitHeadroom: number, -- 0..1; fraction of budget to actually use (reserve the rest for
    --        funnel/custom events + CCU jitter). 0.8 = use 80%.
    flushInterval: number, -- seconds between background drain attempts while a backlog exists
    maxQueueSize: number, -- hard cap on queued events; oldest are shed past this
    maxRetries: number, -- retry attempts after the first failure
    retryBackoffBase: number, -- seconds; delay before retry N is base ^ N (exponential)
    sendInStudio: boolean, -- attempt real sends in Studio (events won't actually land; default false)
    warn: boolean, -- emit warn()/print() diagnostics
    onError: ((message: string, event: EconomyEvent?) -> ())? -- optional hook for your own logging
}

export type Stats = {
    sent: number, -- successful LogEconomyEvent calls
    failed: number, -- failed LogEconomyEvent attempts (each retry counts)
    retried: number, -- events rescheduled after a failure
    droppedValidation: number, -- rejected before queueing
    droppedQueueFull: number, -- shed because the queue was at capacity
    droppedMaxRetries: number, -- given up on after exhausting retries
    simulated: number, -- validated-but-not-sent (Studio)
    queued: number, -- current queue length
    tokens: number -- current rate-limit tokens available
}

type QueuedEvent = {
    flowType: EnumItem,
    player: Player,
    currency: string,
    amount: number,
    endingBalance: number,
    transactionType: string,
    itemSku: string?,
    customFields: { [string]: string }?,
    attempts: number,
    readyAt: number
}

-- //================================================================================== //
-- Configuration & state
-- //==================================================================================

local config: Config = {
    baseRequestsPerMinute = 120,
    perPlayerRequestsPerMinute = 20,
    rateLimitHeadroom = 0.8,
    flushInterval = 0.5,
    maxQueueSize = 10_000,
    maxRetries = 3,
    retryBackoffBase = 2,
    sendInStudio = false,
    warn = true,
    onError = nil
}

local queue: { QueuedEvent } = {}
local tokens = 0
local lastRefill = os.clock()
local bucketReady = false -- starts the token bucket full on first use
local loopActive = false

local stats = {
    sent = 0,
    failed = 0,
    retried = 0,
    droppedValidation = 0,
    droppedQueueFull = 0,
    droppedMaxRetries = 0,
    simulated = 0
}

-- //================================================================================== //
-- Internal helpers
-- //==================================================================================

local function report(message: string, event: EconomyEvent?)
    if config.warn then
        warn("[EconomyAnalytics] " .. message)
    end
    local cb = config.onError
    if cb then
        task.spawn(cb, message, event)
    end
end

-- Valid custom-field keys, derived from the engine enum so we stay correct if Roblox adds
-- more. Falls back to the known three if the enum can't be read.
local ALLOWED_CUSTOM_FIELD_KEYS: { [string]: boolean } = {}
do
    local ok, items = pcall(function()
        return Enum.AnalyticsCustomFieldKeys:GetEnumItems()
    end)
    if ok and items then
        for _, item in items do
            ALLOWED_CUSTOM_FIELD_KEYS[item.Name] = true
        end
    end
    if next(ALLOWED_CUSTOM_FIELD_KEYS) == nil then
        ALLOWED_CUSTOM_FIELD_KEYS = { CustomField01 = true, CustomField02 = true, CustomField03 = true }
    end
end
local MAX_CUSTOM_FIELDS = 3

local function isFiniteNumber(value: any): boolean
    return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function resolveTransactionType(value: string | EnumItem): (string?, string?)
    if typeof(value) == "EnumItem" then
        if value.EnumType == Enum.AnalyticsEconomyTransactionType then
            return value.Name, nil
        end
        return nil, "transactionType EnumItem must belong to Enum.AnalyticsEconomyTransactionType"
    elseif type(value) == "string" then
        if #value == 0 then
            return nil, "transactionType string is empty"
        end
        return value, nil
    end
    return nil, "transactionType must be a string or Enum.AnalyticsEconomyTransactionType"
end

local function validate(flowType: EnumItem, event: EconomyEvent): (QueuedEvent?, string?)
    if typeof(event) ~= "table" then
        return nil, "event must be a table"
    end
    if typeof(event.player) ~= "Instance" or not event.player:IsA("Player") then
        return nil, "event.player must be a Player"
    end
    if type(event.currency) ~= "string" or #event.currency == 0 then
        return nil, "event.currency must be a non-empty string"
    end
    if not isFiniteNumber(event.amount) then
        return nil, "event.amount must be a finite number"
    end
    if event.amount <= 0 then
        return nil, "event.amount must be positive (amount is always positive; use Sink to record a spend)"
    end
    if not isFiniteNumber(event.endingBalance) then
        return nil, "event.endingBalance must be a finite number"
    end

    local txType, txErr = resolveTransactionType(event.transactionType)
    if not txType then
        return nil, txErr
    end

    local itemSku = event.itemSku
    if itemSku ~= nil and (type(itemSku) ~= "string" or #itemSku == 0) then
        return nil, "event.itemSku must be a non-empty string when provided"
    end

    local cleanFields: { [string]: string }? = nil
    if event.customFields ~= nil then
        if type(event.customFields) ~= "table" then
            return nil, "event.customFields must be a table"
        end
        local fields: { [string]: string } = {}
        local count = 0
        for key, value in event.customFields :: { [string]: any } do
            count += 1
            if type(key) ~= "string" or not ALLOWED_CUSTOM_FIELD_KEYS[key] then
                return nil,
                    string.format(
                        "custom field key %q is invalid (use Enum.AnalyticsCustomFieldKeys names)",
                        tostring(key)
                    )
            end
            -- Dashboard breaks down on string values, so coerce.
            fields[key] = if type(value) == "string" then value else tostring(value)
        end
        if count > MAX_CUSTOM_FIELDS then
            return nil, string.format("too many custom fields (%d); maximum is %d", count, MAX_CUSTOM_FIELDS)
        end
        cleanFields = if count > 0 then fields else nil
    end

    return {
        flowType = flowType,
        player = event.player,
        currency = event.currency,
        amount = event.amount,
        endingBalance = event.endingBalance,
        transactionType = txType,
        itemSku = itemSku,
        customFields = cleanFields,
        attempts = 0,
        readyAt = 0
    },
        nil
end

-- CCU-aware token bucket. Capacity == one minute of budget (so a burst up to the
-- per-minute limit is allowed), refilling at budget/60 per second. Recomputed every tick
-- because CCU changes over the life of the server.
local function refill()
    local now = os.clock()
    local ccu = #Players:GetPlayers()
    local budgetPerMinute = (config.baseRequestsPerMinute + config.perPlayerRequestsPerMinute * ccu)
        * config.rateLimitHeadroom
    budgetPerMinute = math.max(budgetPerMinute, 1)

    if not bucketReady then
        -- Start full so the first events go out immediately.
        tokens = budgetPerMinute
        lastRefill = now
        bucketReady = true
        return
    end

    local elapsed = math.max(now - lastRefill, 0)
    tokens = math.min(budgetPerMinute, tokens + elapsed * (budgetPerMinute / 60))
    lastRefill = now
end

-- Fires the real engine call. Assumes the caller already consumed a token.
local function sendNow(item: QueuedEvent): boolean
    local ok, err = pcall(function()
        AnalyticsService:LogEconomyEvent(
            item.player,
            item.flowType,
            item.currency,
            item.amount, -- always positive
            item.endingBalance, -- balance AFTER the transaction
            item.transactionType,
            item.itemSku, -- nil ok
            item.customFields -- nil ok
        )
    end)
    if ok then
        stats.sent += 1
        return true
    end
    stats.failed += 1
    report(string.format("LogEconomyEvent failed (attempt %d): %s", item.attempts + 1, tostring(err)))
    return false
end

-- Drains as many eligible events as the current token budget allows. Events on retry
-- backoff are kept without consuming a token. Order is not strictly preserved across
-- retries, which is fine for analytics.
local function pump()
    refill()
    if #queue == 0 then
        return
    end

    local survivors: { QueuedEvent } = {}
    for _, item in queue do
        if tokens >= 1 and os.clock() >= item.readyAt then
            tokens -= 1
            if not sendNow(item) then
                item.attempts += 1
                if item.attempts <= config.maxRetries then
                    stats.retried += 1
                    item.readyAt = os.clock() + config.retryBackoffBase ^ item.attempts
                    table.insert(survivors, item)
                else
                    stats.droppedMaxRetries += 1
                    report("dropping event after exhausting retries")
                end
            end
        else
            table.insert(survivors, item)
        end
    end
    queue = survivors
end

-- Runs only while a backlog exists; exits when the queue empties so there is no idle
-- heartbeat. Re-armed by enqueue().
local function ensureLoop()
    if loopActive or #queue == 0 then
        return
    end
    loopActive = true
    task.spawn(function()
        while loopActive and #queue > 0 do
            task.wait(config.flushInterval)
            pump()
        end
        loopActive = false
    end)
end

local function enqueue(item: QueuedEvent)
    if #queue >= config.maxQueueSize then
        table.remove(queue, 1) -- shed oldest; keep the bucket recency-biased under sustained overload
        stats.droppedQueueFull += 1
        report("queue full; dropped oldest event")
    end
    table.insert(queue, item)
end

local function logInternal(flowType: EnumItem, event: EconomyEvent): (boolean, string?)
    if not IS_SERVER then
        report("LogEconomyEvent can only be called from the server; ignoring")
        return false, "not server"
    end

    local item, err = validate(flowType, event)
    if not item then
        stats.droppedValidation += 1
        report("validation failed: " .. tostring(err), event)
        return false, err
    end

    -- Studio / non-published servers can't send analytics. Validate + log instead.
    if IS_STUDIO and not config.sendInStudio then
        stats.simulated += 1
        if config.warn then
            local signed = if item.flowType == Enum.AnalyticsEconomyFlowType.Sink then -item.amount else item.amount
            print(
                string.format(
                    "[EconomyAnalytics][studio] %s | %s | %s %+g -> balance %g | tx=%s%s",
                    item.flowType.Name,
                    item.player.Name,
                    item.currency,
                    signed,
                    item.endingBalance,
                    item.transactionType,
                    if item.itemSku then " | sku=" .. item.itemSku else ""
                )
            )
        end
        return true, nil
    end

    enqueue(item)
    pump() -- send immediately if budget allows (zero latency in the common case)
    ensureLoop() -- otherwise drain the backlog in the background
    return true, nil
end

-- //================================================================================== //
-- Public API
-- //==================================================================================

local EconomyAnalytics = {}

-- Record resources gained (a "source"): quest rewards, daily bonuses, IAP grants, etc.
function EconomyAnalytics.Source(event: EconomyEvent): (boolean, string?)
    return logInternal(Enum.AnalyticsEconomyFlowType.Source, event)
end

-- Record resources spent (a "sink"): shop purchases, upgrades, extra lives, etc. `amount`
-- is still positive — the dashboard renders sinks as negative automatically.
function EconomyAnalytics.Sink(event: EconomyEvent): (boolean, string?)
    return logInternal(Enum.AnalyticsEconomyFlowType.Sink, event)
end

function EconomyAnalytics.Configure(overrides: { [string]: any })
    for key, value in overrides do
        if key == "onError" or (config :: any)[key] ~= nil then
            (config :: any)[key] = value
        else
            report("unknown config key: " .. tostring(key))
        end
    end
    -- Clamp to sane ranges.
    config.rateLimitHeadroom = math.clamp(config.rateLimitHeadroom, 0.05, 1)
    config.flushInterval = math.max(config.flushInterval, 0.05)
    config.maxRetries = math.max(math.floor(config.maxRetries), 0)
    config.maxQueueSize = math.max(math.floor(config.maxQueueSize), 1)
    config.retryBackoffBase = math.max(config.retryBackoffBase, 1)
end

-- Best-effort: sends whatever the current budget allows right now. Anything still over
-- the rate limit stays queued for the background loop.
function EconomyAnalytics.FlushNow()
    if not IS_SERVER then
        return
    end
    pump()
    ensureLoop()
end

function EconomyAnalytics.GetStats(): Stats
    return {
        sent = stats.sent,
        failed = stats.failed,
        retried = stats.retried,
        droppedValidation = stats.droppedValidation,
        droppedQueueFull = stats.droppedQueueFull,
        droppedMaxRetries = stats.droppedMaxRetries,
        simulated = stats.simulated,
        queued = #queue,
        tokens = tokens
    }
end

function EconomyAnalytics.GetQueueSize(): number
    return #queue
end

-- Stops the drain loop and clears the queue. Mainly for tests / clean teardown; a normal
-- singleton service never needs this. Plays nicely with a Maid:
-- GameMaid:GiveTask(function() EconomyAnalytics.Destroy() end)
function EconomyAnalytics.Destroy()
    loopActive = false
    table.clear(queue)
end

return EconomyAnalytics
