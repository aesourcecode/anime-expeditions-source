local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maid = require("@packages/Maid")
local QueueUtil = require(ReplicatedStorage.Shared.QueueUtil)
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local CardPromptClass = require(script.CardPromptClass)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("CardSelection")

local CardSelector = {}
CardSelector.__index = CardSelector

export type Card = {
    [string]: any
}

export type Parameters = {
    SelectionAmount: number,
    VoteTime: number?,

    RerollAmount: number?, -- Amount of rerolls you're able to roll across ALL cards
    RerollPerCard: number? --Amount of rerolls each card has to be rolled
}

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Queues: { [Player]: QueueUtil.Class },
        Maid: Maid.Class
    },
    CardSelector
))

function CardSelector.new(params: Parameters?): Class
    local params: Parameters = params or {}
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                Cards = {},
                Parameters = params
            }
        }),

        Queues = {},
        Maid = Maid.new()
    }, CardSelector)

    return self
end

function CardSelector.GetQueue(self: Class, player: Player)
    local queue = self.Queues[player]

    if queue then
        return queue
    end

    queue = QueueUtil.new()
    self.Queues[player] = queue

    queue.Maid:GiveTask(queue.Queued:Connect(function(item)
        self:ProcessPrompt(item)
    end))

    self.Maid:GiveTask(queue)

    return queue
end

function CardSelector.GetCards(self: Class)
    return self.Replica.Data.Cards or {}
end

function CardSelector.ClearCards(self: Class)
    self.Replica:Set({ "Cards" }, {})
end

function CardSelector.GetCardValues(self: Class, path: { string }): { any }
    local output = {}
    for _, card in self:GetCards() do
        local value = TableUtils.Get(card, path)
        if not value then
            continue
        end
        table.insert(output, value)
    end

    return output
end

function CardSelector.AccumulateValues(self: Class, path: { string }): number
    local values = self:GetCardValues(path)
    return TableUtils.Reduce(values, function(accum, value)
        return accum + value
    end) or 0
end

function CardSelector.AddCard(self: Class, card: Card)
    self.Replica:TableInsert({ "Cards" }, card)
end

function CardSelector.RemoveCard(self: Class, card: Card)
    local foundIndex
    for i, existingCard in self:GetCards() do
        local matches = true
        for key, value in card do
            if existingCard[key] ~= value then
                matches = false
                break
            end
        end
        if matches then
            foundIndex = i
            break
        end
    end

    if foundIndex then
        self.Replica:TableRemove({ "Cards" }, foundIndex)
    end
end

-- Pushes onto the queue and blocks until this prompt's turn comes and the player makes a
-- selection. Returns nil if interrupted.
function CardSelector.PromptSelection(self: Class, players: { Player }, params: {}): {}?
    local promptSignal = Signal.new()
    self.Maid:GiveTask(promptSignal)

    local result = nil
    local queue = self:GetQueue(players[1])

    queue:PushQueue({
        Players = players,
        Params = params,
        OnResult = function(r: {}?)
            result = r
            promptSignal:Fire()
        end
    })

    promptSignal:Wait()

    return result
end

function CardSelector.ProcessPrompt(self: Class, item: QueueUtil.QueueItem)
    local data = item.Data
    local newParams = TableUtils.Merge(self.Replica.Data.Parameters, data.Params)
    local votePrompt = CardPromptClass.new(newParams)
    local queue = self:GetQueue(data.Players[1])

    self.Maid[data.Players[1]] = votePrompt

    votePrompt:AddPlayers(data.Players)
    votePrompt:OnCompleted(function(r: {}?)
        queue:QueueItemFinished()
        data.OnResult(r)
    end)

    task.defer(function()
        if not votePrompt or not next(votePrompt) then
            return
        end

        for _, player in data.Players do
            local playerClass = PlayerClasses[player]
            if not playerClass then
                continue
            end

            if playerClass:GetSettingValue("AutoSelectCards") then
                local autoSelected = votePrompt:GetDefaultResponse()
                local r = votePrompt:Request_Response(player, autoSelected)
                if r ~= nil then
                    break
                end
            end
        end
    end)
end

-- function CardSelector.PromptSelection(self: Class, players: { Player }, params: {})
-- local thread = coroutine.running()

--  local newParams = TableUtils.Merge(self.Replica.Data.Parameters, params) local
--  votePrompt = CardPromptClass.new(newParams) self.Maid.CardSelector = votePrompt

--  votePrompt:AddPlayers(players) votePrompt:OnCompleted(function(result: {}?)
--  coroutine.resume(thread, result) end)

--  -- Handle Auto Card Selection setting task.defer(function() for _, player in players
--  do local playerClass = PlayerClasses[player] if not playerClass then continue end

--          if playerClass:GetSettingValue("AutoSelectCards") then
--              local autoSelected = votePrompt:GetDefaultResponse()
--              local result = votePrompt:Request_Response(player, autoSelected)

--              if result ~= nil then
--                  break
--              end
--          end
--      end
--  end)

--  return coroutine.yield() end

function CardSelector.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return CardSelector
