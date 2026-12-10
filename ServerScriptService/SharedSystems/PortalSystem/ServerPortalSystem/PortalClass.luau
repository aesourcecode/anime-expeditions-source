local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PartyClass = require(ServerStorage.Modules.PartyClass)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")

local Maid = require("@packages/Maid")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Types = require(ReplicatedStorage.Shared.Types)
local replicaToken = ReplicaServer.Token("LobbyPortal")

type self = {
    PartyClass: PartyClass.Class,
    Replica: ReplicaServer.Replica,
    Maid: Maid.Class
}

export type Parameters = {
    Leader: Player,
    PortalName: string,
    QueueData: Types.QueueData,
    CFrame: CFrame?,
    Duration: number?
}

const DefaultParameters = {
    Duration = 60
}

local Portal = {}
Portal.__index = Portal

export type Class = typeof(setmetatable({} :: self, Portal))

function Portal.new(parameters: Parameters): Class
    local parameters = TableUtils.Merge(DefaultParameters, parameters)
    local partyClass = PartyClass.new({
        Leader = parameters.Leader,
        QueueData = parameters.QueueData,
        AlwaysReplicateAll = true,
        IsPublic = true
    })

    local self: Class = setmetatable({
        PartyClass = partyClass,

        Replica = ReplicaServer.New({
            Token = replicaToken,
            Data = {
                CFrame = parameters.CFrame,
                Leader = parameters.Leader,
                QueueData = parameters.QueueData,
                PortalName = parameters.PortalName,
                PartyId = partyClass.Replica.Id,
                StartTime = os.time(),
                EndTime = os.time() + parameters.Duration
            }
        }),

        Maid = Maid.new()
    }, Portal)

    -- Set portal cframe
    self.Replica:Set({ "CFrame" }, self:GetPortalCFrame())

    -- Cleanup when party disbanded
    self.Maid:GiveTask(self.PartyClass.Destroying:Once(function()
        self:Destroy()
    end))

    -- Auto close portal
    self.Maid:GiveTask(task.spawn(function()
        while true do
            task.wait(0.5)

            local endTime = self.Replica.Data.EndTime
            local now = os.time()
            if not endTime or now >= endTime then
                self.PartyClass:SendWarning("Portal expired!")
                self:Destroy()
                return
            end
        end
    end))

    -- Handle requests
    self.Maid:Add(self.Replica.OnServerEvent:Connect(function(player: Player, requestName: string, ...)
        assert(typeof(requestName) == "string", `invalid requestName {requestName}`)

        local index = `Request_{requestName}`
        if not self[index] then
            warn(`Unknown request {requestName}`)
            return
        end
        self[index](self, player, ...)
    end))

    return self
end

function Portal.GetPortalCFrame(self: Class): CFrame
    if self.Replica.Data.CFrame then
        return self.Replica.Data.CFrame
    end

    local leader = self.Replica.Data.Leader
    if not leader then
        return CFrame.new()
    end
    return leader.Character and leader.Character:GetPivot()
end

function Portal.GetQueueData(self: Class): Types.QueueData
    return self.Replica.Data.QueueData
end

function Portal.Replicate(self: Class)
    self.Replica:Replicate()
end

function Portal.GetLeader(self: Class): Player
    return self.Replica.Data.Leader
end

function Portal.Request_Join(self: Class, player: Player)
    if self.PartyClass:IsPublic() then
        self.PartyClass:AddPlayer(player)
    else
        local leader = self.PartyClass:GetLeader()
        local displayName = leader.DisplayName
        Nodes.CLIENT_WARN:FireClient(player, `{displayName} set this portal to private!`)
    end
end

function Portal.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return Portal
