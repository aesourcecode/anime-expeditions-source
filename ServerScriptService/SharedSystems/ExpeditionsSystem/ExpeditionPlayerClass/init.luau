local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Information = require(Shared:WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")
local Utils = require(Shared:WaitForChild("Utils"))
local replicaToken = ReplicaServer.Token("ExpeditionData")

local Buildings = script.Buildings
local BaseBuilding = require(Buildings.BaseBuilding)

const ALLOWED_GAME_METHODS = {
    CompletedObjective = true,
    AddMilestoneExp = true
}

type Self = {
    Player: Player,
    PlayerClass: PlayerClasses.Class,
    Buildings: { [string]: BaseBuilding.Class },
    Replica: ReplicaServer.Replica,

    ConstructedBuilding: Signal.Signal<>,
    UpgradedBuilding: Signal.Signal<>,
    Maid: Maid.Class
}

local ExpeditionPlayerClass = {}
ExpeditionPlayerClass.__index = ExpeditionPlayerClass

export type Class = typeof(setmetatable({} :: Self, ExpeditionPlayerClass))

function ExpeditionPlayerClass.new(player: Player)
    local self: Class = setmetatable({
        Player = player,
        PlayerClass = PlayerClasses[player],
        Buildings = {},

        Replica = ReplicaServer.New({
            Token = replicaToken,
            Tags = {
                Player = player
            },
            Data = {}
        }),

        ConstructedBuilding = Signal.new(),
        UpgradedBuilding = Signal.new(),
        Maid = Maid.new()
    }, ExpeditionPlayerClass)

    Nodes.REPLICA_SUBSCRIBE_PLAYER:InvokeSelf(player, self.Replica)
    -- self.Replica:Subscribe(player)
    self.Maid:GiveTask(self.ConstructedBuilding)
    self.Maid:GiveTask(self.UpgradedBuilding)
    self:Initialize()

    return self
end

function ExpeditionPlayerClass.Initialize(self: Class)
    self.Maid:GiveTask(self.ConstructedBuilding:Connect(function(buildingName: string)
        self:LoadBuilding(buildingName)
        self.PlayerClass:IncrementQuestObjective("BuildExpeditionBuilding", 1, {
            BuildingName = buildingName
        })

        local building = self.Buildings[buildingName]
        if building and building.OnConstructed then
            building:OnConstructed()
        end
    end))

    self.Maid:GiveTask(self.UpgradedBuilding:Connect(function(buildingName: string, targetUpgrade: number)
        self.PlayerClass:IncrementQuestObjective("UpgradeExpeditionBuilding", 1, {
            BuildingName = buildingName,
            Level = targetUpgrade
        })

        local building = self.Buildings[buildingName]
        if building and building.OnUpgraded then
            building:OnUpgraded(targetUpgrade)
        end
    end))

    local playerBuildings = self.PlayerClass:GetExpeditionBuildings()
    for buildingName, buildingData in playerBuildings do
        self:LoadBuilding(buildingName)
    end
end

function ExpeditionPlayerClass.LoadBuilding(self: Class, buildingName: string)
    if self.Buildings[buildingName] then
        return
    end

    local buildingModule = Buildings:FindFirstChild(buildingName)
    if not buildingModule then
        return
    end

    local success, building = pcall(function()
        return require(buildingModule).new(self.Player, buildingName)
    end)

    if not success then
        warn(`Failed to load building {buildingName}: {building}`)
        return
    end

    self.Buildings[buildingName] = building
    self.Maid:Add(building)
end

function ExpeditionPlayerClass.CallBuildingMethod(self: Class, buildingName: string, methodName: string, ...)
    if not ALLOWED_GAME_METHODS[methodName] and self.PlayerClass:IsInGame() then
        return
    end
    if self.PlayerClass:IsInAFKChamber() then
        return
    end

    local building = self.Buildings[buildingName]
    if not building then
        return
    end

    if not building:IsFunctionUnlocked(methodName) then
        self.PlayerClass:SendWarning("You haven't unlocked this function yet!")
        return
    end

    local method = building[methodName]
    if not method or typeof(method) ~= "function" then
        warn(`Method {methodName} not found on building {buildingName}`)
        return nil
    end

    return method(building, ...)
end

-- Constructing / Upgrading buildings
function ExpeditionPlayerClass.ConstructBuilding(self: Class, buildingName: string)
    local expeditionData = self.PlayerClass:GetExpeditionData()
    local buildingData = self.PlayerClass:GetExpeditionBuildingData(buildingName)
    local buildingInfo = Information.Expeditions:GetBuildingInfo(buildingName)
    local canConstruct, reason = Information.Expeditions:CanConstructBuilding(buildingName, expeditionData)

    if not canConstruct then
        self.PlayerClass:SendWarning(reason or `You already have this building constructed!`)
        return
    end

    local hasBuildingRequirements, reason = self:HasBuildingUpgradeRequirements(buildingName, 1)
    if not hasBuildingRequirements then
        if reason then
            self.PlayerClass:SendWarning(reason)
        end
        return
    end

    local upgradeInfo = Information.Expeditions:GetBuildingUpgrade(buildingName, 1)
    for _, buildingCost in upgradeInfo.Cost or {} do
        self.PlayerClass:TryRemoveItem(buildingCost.Asset, buildingCost.Amount)
    end

    for _, autoConstructBuildingName in upgradeInfo.AutoConstruct or {} do
        self.PlayerClass:SetExpeditionBuildingData(autoConstructBuildingName)
        self.ConstructedBuilding:Fire(autoConstructBuildingName)
    end

    self.PlayerClass:SendSuccess(`You constructed {buildingInfo.Name}`)
    self.PlayerClass:SetExpeditionBuildingData(buildingName)
    self.ConstructedBuilding:Fire(buildingName)
    self.PlayerClass:RefreshQuestStateObjective("OwnExpeditionBuilding")
end

function ExpeditionPlayerClass.HasBuildingUpgradeRequirements(
    self: Class,
    buildingName: string,
    targetUpgrade: number
): (boolean, string)
    local upgradeInfo = Information.Expeditions:GetBuildingUpgrade(buildingName, targetUpgrade)
    if not upgradeInfo then
        return false
    end

    local expeditionData = self.PlayerClass:GetExpeditionData()
    local buildingsData = expeditionData.Buildings or {}

    if buildingsData[buildingName] and buildingsData[buildingName].Upgrade == targetUpgrade then
        return false, `You already have this upgrade!`
    end

    for requiredBuildingName, requiredUpgrade in upgradeInfo.RequiredBuildings or {} do
        local buildingData = expeditionData.Buildings and expeditionData.Buildings[requiredBuildingName] or {}
        if not buildingData.Upgrade or buildingData.Upgrade < requiredUpgrade then
            local name = Information.Expeditions.Buildings[requiredBuildingName].Name
            return false, `You need {name}, upgrade {requiredUpgrade}, to upgrade this building!`
        end
    end

    for _, buildingCost in upgradeInfo.Cost or {} do
        local asset = buildingCost.Asset
        local amount = buildingCost.Amount
        if not asset or not amount then
            continue
        end

        if not self.PlayerClass:HasSufficientAsset(asset, amount) then
            local name = Information.Assets[asset] and Information.Assets[asset].DisplayName or asset
            return false, `You are missing {amount}x {name}`
        end
    end

    return true
end

function ExpeditionPlayerClass.UpgradeBuilding(self: Class, buildingName: string)
    local expeditionData = self.PlayerClass:GetExpeditionData()
    local buildingInfo = Information.Expeditions:GetBuildingInfo(buildingName)
    local buildingData = self.PlayerClass:GetExpeditionBuildingData(buildingName)
    local buildingUpgrades = Information.Expeditions:GetBuildingUpgrades(buildingName)
    if not buildingData then
        self.PlayerClass:SendWarning(`You do not have this building constructed!`)
        return
    end

    local currentUpgrade = buildingData.Upgrade
    local targetUpgrade = currentUpgrade + 1
    assert(Utils:VerifyNumber(targetUpgrade), `{self.Player.Name} sent an invalid upgrade`)

    local upgradeInfo = buildingUpgrades[targetUpgrade]
    if currentUpgrade >= #buildingUpgrades then
        self.PlayerClass:SendWarning(`This building is already maximum upgrade!`)
        return
    end
    if not upgradeInfo then
        return
    end

    local hasBuildingRequirements, reason = self:HasBuildingUpgradeRequirements(buildingName, targetUpgrade)
    if not hasBuildingRequirements then
        if reason then
            self.PlayerClass:SendWarning(reason)
        end
        return
    end

    for _, buildingCost in upgradeInfo.Cost or {} do
        self.PlayerClass:TryRemoveItem(buildingCost.Asset, buildingCost.Amount)
    end

    self.PlayerClass:SendSuccess(`You upgraded {buildingInfo.Name} to upgrade {targetUpgrade}`)

    self.PlayerClass:Set({ "ExpeditionData", "Buildings", buildingName, "Upgrade" }, targetUpgrade)
    self.UpgradedBuilding:Fire(buildingName, targetUpgrade)
    self.PlayerClass:RefreshQuestStateObjective("OwnExpeditionBuilding")
end

function ExpeditionPlayerClass.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    table.clear(self)
    setmetatable(self, nil)
end

return ExpeditionPlayerClass
