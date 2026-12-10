local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Maid = require("@game/ReplicatedStorage/Packages/Maid")
local Rules = require(ReplicatedStorage.Shared.WinterRules)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Flame = require(script.Parent.Flame)

--[[
The torii gate by the base. Its prompt opens the shrine panel on the client, which
contributes through Request_ContributeShrine.

The contribution that reaches Required may go over it, and starts a leave vote (solo
leaves at once unless SoloConfirm). If the vote passes the sky clears and the run ends as
a shrine victory; if it fails, that contribution is refunded and the next one starts a new
vote.
]]

local Shrine = {}
Shrine.__index = Shrine

type Contribution = {
    Player: Player,
    Amount: number
}

export type Class = typeof(setmetatable(
    {} :: {
        GameClass: any,
        Config: typeof(Rules.Shrine),
        Position: Vector3,
        Cinders: number,
        Contributed: { [string]: number },
        LastContributor: number?,
        ContributionCount: number,
        Pending: Contribution?,
        IsCleared: boolean,
        Flames: { Flame.Class },
        Maid: Maid.Class
    },
    Shrine
))

function Shrine.new(gameClass, model: Model): Class
    local config = TableUtils.Merge(Rules.Shrine, model:GetAttributes())
    local self = setmetatable({
        GameClass = gameClass,
        Config = config,
        Position = model:GetPivot().Position,
        Cinders = 0,
        Contributed = {},
        LastContributor = nil,
        ContributionCount = 0,
        Pending = nil,
        IsCleared = false,
        Flames = {},
        Maid = Maid.new()
    }, Shrine)

    for _, name in config.Lanterns do
        local lantern = model:FindFirstChild(name)
        if lantern then
            table.insert(self.Flames, Flame.new(lantern, config.Fire))
        else
            warn(`WinterGamemode: shrine is missing {name}`)
        end
    end

    gameClass:AddInteractable(model, "Offer Cinders", "Shrine")

    self:Refresh()
    return self
end

function Shrine.IsFull(self: Class): boolean
    return self.Cinders >= self.Config.Required
end

function Shrine.Contribute(self: Class, player: Player, amount: number)
    local gameClass = self.GameClass
    if self:IsFull() then
        gameClass:WarnPlayer(player, "The shrine is lit. Waiting on the vote.")
        return
    end

    amount = math.min(math.floor(amount), gameClass.Cinders:Get(player))
    if amount <= 0 or not gameClass.Cinders:TrySpend(player, amount) then
        gameClass:WarnPlayer(player, "Not enough Cinders.")
        return
    end

    self.Cinders += amount
    self:AddContributed(player, amount)
    self.LastContributor = player.UserId
    self.ContributionCount += 1
    if self:IsFull() then
        self.Pending = { Player = player, Amount = amount }
        self.Maid.Vote = task.spawn(function()
            self:PromptLeave()
        end)
    end
    self:Refresh()
end

function Shrine.AddContributed(self: Class, player: Player, amount: number)
    local key = tostring(player.UserId)
    local total = (self.Contributed[key] or 0) + amount
    self.Contributed[key] = if total > 0 then total else nil
end

function Shrine.PromptLeave(self: Class)
    local gameClass = self.GameClass
    local config = self.Config

    local isAccepted = (#gameClass:GetPlayers() <= 1 and not config.SoloConfirm)
        or gameClass:PromptGameVote({
            Title = "Leave the Expedition?",
            Text = "The shrine is lit. Leave now to claim your rewards.",
            AcceptText = "Leave",
            DeclineText = "Keep Playing",
            VotePercentage = config.VotePercentage,
            EndTime = os.time() + config.VoteDuration
        })

    if not self.Pending then
        return
    end
    if isAccepted then
        self.Pending = nil
        self:Clear()
    else
        self:Refund()
    end
end

function Shrine.Clear(self: Class)
    local gameClass = self.GameClass
    self.IsCleared = true
    self:Refresh()
    gameClass:PauseWaves()
    gameClass:SendGameWarning({
        Text = "The shrine clears the storm!",
        SubText = "The expedition is heading home.",
        Duration = self.Config.ClearDelay,
        UseOsTime = true
    })
    self.Maid:Add(gameClass.TimeManager:Delay(self.Config.ClearDelay, function()
        gameClass:CompleteShrine()
    end))
end

function Shrine.Refund(self: Class)
    local contribution = self.Pending
    if not contribution then
        return
    end
    self.Pending = nil

    local gameClass = self.GameClass
    self.Cinders -= contribution.Amount
    self:AddContributed(contribution.Player, -contribution.Amount)
    gameClass.Cinders:Give(contribution.Player, contribution.Amount)

    local destination = if gameClass.Cinders.IsShared then "the team" else contribution.Player.DisplayName
    gameClass:SendWarning(`The vote failed. {contribution.Amount} Cinders went back to {destination}.`)
    self:Refresh()
end

function Shrine.Refresh(self: Class)
    local config = self.Config
    local scale = Flame.GetScale(math.max(self.Cinders / config.Required, 0.001), config.MinFlameScale)
    for _, flame in self.Flames do
        flame:Set(scale)
    end

    self.GameClass.Replica:Set({ "Shrine" }, {
        Position = self.Position,
        Cinders = self.Cinders,
        Required = config.Required,
        Contributed = table.clone(self.Contributed),
        LastContributor = self.LastContributor,
        ContributionCount = self.ContributionCount,
        IsLit = self:IsFull(),
        IsVoting = self.Pending ~= nil,
        IsCleared = self.IsCleared
    })
end

function Shrine.Destroy(self: Class)
    self.Maid:Destroy()
    if not self.GameClass.Replica.Destroyed then
        self.GameClass.Replica:Set({ "Shrine" }, nil)
    end

    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Shrine
