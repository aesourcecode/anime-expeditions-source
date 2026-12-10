local HttpService = game:GetService("HttpService")

local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

local QueueUtil = {}
QueueUtil.__index = QueueUtil

export type QueueId = string

export type QueueItem = {
    QueueId: QueueId,
    Data: any
}

export type Class = typeof(setmetatable(
    {} :: {
        Queue: { QueueItem? },
        IsProcessing: boolean,
        Queued: Signal.Signal<QueueItem>,
        Maid: Maid.Class
    },
    QueueUtil
))

function QueueUtil.new(): Class
    local self: Class = setmetatable({
        Queue = {} :: { QueueItem },
        IsProcessing = false,
        Queued = Signal.new(),
        Maid = Maid.new()
    }, QueueUtil)

    -- Add Signals to maid
    for key, value in self do
        if Signal.Is(value) then
            self.Maid:GiveTask(value)
        end
    end

    return self
end

function QueueUtil.GetQueueItem(self: Class, queueId: QueueId): QueueItem?
    for num, scene in self.Queue do
        if scene.QueueId == queueId then
            return scene
        end
    end
    return nil
end

function QueueUtil.GetPosition(self: Class, queueId: QueueId): number?
    for position, queueItem in self.Queue do
        if queueItem.QueueId == queueId then
            return position
        end
    end
    return nil
end

function QueueUtil.GetSize(self: Class): number
    return #self.Queue
end

function QueueUtil.IsEmpty(self: Class): boolean
    return self:GetSize() == 0
end

function QueueUtil.Peek(self: Class): QueueItem?
    return self.Queue[1]
end

function QueueUtil.PushQueue(self: Class, data: any): QueueItem
    local item: QueueItem = {
        QueueId = HttpService:GenerateGUID(false),
        Data = data
    }
    table.insert(self.Queue, item)
    self:UpdateQueue()
    return item
end

function QueueUtil.UpdateQueue(self: Class)
    if self.IsProcessing or self:IsEmpty() then
        return
    end

    self.IsProcessing = true
    local item = table.remove(self.Queue, 1)
    self.Queued:Fire(item)
end

function QueueUtil.QueueItemFinished(self: Class)
    self.IsProcessing = false
    self:UpdateQueue()
end

function QueueUtil.Remove(self: Class, queueId: QueueId): boolean
    local position = self:GetPosition(queueId)
    if position then
        table.remove(self.Queue, position)
        return true
    end
    return false
end

function QueueUtil.Clear(self: Class)
    table.clear(self.Queue)
    self.IsProcessing = false
end

function QueueUtil.Destroy(self: Class)
    self:Clear()
    self.Maid:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return QueueUtil
