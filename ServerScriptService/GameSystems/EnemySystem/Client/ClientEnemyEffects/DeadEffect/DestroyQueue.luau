local RunService = game:GetService("RunService")

-- Budgeted corpse destruction. Mass kills used to call Destroy() for every dead enemy
-- within the same frame (both the beyond-cap instant path and the clustered end of
-- animated death sequences) - 100+ full model teardowns in one frame was the mass-death
-- freeze. Unparenting removes the corpse visually the same frame for near-zero cost; the
-- actual Destroy() calls are spread across frames within a time budget.
local DESTROY_BUDGET_PER_FRAME = 0.002 -- seconds of model teardown per frame

local destroyQueue: { Model } = {}
local destroyQueueHead = 1
local destroyQueueTail = 0

local DestroyQueue = {}

function DestroyQueue.Queue(model: Model)
    local unparented = pcall(function()
        model.Parent = nil
    end)
    if not unparented then
        return -- already destroyed
    end

    destroyQueueTail += 1
    destroyQueue[destroyQueueTail] = model
end

RunService.Heartbeat:Connect(function()
    if destroyQueueHead > destroyQueueTail then
        return
    end

    local deadline = os.clock() + DESTROY_BUDGET_PER_FRAME

    while destroyQueueHead <= destroyQueueTail do
        local model = destroyQueue[destroyQueueHead]
        destroyQueue[destroyQueueHead] = nil
        destroyQueueHead += 1

        model:Destroy()

        if os.clock() >= deadline then
            break
        end
    end

    if destroyQueueHead > destroyQueueTail then
        destroyQueueHead = 1
        destroyQueueTail = 0
    end
end)

return DestroyQueue
