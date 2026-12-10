local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local GameClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.GameClass)

local BasePortal = require(ServerScriptService.GameSystems.Gameplay.Gamemodes.Portal.BasePortal)

local EnelPortal = {}
EnelPortal.__index = EnelPortal

type EnelPortal = typeof(setmetatable({} :: {}, EnelPortal))
export type Class = BasePortal.Class & EnelPortal

local WaveToPaths = {
    [0] = { 1 },
    [5] = { 1, 2 },
    [10] = { 1, 2, 3 }
}
local SortedWaveThresholds = {}
for wave in pairs(WaveToPaths) do
    table.insert(SortedWaveThresholds, wave)
end
table.sort(SortedWaveThresholds)

local PathStartingNodes = {
    -- [2] = 12, [3] = 13,
}
EnelPortal.Settings = {
    StartingYen = 3000
}
function EnelPortal.new(params: BasePortal.Parameters?): Class
    local params: GameClass.Parameters = TableUtils.Merge(params or {}, {
        Settings = {
            StartingYen = EnelPortal.Settings.StartingYen
        }
    })
    local self = setmetatable(BasePortal.new(params) :: any, EnelPortal) :: Class
    setmetatable(EnelPortal, BasePortal)

    self.WaveStarted:Connect(function(waveIndex: number)
        self:UpdatePaths()
    end)

    self.GameCreated:Connect(function()
        self:ReplicateUnitVFX("Enel", "LightningStrike")
        self:UpdatePaths()
    end)

    self.MapClass.PathsLoaded:Connect(function()
        self:UpdatePaths()
    end)

    return self
end

function EnelPortal.UpdatePaths(self: Class)
    local portalData = self:GetParameters().PortalData
    local portalAsset = portalData and portalData.Asset
    if portalAsset ~= "EnelPortal" and portalAsset ~= "SkypieaPortal" then
        return
    end

    local currentWave = self:GetWave()
    local map = self.MapClass:GetMap()
    if not map then
        return
    end

    local activePaths = WaveToPaths[0]
    for _, threshold in SortedWaveThresholds do
        if currentWave >= threshold then
            activePaths = WaveToPaths[threshold]
        else
            break
        end
    end

    local activeSet = {}
    for _, pathIndex in activePaths do
        activeSet[pathIndex] = true
    end

    -- Which paths enemies can spawn/route on
    for pathIndex in self.MapClass:GetRawPaths() do
        if activeSet[pathIndex] then
            self.MapClass:EnablePath(pathIndex)
        else
            self.MapClass:DisablePath(pathIndex)
        end
    end

    -- The physical path mesh under Map.PathModels
    local pathModels = map:FindFirstChild("PathModels")
    if pathModels then
        for _, meshPart: MeshPart in pathModels:GetChildren() do
            local pathIndex = tonumber(meshPart.Name) or meshPart.Name
            local isActive = activeSet[pathIndex] == true

            if not meshPart.CanCollide and isActive then
                self:PlayPathUnlockVFX(pathIndex)
            end

            -- Disabled transparency cause new paths have gaps where overlaps are
            meshPart.Transparency = isActive and 0 or 0.5
            meshPart.CanCollide = isActive

            -- Color paths instead, darken inactive paths
            if meshPart:HasTag("PathBase") then
                meshPart.Color = if isActive then Color3.fromRGB(134, 134, 134) else Color3.fromRGB(92, 91, 93)
            end
        end
    end
end

function EnelPortal.PlayPathUnlockVFX(self: Class, pathIndex: number)
    local path = self.MapClass:GetPath(pathIndex)
    if not path or not path[1] then
        return
    end

    local nodeNumber = PathStartingNodes[pathIndex] or 1
    local node = path[nodeNumber] or path[1]
    local vfxInfo = {
        VFXName = "Enel",
        SkillName = "LightningStrike",
        TargetCFrame = CFrame.new(node),
        UnitCFrame = CFrame.new(node)
    }
    for _, player in self:GetPlayers() do
        Nodes.PLAY_SKILL_VFX:FireClient(player, vfxInfo)
    end
end

function EnelPortal.GetEnemySpawnPath(self: Class, batch: {}): number
    return batch.Path or self.MapClass:GetRandomPath()
end

return EnelPortal
