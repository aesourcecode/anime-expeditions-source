local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local VotePromptClass = require(ServerStorage.Modules.VotePromptClass)
local promptReplicaToken = ReplicaService.Token("CardSelectionPrompt")

export type Parameters = VotePromptClass.Parameters & {
    Cards: {},

    SelectionAmount: number,
    VoteTime: number?,

    RerollAmount: number?, -- Amount of rerolls you're able to roll across ALL cards
    RerollPerCard: number?, --Amount of rerolls each card has to be rolled
    OnReroll: ((player: Player, oldCardIndex: number, oldCard: {}) -> any?)?
}
local DefaultParameters: Parameters = {
    Cards = {},

    SelectionAmount = 1,
    VoteTime = 10,

    ReplicaToken = promptReplicaToken,
    AutoDestroy = false
}

local CardPrompt = {}
CardPrompt.__index = CardPrompt
setmetatable(CardPrompt, VotePromptClass)

export type Class = VotePromptClass.Class & typeof(setmetatable({} :: {}, CardPrompt))

function CardPrompt.new(params: Parameters?): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params or {})
    if params.VoteTime then
        params.EndTime = os.time() + params.VoteTime
    end

    local self = setmetatable(VotePromptClass.new(params) :: any, CardPrompt) :: Class

    self.Replica:SetValues({}, {
        RerollsUsed = {}, -- { [Player]: number }
        CardRerollsUsed = {} -- { [cardIndex]: number }
    })

    return self
end

-- Override VotePromptClass.GetParameters return type
function CardPrompt.GetParameters(self: Class): Parameters
    return VotePromptClass.GetParameters(self)
end

function CardPrompt.GetPlayerRerollsUsed(self: Class, player: Player): number
    return self.Replica.Data.RerollsUsed[player] or 0
end

function CardPrompt.GetPlayerRerollsRemaining(self: Class, player: Player): number
    local params: Parameters = self:GetParameters()
    if not params.RerollAmount then
        return math.huge
    end
    return math.max(0, params.RerollAmount - self:GetPlayerRerollsUsed(player))
end

function CardPrompt.GetCardRerollsUsed(self: Class, cardIndex: number): number
    return self.Replica.Data.CardRerollsUsed[cardIndex] or 0
end

function CardPrompt.GetCardRerollsRemaining(self: Class, cardIndex: number): number
    local params: Parameters = self:GetParameters()
    if not params.RerollPerCard then
        return math.huge
    end
    return math.max(0, params.RerollPerCard - self:GetCardRerollsUsed(cardIndex))
end

-- Tallies votes and returns cards sorted by vote count
function CardPrompt.GetSortedCardVotes(self: Class): ({ { Index: number, Count: number } }, number)
    local parameters: Parameters = self:GetParameters()
    local responses = self:GetResponses()

    local voteCount = 0
    local cardVotes = {}

    for _, selections in responses do
        voteCount += 1
        if selections then
            for _, cardIndex in selections do
                cardVotes[cardIndex] = (cardVotes[cardIndex] or 0) + 1
            end
        end
    end

    local sorted = {}
    for cardIndex, _ in parameters.Cards do
        table.insert(sorted, { Index = cardIndex, Count = cardVotes[cardIndex] or 0 })
    end

    -- Shuffle first so ties break randomly instead of always favoring the lowest index
    for i = #sorted, 2, -1 do
        local j = math.random(i)
        sorted[i], sorted[j] = sorted[j], sorted[i]
    end
    table.sort(sorted, function(a, b)
        return a.Count > b.Count
    end)

    return sorted, voteCount
end

function CardPrompt.GetDefaultResponse(self: Class)
    local parameters: Parameters = self:GetParameters()
    local selectionAmount = parameters.SelectionAmount or 1
    local sorted = self:GetSortedCardVotes()

    local selected = {}
    for i = 1, math.min(selectionAmount, #sorted) do
        table.insert(selected, sorted[i].Index)
    end
    return selected
end

function CardPrompt.DetermineResult(self: Class): any?
    local parameters = self:GetParameters()
    local players = self:GetPlayers()

    local selectionAmount = parameters.SelectionAmount or 1
    local totalCount = math.max(#players, 1)
    local requiredPercentage = parameters.VotePercentage or 1

    local sorted, voteCount = self:GetSortedCardVotes()

    local topCard = sorted[1]
    local hasMajority = topCard and (topCard.Count / totalCount) >= requiredPercentage
    local allVoted = voteCount >= totalCount

    if not (hasMajority and allVoted) then
        return
    end

    local winning = {}
    for i = 1, math.min(selectionAmount, #sorted) do
        table.insert(winning, sorted[i].Index)
    end
    self:SetResult(winning)
    return winning
end

-- Delay replica destruction for client UI animation
function CardPrompt.SetResult(self: Class, ...)
    VotePromptClass.SetResult(self, ...)

    task.delay(1, function()
        if self.Destroy then
            self:Destroy()
        end
    end)
end

function CardPrompt.Request_Reroll(self: Class, player: Player, cardIndex: number)
    if not self:HasPlayer(player) then
        warn(`Player {player} responded to a vote prompt they don't belong to`)
        return
    end
    assert(type(cardIndex) == "number", `expected number cardIndex, got {type(cardIndex)}`)

    local playerClass = PlayerClasses[player]
    assert(playerClass, `Could not find player class for {player.Name}`)

    local params: Parameters = self:GetParameters()
    assert(params and params.Cards and params.Cards[cardIndex], `Card {cardIndex} was not found in the card list`)

    if params.RerollAmount and self:GetPlayerRerollsRemaining(player) <= 0 then
        return
    end
    if params.RerollPerCard and self:GetCardRerollsRemaining(cardIndex) <= 0 then
        return
    end

    local oldCard: {} = params.Cards[cardIndex]
    local newCard: {}

    if params.OnReroll then
        newCard = params.OnReroll(player, cardIndex, oldCard)
    end

    if not newCard then
        playerClass:SendWarning(`Unable to reroll, no cards available!`)
        return
    end

    if params.RerollAmount then
        self.Replica:Set({ "RerollsUsed", player }, self:GetPlayerRerollsUsed(player) + 1)
    end
    if params.RerollPerCard then
        self.Replica:Set({ "CardRerollsUsed", cardIndex }, self:GetCardRerollsUsed(cardIndex) + 1)
    end
    self.Replica:Set({ "Parameters", "Cards", cardIndex }, newCard)
end

function CardPrompt.Request_Response(self: Class, player: Player, response: {}?)
    if not self:HasPlayer(player) then
        warn(`Player {player} responded to a vote prompt they don't belong to`)
        return
    end

    local parameters = self:GetParameters()
    local selectionAmount = parameters.SelectionAmount or 1
    if response ~= nil then
        assert(typeof(response) == "table", `expected table response, got {typeof(response)}`)
        assert(#response == selectionAmount, `player selected too many cards ({#response} > {selectionAmount})`)
    end

    self.Replica:Set({ "Responses", player }, response)

    return self:DetermineResult()
end

return CardPrompt
