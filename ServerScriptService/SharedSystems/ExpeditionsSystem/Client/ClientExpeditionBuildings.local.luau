local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local Information = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"))
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)

const DISABLED_EFFECTS = {
    ParticleEmitter = true,
    PointLight = true
}

local loadedBuildings = {}
local maid = Maid.new()

local tagFunctions = {
    ExpeditionBuildingForcefield = function(tagged: Instance, tagMaid: Maid.Class)
        local removedInstances, forcefieldInstances = {}, {}
        local forcefieldProperties = {
            Material = Enum.Material.ForceField,
            Color = Colors.IndicatorBlue,
            CanCollide = true
        }

        local function applyEffect(descendant: Instance)
            if not descendant:IsA("BasePart") then
                return
            end

            for _, toRemove in descendant:QueryDescendants("SurfaceAppearance") do
                toRemove.Parent = nil
                removedInstances[toRemove] = descendant
            end

            local initialProperties = {}
            forcefieldInstances[descendant] = initialProperties

            for property, value in forcefieldProperties do
                initialProperties[property] = descendant[property]
                descendant[property] = value
            end
        end
        for _, descendant: Instance in tagged:GetDescendants() do
            applyEffect(descendant)
        end
        applyEffect(tagged)
        tagMaid:GiveTask(tagged.DescendantAdded:Connect(applyEffect))

        tagMaid:GiveTask(function()
            for instance, initialParent in removedInstances do
                instance.Parent = initialParent
            end
            for basePart, initialProperties in forcefieldInstances do
                for property, value in initialProperties do
                    basePart[property] = value
                end
            end
            table.clear(removedInstances)
            table.clear(forcefieldInstances)
        end)
    end,
    ExpeditionBuildingVFX = function(tagged: Instance, tagMaid: Maid.Class)
        local disabledInstances = {}
        local toDisable = { ParticleEmitter = true, PointLight = true }

        local function applyEffect(descendant: Instance)
            if not DISABLED_EFFECTS[descendant.ClassName] then
                return
            end

            disabledInstances[descendant] = true
            descendant.Enabled = false
        end
        for _, descendant: Instance in tagged:GetDescendants() do
            applyEffect(descendant)
        end
        applyEffect(tagged)
        tagMaid:GiveTask(tagged.DescendantAdded:Connect(applyEffect))

        tagMaid:GiveTask(function()
            for effect: ParticleEmitter in disabledInstances do
                effect.Enabled = true
            end
            table.clear(disabledInstances)
        end)
    end
}

local function hideBuilding(buildingName: string)
    local buildingModel = loadedBuildings[buildingName]
    if not buildingModel then
        return
    end
    if maid[`Hide{buildingName}`] then
        return
    end

    local hideMaid = Maid.new()
    maid[`Hide{buildingName}`] = hideMaid

    buildingModel:RemoveTag("NPCOverhead")

    for tagName, tagFunction in tagFunctions do
        for _, instance in buildingModel:QueryDescendants(`.{tagName}`) do
            tagFunction(instance, hideMaid)
        end
        hideMaid:GiveTask(CollectionService:GetInstanceAddedSignal(tagName):Connect(function(tagged: Instance)
            if tagged:IsDescendantOf(buildingModel) then
                tagFunction(tagged, hideMaid)
            end
        end))
    end
end

local function showBuilding(buildingName: string)
    maid[`Hide{buildingName}`] = nil

    local buildingModel = loadedBuildings[buildingName]
    if not buildingModel then
        return
    end

    if buildingModel:HasTag("ExpeditionNPCOverhead") then
        buildingModel:AddTag("NPCOverhead")
    end
end

local function setupBuilding(buildingModel: Model)
    local buildingName = buildingModel.Name
    if loadedBuildings[buildingName] then
        warn(`Duplicate expedition building name {buildingName}!`)
        return
    end

    local buildingMaid = Maid.new()
    maid[buildingName] = buildingMaid

    loadedBuildings[buildingName] = buildingModel
    buildingMaid:GiveTask(function()
        loadedBuildings[buildingName] = nil
    end)

    if buildingModel:HasTag("ExpeditionNPCOverhead") then
        local buildingInfo = Information.Expeditions.Buildings[buildingName] or {}
        buildingModel:SetAttribute("ObjectText", buildingInfo.Name or buildingName)
        buildingModel:SetAttribute("Gradient", buildingInfo.Gradient)
    end

    buildingMaid:GiveTask(
        Nodes.BIND_TO_PLAYER_DATA_PATH:InvokeSelf(
            { "ExpeditionData", "Buildings", buildingName },
            function(buildingData)
                local isVisible = buildingData ~= nil
                if isVisible then
                    showBuilding(buildingName)
                else
                    hideBuilding(buildingName)
                end
                Nodes.EXPEDITION_BUILDING_TOGGLE:FireSelf(buildingName, isVisible, buildingModel, buildingData)
            end
        )
    )
end

local function cleanupBuilding(buildingModel: Model)
    local buildingName = buildingModel.Name
    Nodes.EXPEDITION_BUILDING_TOGGLE:FireSelf(buildingName, false, buildingModel, nil)
    showBuilding(buildingName)
    maid[buildingName] = nil
end

CollectionService:GetInstanceAddedSignal("ExpeditionBuildingPreview"):Connect(setupBuilding)
CollectionService:GetInstanceRemovedSignal("ExpeditionBuildingPreview"):Connect(cleanupBuilding)

for _, tagged in CollectionService:GetTagged("ExpeditionBuildingPreview") do
    setupBuilding(tagged)
end
