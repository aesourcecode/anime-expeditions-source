local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")

local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local Types = require(Shared:WaitForChild("Types"))

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("PartyInvite")

local PartyInvite = {}
PartyInvite.__index = PartyInvite

type Parameters = {
    PartyData: Types.PartyData,
    Duration: number?
}

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaService.Replica,
        Target: Player,
        Responded: Signal.Signal<boolean>,
        Maid: Maid.Class
    },
    PartyInvite
))

function PartyInvite.new(sendTo: Player, params: Parameters?): Class
    local params: Parameters = params or {}
    local endTime = os.time() + params.Duration
    local self: Class = setmetatable({
        Replica = ReplicaService.New({
            Token = replicaToken,
            Data = {
                PartyData = params.PartyData,
                EndTime = endTime
            }
        }),

        Target = sendTo,
        Responded = Signal.new(),
        Maid = Maid.new(),
        _completeCallbacks = {}
    }, PartyInvite)

    self.Replica:Subscribe(sendTo)
    self.Maid:GiveTask(self.Responded)

    self:ConnectResponse()

    self.Maid:GiveTask(task.spawn(function()
        while os.time() < endTime do
            task.wait(1)
        end
        self.Responded:Fire(false)
        self:Destroy()
    end))

    return self
end

function PartyInvite.ConnectResponse(self: Class)
    self.Maid.ResponseEvent = self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        assert(player == self.Target, `Player {player} responded to a prompt they don't own`)

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, player, ...)
    end)
end

function PartyInvite.Request_Response(self: Class, player: Player, response: any?): any?
    assert(type(response) == "boolean" or response == nil, `invalid response {response}`)

    self.Responded:Fire(response == true)
    self:Destroy()
end

function PartyInvite.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return PartyInvite
