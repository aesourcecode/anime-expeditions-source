-- Shared, time-budgeted flush drain for every ImportBatcher instance.
--
-- Previously each batcher applied its whole backlog inside its own task.delay callback.
-- During combat every flush escalated to a full root reconcile and ran in one frame,
-- which profiled as 30-210ms delayedThreads spikes every ~250ms, and multiple batchers
-- could land their flushes in the same frame. Batchers now enqueue here when their
-- interval elapses and the work is drained from a single Heartbeat connection under one
-- global time budget: flushes are sliced across frames, and concurrent batchers share the
-- budget round-robin instead of stacking.

local RunService = game:GetService("RunService")

-- Seconds of flush work allowed per Heartbeat across ALL batchers. A single atomic step
-- (one full reconcile, or one key's cascade) may overrun this; the budget then stops any
-- further work in the same frame.
local FRAME_BUDGET = 0.002

local osClock = os.clock
local tableInsert = table.insert
local tableRemove = table.remove

local queue = {} -- Batchers with pending drain work, in round-robin order
local queued = {} -- [batcher] = true, dedupe for queue
local connection: RBXScriptConnection? = nil

local FlushScheduler = {}

local function step()
    debug.profilebegin("ImportBatcherFlush")

    local deadline = osClock() + FRAME_BUDGET

    -- Touch each queued batcher at most once per frame; unfinished ones rotate to the
    -- back so every batcher gets budget before any gets it twice.
    local passes = #queue

    while passes > 0 and osClock() < deadline do
        passes -= 1

        local batcher = queue[1]

        -- Isolate failures: an error thrown out of one batcher's flush cascade must not
        -- leave it stuck at the queue head erroring every frame while starving every
        -- other batcher. Dequeue it; its own interval timer will re-enqueue it, so a
        -- persistent error retries per interval, not per frame.
        local ok, done = pcall(batcher._flushSlice, batcher, deadline)

        if not ok then
            warn(`[FlushScheduler]: flush error, batcher dequeued:\n{done}`)
            done = true
        end

        -- A flush cascade may enqueue new batchers; only rotate if the head is still
        -- ours.
        if queue[1] == batcher then
            tableRemove(queue, 1)

            if done then
                queued[batcher] = nil
            else
                tableInsert(queue, batcher)
            end
        end
    end

    if #queue == 0 and connection ~= nil then
        connection:Disconnect()
        connection = nil
    end

    debug.profileend()
end

function FlushScheduler.Enqueue(batcher)
    if queued[batcher] then
        return
    end

    queued[batcher] = true
    tableInsert(queue, batcher)

    if connection == nil then
        connection = RunService.Heartbeat:Connect(step)
    end
end

return FlushScheduler
