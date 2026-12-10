local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local BaseMapClass = require(ServerScriptService.GameSystems.Gameplay.ServerGameplay.MapClass)
local Rules = require(ReplicatedStorage.Shared.FourthGateRules)

local MapClass = setmetatable({}, { __index = BaseMapClass })
MapClass.__index = MapClass

function MapClass.new(parameters, playerGroup)
    local self = setmetatable(BaseMapClass.new(parameters, playerGroup), MapClass)
    self.Maid:GiveTask(self.SharedAssetsLoaded:Connect(function(sharedAssets)
        self.FourthGateAssets = sharedAssets:FindFirstChild("FourthGate")
        self.FourthGateMap = nil
    end))
    return self
end

function MapClass.LoadPaths(self)
    local map = self:GetMap()
    if not map then
        return
    end

    local stage = Rules.GetStage(self:GetParameters())
    local activePaths = stage and Rules.StagePaths[stage]
    assert(activePaths, "Invalid Fourth Gate path configuration.")
    local assets = self.FourthGateAssets
    assert(
        assets and assets:FindFirstChild("Paths") and assets:FindFirstChild("PathModel"),
        "Missing Fourth Gate assets in the shared Hueco Mundo map."
    )

    -- Prepare only this act's routes. Inactive roads, portals, and waypoints stay outside
    -- Workspace.
    local paths = Instance.new("Folder")
    paths.Name = "Paths"
    local visuals = Instance.new("Folder")
    visuals.Name = "PathModel"
    for _, pathIndex in activePaths do
        local name = tostring(pathIndex)
        local path = assets.Paths:FindFirstChild(name)
        local model = assets.PathModel:FindFirstChild(name)
        assert(path and model, `Missing authored Fourth Gate path {pathIndex}.`)
        path:Clone().Parent = paths
        model:Clone().Parent = visuals
    end

    if self.FourthGateMap ~= map then
        -- The shared map defaults to Story. Swap only the scenery edited for the extra
        -- routes.
        local storyScenery = map.Environment:FindFirstChild("StoryScenery")
        if storyScenery then
            storyScenery:Destroy()
        end
        local gateScenery = assets.Environment:Clone()
        gateScenery.Name = "FourthGateScenery"
        gateScenery.Parent = map.Environment
        self.FourthGateMap = map
    end

    local previousPaths = map:FindFirstChild("Paths")
    local previousVisuals = map:FindFirstChild("PathModel")
    if previousPaths then
        previousPaths:Destroy()
    end
    if previousVisuals then
        previousVisuals:Destroy()
    end
    paths.Parent = map
    visuals.Parent = map

    self:SetPathsFromFolder(paths)
    return self:GetPaths()
end

return MapClass
