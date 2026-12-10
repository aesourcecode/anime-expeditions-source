local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Nodes = require(ReplicatedStorage.Nodes)

local UnitClass = require(ServerScriptService.GameSystems.UnitSystem.UnitClass)
local PassiveDirectory = ServerScriptService.GameSystems.UnitSystem.UnitClass.Passives

local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local replicaToken = ReplicaService.Token("GamePhantom")

local ActivePhantoms = {}
local Phantom = {}
Phantom.__index = Phantom

export type Class = UnitClass.Class
export type Params = UnitClass.Parameters

-- Constructor
function Phantom.new(params: Params): Class
    local timeManager = params.TimeManager
    local speed = timeManager and timeManager.Speed or 1

    local params = params or {}
    params.ReplicaToken = replicaToken
    params.IsPhantom = true

    local self = setmetatable(UnitClass.new(params), Phantom) :: Class
    setmetatable(Phantom, UnitClass)
    self.ClassName = "Phantom"
    self.PlaceOrder = 0

    local id = tostring(self.Replica.Id)
    ActivePhantoms[id] = self
    self.Maid:GiveTask(function()
        ActivePhantoms[id] = nil
    end)

    return self
end

function Phantom.Initialize(self: Class)
    self:UpdateEquipmentData()
    self:SetUpgrade(0)
    self:SetTypes()
end

function Phantom.GetPlaceOrder(self: Class): number
    return self.PlaceOrder
end

function Phantom.SetPlaceOrder(self: Class, placeOrder: number)
    self.PlaceOrder = placeOrder
end

function Phantom.GetSellValue(self: Class)
    return 0
end

-- Phantoms are pre-placement only; sheet Unsellable (e.g. Aizen before Upgrade 2) must
-- not lock them in
function Phantom.IsSellable(self: Class): boolean
    return true
end

function Phantom.AddPassive(self: Class, passiveName: string)
    local passiveModule = PassiveDirectory:FindFirstChild(passiveName, true)
    if not passiveModule then
        return
    end

    local parameters = self:GetPassiveParameters(passiveName)
    self.Replica:Set({ "Passives", passiveName }, parameters)
end

function Phantom.GetAll()
    return ActivePhantoms
end

function Phantom.GetFromReplicaID(id: string)
    return ActivePhantoms[id]
end

function Phantom.ActivateAbility() end
function Phantom.ReceiveBuff() end
function Phantom.Attack() end
function Phantom.GlobalAttack() end
function Phantom.Stun() end

Nodes.GET_GAME_PHANTON_FROM_ID:IgnoreClient()
Nodes.GET_GAME_PHANTON_FROM_ID:Connect(Phantom.GetFromReplicaID)

Nodes.GET_ALL_PHANTOMS:IgnoreClient()
Nodes.GET_ALL_PHANTOMS:Connect(Phantom.GetAll)

return Phantom
