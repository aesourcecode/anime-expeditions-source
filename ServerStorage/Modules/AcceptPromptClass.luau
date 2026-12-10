local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local VotePromptClass = require(ServerStorage.Modules.VotePromptClass)
local replicaToken = ReplicaService.Token("AcceptPrompt")

local AcceptPrompt = {}
AcceptPrompt.__index = AcceptPrompt

type Parameters = VotePromptClass.Parameters
local DefaultParameters = {
    ReplicaToken = replicaToken
}

export type Class =
    VotePromptClass.Class
    & typeof(setmetatable(
        {} :: {
            Parameters: Parameters
        },
        AcceptPrompt
    ))

function AcceptPrompt.new(sendTo: Player, params: Parameters?): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params or {})
    local self: Class = setmetatable(VotePromptClass.new(params), AcceptPrompt)
    setmetatable(AcceptPrompt, VotePromptClass)

    self:AddPlayer(sendTo)

    return self
end

return AcceptPrompt
