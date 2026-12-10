local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local PlayerService = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")

local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local Types = require(Shared:WaitForChild("Types"))
local Information = require(Shared:WaitForChild("Information"))
local AssetLoader = require(Shared:WaitForChild("AssetLoader"))
local LootPlan = require(Shared:WaitForChild("LootPlan"))
local Utils = require(Shared:WaitForChild("Utils"))
local TableUtils = require(Shared.Utils:WaitForChild("Table"))
local TargetingFunctions = require(script:WaitForChild("TargetingFunctions"))
local HitboxFunctions = require(script:WaitForChild("HitboxFunctions"))
local StatUtils = require(script:WaitForChild("StatUtils"))
const UnitModel = require("@self/UnitModel")

export type HitboxParameters = HitboxFunctions.Parameters
export type HitboxOverride = HitboxFunctions.HitboxOverride
export type StatParameters = StatUtils.Parameters
export type BuffData = StatUtils.BuffData

local boundingBoxSizeCache = {}
local accessoryConnections = {}

-- CollectionService:GetTagged allocates a fresh list on every call; these helpers keep
-- one list/set per tag alive and patch it via tag signals. Hot paths (raycast ignore
-- lists, placement checks) call them every frame. Returned tables are shared - callers
-- must never mutate them.
local cachedTagLists: { [string]: { Instance } } = {}
local cachedTagSets: { [string]: { [Instance]: true } } = {}

local function getTaggedListCached(tag: string): { Instance }
    local list = cachedTagLists[tag]
    if not list then
        list = CollectionService:GetTagged(tag)
        cachedTagLists[tag] = list

        CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
            if not table.find(list, instance) then
                table.insert(list, instance)
            end
        end)
        CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
            local index = table.find(list, instance)
            if index then
                table.remove(list, index)
            end
        end)
    end
    return list
end

local function getTaggedSetCached(tag: string): { [Instance]: true }
    local set = cachedTagSets[tag]
    if not set then
        set = {}
        for _, instance in CollectionService:GetTagged(tag) do
            set[instance] = true
        end
        cachedTagSets[tag] = set

        CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
            set[instance] = true
        end)
        CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
            set[instance] = nil
        end)
    end
    return set
end

local UnitUtils = {}

UnitUtils.DEFAULT_UNIT_SIZE = Vector3.new(2, 3, 1)

UnitUtils.TargetPriorities = {
    "First",
    "Last",
    "Closest",
    "Strongest",
    "Boss",
    "Weakest",
    "Shielded",
    "Fastest",
    "None"
}

function UnitUtils:GetModelType(unitFolder, unitData: Types.UnitData)
    if unitData.Shiny and unitFolder:FindFirstChild("Shiny") then
        return unitFolder["Shiny"]
    end
    -- if unitData.Skin and unitFolder:FindFirstChild(unitData.Skin) then return
    -- unitFolder[unitData.Skin] end

    return unitFolder:FindFirstChildOfClass("Model")
end

-- function UnitUtils:SetupBillboardGui(model, unitName: Types.UnitName, unitData:
-- Types.UnitData) local billboard = script:WaitForChild("UnitBillboard"):Clone()
-- billboard.Parent = model:FindFirstChild("Head")

--  local unitName = unitData.Asset or unitName local assetData =
--  Information:GetAsset(unitName)

--  billboard.Labels.UnitName.Text = assetData.DisplayName or unitName
--  --billboard.Labels.UnitName.UIGradient.Color =

--  local trait = unitData.Trait billboard.Labels.TraitImage.Image = (trait) and
--  Information.Traits:GetTraitImage(trait) or ""
--  billboard.Labels.TraitImage.UIGradient.Color = (trait) and
--  Information.Traits:GetTraitGradient(trait) or
--  billboard.Labels.TraitImage.UIGradient.Color end

function UnitUtils:IsUnitVFXDisabled(disabledVFX: { [string]: any }?, unitName: Types.UnitName): boolean
    if not disabledVFX then
        return false
    end

    if disabledVFX[unitName] and disabledVFX[unitName] == true then
        return true
    end

    return false
end

function UnitUtils:GetUnitInfo(unitName: Types.UnitName)
    return Information:GetAsset(unitName)
end

function UnitUtils:GetSkinNameFromID(skinId: Types.SkinID, playerData: Types.PlayerData?): string?
    local playerData = playerData or {}
    local playerSkinData = playerData.SkinData or {}
    local skinData = playerSkinData[skinId] or {}
    return skinData.Asset
end

function UnitUtils:GetUpgradeStats(unitName: Types.UnitName, upgrade: number)
    local unitInfo = UnitUtils:GetUnitInfo(unitName)
    local upgradeInfo = unitInfo.UpgradeInfo
    local upgrade = upgrade
    return upgradeInfo[upgrade]
end

-- extraPriorities come from the gamemode (GameState.ExtraTargetPriorities) and go before
-- "None"
function UnitUtils:GetAllowedTargeting(upgradeInfo: {}?, extraPriorities: { string }?): { string }
    local upgradeInfo = upgradeInfo or {}
    local hitboxType = upgradeInfo.HitboxType
    local isSupport = hitboxType == "Farm" or hitboxType == "Support"

    if isSupport then
        return { "None" }
    end
    if not extraPriorities or #extraPriorities == 0 then
        return UnitUtils.TargetPriorities
    end

    local priorities = table.clone(UnitUtils.TargetPriorities)
    local none = table.remove(priorities)
    table.move(extraPriorities, 1, #extraPriorities, #priorities + 1, priorities)
    table.insert(priorities, none)
    return priorities
end

function UnitUtils:IsUnitNameFarm(unitName: Types.UnitName): boolean
    local upgradeInfo = UnitUtils:GetUpgradeStats(unitName, 0)

    if upgradeInfo and upgradeInfo.HitboxType == "Farm" then
        return true
    end
    return false
end

function UnitUtils:IsUnitNameSupport(unitName: Types.UnitName): boolean
    local upgradeInfo = UnitUtils:GetUpgradeStats(unitName, 0)

    if upgradeInfo and (upgradeInfo.HitboxType == "Farm" or upgradeInfo.HitboxType == "Support") then
        return true
    end
    return false
end

function UnitUtils:GetFreeEquipmentSlotIndex(
    unitName: Types.UnitName,
    currentEquipment: { [string]: any }?,
    equipmentType: string
): number?
    local slotTypes = Information.Equipment:GetSlotTypesFromName(unitName)
    local currentEquipment = currentEquipment or {}

    for slotIndex, slotType in slotTypes do
        if not Information.Equipment:IsEquipmentTypeAllowed(equipmentType, slotType) then
            continue
        end
        if not currentEquipment[tostring(slotIndex)] then
            return slotIndex
        end
    end
    return nil
end

type RandomParams = {
    Update: number?,
    ForceEvolution: boolean?,
    RarityChances: { [string]: number }?,
    ExcludedUnits: { string }?
}
function UnitUtils:GetRandomUnit(randomParams: RandomParams)
    local lootPlan = LootPlan.newSingle()

    local unitRarity
    if randomParams.RarityChances then
        local rarityLootPlan = LootPlan.newSingle()
        for rarityName, weight in randomParams.RarityChances do
            rarityLootPlan:AddLoot(rarityName, weight)
        end
        unitRarity = rarityLootPlan:GetRandomLoot()
    end

    for unitName, unitInfo in Information.Units do
        local rarity = unitInfo.Rarity
        if unitRarity and rarity ~= unitRarity then
            continue
        end

        if randomParams.ExcludedUnits and table.find(randomParams.ExcludedUnits, unitName) then
            continue
        end

        if (unitInfo.Update or 0) > (randomParams.Update or 0) or unitInfo.Hidden then
            continue
        end

        if
            randomParams.ForceEvolution
            and Information.Evolutions
            and Information.Evolutions:GetFirstEvolvedUnit(unitName)
        then
            continue
        end

        lootPlan:AddLoot(unitName, 1)
    end

    return lootPlan:GetRandomLoot()
end

function UnitUtils:GetUnitModel(unitName: Types.UnitName, extraData: {}?): Model
    return UnitModel(unitName, extraData)
end

function UnitUtils:GetUnitBoundingBoxSize(unitName: Types.UnitName, unitModel: Model?): Vector3
    -- local size = boundingBoxSizeCache[unitName]

    -- if not size then local model: Model = unitModel or self:GetUnitModel(unitName)
    -- local modelScale = model:GetScale()

    --  local baseScale = 0.5 local yOffset = 3

    --  local multiplier = 1 + (modelScale - baseScale) yOffset *= multiplier

    --  size = model:GetAttribute("BoundingBoxSize") or Vector3.new(2, yOffset, 1)
    --  boundingBoxSizeCache[unitName] = size end return size

    -- Easier to change offset for specific non format models
    if unitModel then
        return unitModel:GetAttribute("BoundingBoxSize") or UnitUtils.DEFAULT_UNIT_SIZE
    end

    -- Without a live model this used to clone the whole asset model on every call just to
    -- read one attribute; the attribute comes from the static asset, so cache it per unit
    -- name.
    local size = boundingBoxSizeCache[unitName]
    if size == nil then
        local model: Model = self:GetUnitModel(unitName)
        size = model:GetAttribute("BoundingBoxSize") or UnitUtils.DEFAULT_UNIT_SIZE
        model:Destroy()
        boundingBoxSizeCache[unitName] = size
    end
    return size
end

function UnitUtils:GetUnitBoundingBox(unitName: Types.UnitName): Part
    local boundingBox = Instance.new("Part")
    boundingBox.Size = self:GetUnitBoundingBoxSize(unitName)
    boundingBox.CanCollide = false
    boundingBox.Anchored = false
    boundingBox.Massless = true
    boundingBox.CastShadow = false
    boundingBox.Transparency = 1 -- game.ReplicatedStorage.FusionPackage.Components.Game.Placement handles it
    boundingBox.Material = Enum.Material.Neon
    boundingBox.Name = "BoundingBox"
    boundingBox:AddTag("UnitBoundingBox")
    return boundingBox
end

function UnitUtils:GetRaycastIgnoreList(): {}
    return {
        workspace:FindFirstChild("Enemies"),
        workspace:FindFirstChild("UnitFollowers"),

        getTaggedListCached("UnitCollision"),
        getTaggedListCached("EnemyCollision"),
        getTaggedListCached("SummonCollision"),
        getTaggedListCached("UnitFollower"),

        getTaggedListCached("IgnoreRaycast"),
        getTaggedListCached("IgnoreRays"),

        getTaggedListCached("HighlightGroup_Selectable"),
        getTaggedListCached("HighlightGroup_UnitPlacement"),
        getTaggedListCached("HighlightGroup_Hoverable"),

        game.Workspace.CurrentCamera,
        game.Workspace:FindFirstChild("Players")
    }
end

function UnitUtils:GetPlacementIgnoreList(): {}
    return {
        getTaggedListCached("IgnoreRaycast"),
        getTaggedListCached("IgnoreRays"),
        getTaggedListCached("UnitFollower"),

        game.Workspace:FindFirstChild("Players"),
        game.Workspace.CurrentCamera,

        getTaggedListCached("HighlightGroup_UnitPlacement")
    }
end

function UnitUtils:IsPlacementAllowed(unitName: Types.UnitName, targetCFrame: CFrame, extraData: {}?): boolean?
    local unitInfo = Information:GetAsset(unitName)
    assert(unitInfo, `Unit info not found for unit: {unitName}`)

    local boundingBoxSize = self:GetUnitBoundingBoxSize(unitName)
    local allowedPlacement =
        getTaggedSetCached(if unitInfo.PlacementType == "Ground" then "GroundPlacement" else "HillPlacement")
    local ignoreList = self:GetPlacementIgnoreList()

    local rayParams = RaycastParams.new()
    rayParams.ExcludeInstances = ignoreList
    rayParams.IncludeInstances = nil

    local halfY = boundingBoxSize.Y / 2
    local direction = Vector3.new(0, -(halfY + 1), 0)
    local rayOrigin = targetCFrame + Vector3.new(0, halfY, 0)

    local rayResult = game.Workspace:Blockcast(rayOrigin, boundingBoxSize, direction, rayParams)
    if not rayResult or not allowedPlacement[rayResult.Instance] then
        return false
    end
    if extraData and extraData.PlacementRoot and not rayResult.Instance:IsDescendantOf(extraData.PlacementRoot) then
        return false
    end

    -- Blockcasts omit geometry already intersecting their starting volume.
    local overlapParams = OverlapParams.new()
    overlapParams.ExcludeInstances = ignoreList
    local blockingParts = {}
    for _, part in workspace:GetPartBoundsInBox(targetCFrame, boundingBoxSize, overlapParams) do
        if part.CanCollide and not allowedPlacement[part] then
            table.insert(blockingParts, part)
        end
    end
    if #blockingParts > 0 then
        -- Bounds alone also cover empty corners of curved or irregular geometry.
        local probe = Instance.new("Part")
        probe.Name = "PlacementOverlapProbe"
        probe.Size = boundingBoxSize
        probe.CFrame = targetCFrame
        probe.Anchored = true
        probe.CanCollide = false
        probe.CanTouch = false
        probe.CanQuery = false
        probe.Transparency = 1
        probe.Parent = workspace

        local exactParams = OverlapParams.new()
        exactParams.IncludeInstances = blockingParts
        exactParams.MaxParts = 1
        local success, overlaps = pcall(function()
            return workspace:GetPartsInPart(probe, exactParams)
        end)
        probe:Destroy()
        if not success then
            error(overlaps, 0)
        end
        if #overlaps > 0 then
            return false
        end
    end

    if RunService:IsClient() and RunService:IsRunning() then
        local otherUnits = Nodes.GET_ALL_UNIT_MODELS:InvokeSelf()
        for _, otherUnit in otherUnits do
            local otherUnitCFrame = otherUnit.PrimaryPart.CFrame
            local otherUnitSize = otherUnit.PrimaryPart.Size

            if Utils:IsBoxesCollide(otherUnitCFrame, otherUnitSize, targetCFrame, boundingBoxSize) then
                return false
            end
        end
    end

    if RunService:IsServer() then
        local otherUnits = Nodes.GET_ALL_UNITS:InvokeSelf()
        local otherPhantoms = Nodes.GET_ALL_PHANTOMS:InvokeSelf()

        local extraData = extraData or {}
        local gameId = extraData.GameID
        local player = extraData.Player

        for _, unit in otherUnits do
            if unit == extraData.IgnoreUnit then
                continue
            end
            if gameId ~= unit:GetGameID() then
                continue
            end

            local otherUnitName = unit:GetUnitName()
            local otherUnitCFrame = unit:GetCFrame()
            local otherUnitSize = self:GetUnitBoundingBoxSize(otherUnitName)

            local unitSize = self:GetUnitBoundingBoxSize(unitName)
            local unitCFrame = targetCFrame

            local isUnitsCollide = Utils:IsBoxesCollide(otherUnitCFrame, otherUnitSize, unitCFrame, unitSize)
            if isUnitsCollide then
                return false
            end
        end

        for _, unit in otherPhantoms do
            if gameId ~= unit:GetGameID() then
                continue
            end

            local otherUnitName = unit:GetUnitName()
            local otherUnitCFrame = unit:GetCFrame()
            local otherUnitSize = self:GetUnitBoundingBoxSize(otherUnitName)

            local unitSize = self:GetUnitBoundingBoxSize(unitName)
            local unitCFrame = targetCFrame

            local isUnitsCollide = Utils:IsBoxesCollide(otherUnitCFrame, otherUnitSize, unitCFrame, unitSize)
            if isUnitsCollide then
                return false
            end
        end
    end

    return true
end

function UnitUtils:FindTargetID(
    targetPriority: string,
    origin: CFrame,
    range: number,
    gameId: string?,
    isSupport: boolean?
): string?
    if not TargetingFunctions[targetPriority] then
        warn(`Targeting function: {targetPriority} doesn't exist!`)
        return
    end
    return TargetingFunctions[targetPriority](origin, range, gameId)
end

function UnitUtils:GetTargetPosition(targetId: string?)
    return Nodes.GET_ENEMY_POSITION:InvokeSelf(targetId)
end

function UnitUtils:FindTargetPosition(targetPriority: string, origin: CFrame, range: number): CFrame
    if not TargetingFunctions[targetPriority] then
        warn(`Targeting function: {targetPriority} doesn't exist!`)
        return
    end
    local targetId = TargetingFunctions[targetPriority](origin, range)
    return Nodes.GET_ENEMY_POSITION:InvokeSelf(targetId)
end

function UnitUtils:GetFacingTargetCFrame(unitPosition: Vector3, targetPosition: Vector3)
    return CFrame.lookAt(
        Vector3.new(unitPosition.X, unitPosition.Y, unitPosition.Z),
        Vector3.new(targetPosition.X, unitPosition.Y, targetPosition.Z)
    )
end

local function castSingleHitbox(params: HitboxFunctions.Parameters): {}
    local hitboxType = params.HitboxType
    assert(HitboxFunctions[hitboxType], `Hitbox function: {hitboxType} doesn't exist!`)
    return HitboxFunctions[hitboxType](params)
end

-- Casts params' hitbox, then each of params.ExtraHitboxes (their fields override
-- params'), and returns every target any of them hit. The second result is the hitbox
-- type that caught each target (main hitbox first), only when there are extras
function UnitUtils:CastHitbox(params: HitboxFunctions.Parameters): ({}, { [string]: string }?)
    local extraHitboxes = params.ExtraHitboxes
    if not extraHitboxes or #extraHitboxes == 0 then
        return castSingleHitbox(params)
    end

    -- A new table: some hitbox functions (e.g. Global) return the target query's own
    -- table
    local result = {}
    local caughtBy = {}

    local function add(castParams: HitboxFunctions.Parameters)
        for key, value in castSingleHitbox(castParams) do
            if result[key] ~= nil then
                continue
            end
            result[key] = value
            caughtBy[key] = castParams.HitboxType
        end
    end

    add(params)
    for _, override in extraHitboxes do
        local extraParams = TableUtils.Merge(params, override)
        extraParams.ExtraHitboxes = nil
        add(extraParams)
    end

    return result, caughtBy
end

function UnitUtils:AddTraitAura(unitModel: Model, trait: string): Model?
    local traitAura = trait and Assets.TraitAuras:FindFirstChild(trait)

    if not trait then
        return
    end
    if not traitAura then
        return
    end
    if unitModel:HasTag("DisableTraitAura") then
        return
    end

    local clone: Model = traitAura:Clone()
    clone.Name = "TraitAura"
    clone:PivotTo(unitModel:GetPivot())
    clone:ScaleTo(unitModel:GetScale())
    clone.Parent = unitModel

    local connection = unitModel.PrimaryPart:GetPropertyChangedSignal("Size"):Connect(function()
        clone:ScaleTo(unitModel:GetScale())
    end)

    clone.Destroying:Once(function()
        connection:Disconnect()
        connection = nil
    end)

    for _, part: BasePart in clone:GetDescendants() do
        if not part:IsA("BasePart") then
            continue
        end
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Anchored = false
        part.Massless = true
    end

    for _, part: BasePart in clone:GetChildren() do
        local unitPart = unitModel:FindFirstChild(part.Name)
        if not unitPart then
            continue
        end
        local weld = Instance.new("WeldConstraint", part)
        weld.Part0 = unitPart
        weld.Part1 = part
        part.Transparency = 1
    end

    return clone
end

function UnitUtils:TagUnitAura(unitModel: Model, isEnabled: boolean)
    for _, descendant: Instance in unitModel:GetDescendants() do
        if not descendant:IsA("Beam") and not descendant:IsA("ParticleEmitter") then
            continue
        end
        if not descendant.Enabled then
            continue
        end

        descendant:AddTag("BaseUnitAura")
    end
end

function UnitUtils:SetupFollowerBillboard(model: Model, extraData: {}?): BillboardGui
    local extraData = extraData or {}
    if not extraData.SetupBillboard then
        return
    end
    if not extraData.Trait then
        return
    end

    local trait = extraData.Trait
    local traitInfo = Information.Traits:GetTraitInfo(trait)
    if not traitInfo then
        return
    end

    local traitRarity = traitInfo.Rarity
    local traitGradient = Colors.Gradients[traitRarity]

    local modelRoot = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.fromScale(0.8, 0.8)
    billboard.SizeOffset = Vector2.new(0, 2.5)
    billboard.Parent = modelRoot

    local traitIcon = Instance.new("ImageLabel")
    traitIcon.Parent = billboard
    traitIcon.Size = UDim2.fromScale(1, 1)
    traitIcon.BackgroundTransparency = 1
    traitIcon.Image = traitInfo.Image

    local gradient = Instance.new("UIGradient")
    gradient.Parent = traitIcon
    gradient.Color = traitGradient

    return billboard
end

local unitAuraCleanups = setmetatable({}, { __mode = "k" })

function UnitUtils:SetupUnitAura(model: Model, traitName: string): (RBXScriptConnection, RBXScriptConnection)
    local previousCleanup = unitAuraCleanups[model]
    if previousCleanup then
        previousCleanup()
    end
    if not traitName then
        return
    end
    if model:HasTag("TraitAuraDisabled") then
        return
    end

    local traitVFX
    local isEnabled = true
    local cleaned = false

    local function update(isEnabled: boolean)
        if cleaned then
            return
        end
        if isEnabled and not traitVFX then
            traitVFX = UnitUtils:AddTraitAura(model, traitName)
            return
        end

        if not isEnabled and traitVFX then
            traitVFX:Destroy()
            traitVFX = nil
            return
        end
    end

    local settingConnection = Nodes.BIND_SETTING:InvokeSelf("TraitAuraEnabled", function(newIsEnabled: boolean)
        isEnabled = newIsEnabled
        if model:GetAttribute("TraitAuraHidden") then
            update(false)
            return
        end
        update(isEnabled)
    end)

    local attributeConnection = model:GetAttributeChangedSignal("TraitAuraHidden"):Connect(function()
        if model:GetAttribute("TraitAuraHidden") and traitVFX then
            update(false)
            return
        end

        if not model:GetAttribute("TraitAuraHidden") then
            update(isEnabled)
            return
        end
    end)

    local destroyingConnection
    local function cleanup()
        if cleaned then
            return
        end
        cleaned = true
        attributeConnection:Disconnect()
        settingConnection:Disconnect()
        if destroyingConnection then
            destroyingConnection:Disconnect()
        end
        if traitVFX then
            traitVFX:Destroy()
            traitVFX = nil
        end
        unitAuraCleanups[model] = nil
    end
    unitAuraCleanups[model] = cleanup
    destroyingConnection = model.Destroying:Once(cleanup)

    return settingConnection, attributeConnection
end

function UnitUtils:RemoveUnitAccessory(unitModel: Model)
    local oldAccessory = unitModel:FindFirstChild("_AccessoryModel")
    if oldAccessory then
        oldAccessory:Destroy()
    end
end

function UnitUtils:SetupUnitAccessory(unitModel: Model, accessoryName: string)
    -- Destroy old accessory (also cancels any in progress setup via holder.Destroying)
    UnitUtils:RemoveUnitAccessory(unitModel)
    if not accessoryName then
        return
    end

    -- holder reference before yield so a newer setup can stop this one
    local holder = Instance.new("Folder")
    holder.Name = "_AccessoryModel"
    holder.Parent = unitModel

    local thread
    thread = task.spawn(function()
        local accessoryModel = AssetLoader:GetAssetModel(accessoryName)
        if not accessoryModel then
            warn(`Accessory model not found for accessory: {accessoryName}`)
            thread = nil
            return
        end

        -- return if holder is no longer parented; aka setup was stopped
        if not holder.Parent then
            thread = nil
            return
        end

        local unitScale = unitModel:GetScale()
        local unitPivot = unitModel:GetPivot()

        -- leave unparented so intro tweens can't mutate it
        local modelToUse: Model = accessoryModel:Clone()
        modelToUse:PivotTo(unitPivot)
        modelToUse:ScaleTo(unitScale)

        for _, child in modelToUse:GetDescendants() do
            if child.Parent == modelToUse then
                child.Parent = holder
            else -- If there is a model, with a primarypart, it gets anchored from optimizeAsset
                if child:IsA("BasePart") then
                    child.Anchored = false
                    child.CanCollide = false
                    child.CastShadow = false
                end
            end
        end

        modelToUse:Destroy()

        if not holder.Parent then
            thread = nil
            return
        end

        for index, child in holder:GetChildren() do
            if not child:IsA("BasePart") then
                continue
            end

            local unitPart: BasePart = unitModel:FindFirstChild(child.Name)
            if not unitPart then
                child:Destroy()
                continue
            end

            child.CFrame = unitPart.CFrame
            child.CanCollide = false
            child.CanQuery = false
            child.Anchored = false
            child.Massless = true
            child.CastShadow = false

            -- Rename to avoind base part name duplicates
            child.Name = "AccessoryPart" .. index

            local weld = Instance.new("Weld")
            weld.Parent = child
            weld.Part0 = unitPart
            weld.Part1 = child

            -- Play any found animation inside main part
            local animation = child:FindFirstChildWhichIsA("Animation", true)
            if animation then
                Utils:PlayAnimation(animation.Parent, animation, Enum.AnimationPriority.Idle, true)
            end
        end

        thread = nil
    end)

    holder.Destroying:Once(function()
        if not thread then
            return
        end
        pcall(task.cancel, thread)
    end)
end

function UnitUtils:RemovePlayerAccessories(character: Model)
    local oldFolder = character:FindFirstChild("_PlayerAccessories")
    if oldFolder then
        oldFolder:Destroy()
    end
end

function UnitUtils:SetupPlayerAccessories(character: Model, accessories: { { Id: string, Name: string } })
    UnitUtils:RemovePlayerAccessories(character)
    if not accessories or #accessories == 0 then
        return
    end

    local rootFolder = Instance.new("Folder")
    rootFolder.Name = "_PlayerAccessories"
    rootFolder.Parent = character

    for _, entry in accessories do
        local accessoryId = entry.Id
        local accessoryName = entry.Name
        if not accessoryId or not accessoryName then
            continue
        end

        local holder = Instance.new("Folder")
        holder.Name = accessoryId
        holder.Parent = rootFolder

        local thread
        thread = task.spawn(function()
            local accessoryModel = AssetLoader:GetAssetModel(accessoryName)
            if not accessoryModel then
                warn(`Accessory model not found for accessory: {accessoryName}`)
                thread = nil
                return
            end

            if not holder.Parent then
                thread = nil
                return
            end

            local characterScale = character:GetScale()
            local characterPivot = character:GetPivot()

            local modelToUse: Model = accessoryModel:Clone()
            modelToUse:PivotTo(characterPivot)
            modelToUse:ScaleTo(characterScale)
            modelToUse.Parent = character

            for _, child in modelToUse:GetDescendants() do
                if child.Parent == modelToUse then
                    child.Parent = holder
                else
                    if child:IsA("BasePart") then
                        child.Anchored = false
                        child.CanCollide = false
                        child.CastShadow = false
                    end
                end
            end

            modelToUse:Destroy()

            for index, child in holder:GetChildren() do
                if not child:IsA("BasePart") then
                    continue
                end

                local characterPart: BasePart = character:FindFirstChild(child.Name)
                if not characterPart then
                    child:Destroy()
                    continue
                end

                child.CFrame = characterPart.CFrame
                child.CanCollide = false
                child.CanQuery = false
                child.Anchored = false
                child.Massless = true
                child.CastShadow = false

                child.Name = "AccessoryPart" .. index

                local weld = Instance.new("Weld")
                weld.Parent = child
                weld.Part0 = characterPart
                weld.Part1 = child

                local animation = child:FindFirstChildWhichIsA("Animation", true)
                if animation then
                    local animModel = animation.Parent
                    task.defer(function() --don't yield
                        task.wait() --wait for  animation to even exist on client, if client this bit is unecessary
                        Utils:PlayAnimation(animModel, animation, Enum.AnimationPriority.Idle, true)
                    end)
                end
            end

            thread = nil
        end)

        holder.Destroying:Once(function()
            if not thread then
                return
            end
            pcall(task.cancel, thread)
        end)
    end
    return rootFolder
end

function UnitUtils:GetRadialCFrame(
    originPos: Vector3,
    radius: number,
    duration: number,
    startTime: number,
    now: number
): CFrame
    local angularSpeed = (2 * math.pi) / duration
    local t = now - startTime
    local angle = t * angularSpeed

    local offset = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
    local newPos = originPos + offset

    local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
    return CFrame.lookAt(newPos, newPos + tangent)
end

function UnitUtils:BuildUnitClient(unitName: Types.UnitName, extraData: {}?)
    local extraData = extraData or {}
    local newUnitModel: Model = self:GetUnitModel(unitName, extraData)
    newUnitModel.Name = unitName
    newUnitModel.PrimaryPart = newUnitModel:FindFirstChild("HumanoidRootPart") or newUnitModel.PrimaryPart

    for _, descendant: Part in newUnitModel:GetDescendants() do
        if not descendant:IsA("BasePart") then
            continue
        end
        descendant.Anchored = false
        descendant.CanCollide = false
        descendant.CanQuery = false
        descendant.CanTouch = false
        descendant.CastShadow = false

        if descendant == newUnitModel.PrimaryPart then
            descendant.Anchored = true
        end
    end

    -- Base Aura
    UnitUtils:TagUnitAura(newUnitModel)

    -- Billboard NO! UnitUtils:SetupFollowerBillboard(newUnitModel, extraData)

    -- Trait Aura: TODO no vfx if IsTraitless
    local traitName = extraData.Trait
    UnitUtils:SetupUnitAura(newUnitModel, traitName)

    -- Setup Accessory
    local accessoryName = extraData.Accessory
    UnitUtils:SetupUnitAccessory(newUnitModel, accessoryName)

    -- Idle Animation
    if not extraData.IgnoreIdle then
        local animDir = newUnitModel:FindFirstChild("Animations", true)
        local idleAnim = animDir and animDir:FindFirstChild("Idle") or Assets.Animations.Placeholders.Idle
        Utils:PlayAnimation(newUnitModel, idleAnim, Enum.AnimationPriority.Idle, true)
    end

    -- Physics
    local boundingBoxSize = UnitUtils:GetUnitBoundingBoxSize(unitName, newUnitModel)
    newUnitModel:SetAttribute("BoundingBoxSize", boundingBoxSize)
    Utils:SetCollisionGroup(newUnitModel, "Unit")

    return newUnitModel
end

function UnitUtils:CreateGameUnitModel(unitName: string, cframe: CFrame, extraData: {})
    local unitModel = Instance.new("Model")
    unitModel.Name = unitName

    local rootPart = Instance.new("Part", unitModel)
    rootPart.Size = self:GetUnitBoundingBoxSize(unitName)
    rootPart.Transparency = 1
    rootPart.Anchored = true
    rootPart.CanCollide = false
    rootPart.Massless = false
    rootPart.Material = Enum.Material.SmoothPlastic
    rootPart.Color = Color3.new(0, 1, 0.164706)
    rootPart.Name = "HumanoidRootPart"
    rootPart:AddTag("UnitBoundingBox")

    unitModel.PrimaryPart = rootPart
    unitModel:PivotTo(cframe)
    unitModel.Parent = workspace.Units

    local visualModel = UnitUtils:BuildUnitClient(unitName, extraData)
    visualModel.Name = "VisualModel"
    visualModel.Parent = unitModel
    visualModel:PivotTo(cframe)

    local groundVFX
    local settingConnection = Nodes.BIND_SETTING:InvokeSelf("DisplayUnitCircles", function(isEnabled: boolean)
        if isEnabled then
            groundVFX = UnitUtils:AddGroundVFX(unitModel)
        elseif groundVFX then
            groundVFX:Destroy()
            groundVFX = nil
        end
    end)
    visualModel.Destroying:Once(function()
        settingConnection:Disconnect()
        settingConnection = nil
    end)

    visualModel:SetAttribute("UnitID", extraData.UnitID)
    visualModel:SetAttribute("GameUnitID", extraData.GameUnitID)
    unitModel:SetAttribute("BoundingBoxSize", visualModel:GetAttribute("BoundingBoxSize"))

    -- Modifiers
    Utils:TagModel(unitModel, "UnitCollision")
    unitModel:AddTag("Unit")
    unitModel:AddTag("Hoverable")
    unitModel:AddTag("HighlightOnHover")
    unitModel:AddTag("Selectable")
    unitModel:AddTag("HighlightOnSelect")

    return unitModel, visualModel
end

function UnitUtils:GetVFXSendList(unitName: string, gameId: string, sender: Player?)
    if not RunService:IsServer() then
        return
    end

    local playerClasses = require(ServerStorage.Modules.PlayerClasses :: any)

    local list = {}
    for _, player in PlayerService:GetPlayers() do
        local playerClass = playerClasses[player]
        if not playerClass then
            continue
        end
        if not playerClass:IsUnitVFXVisible(unitName) then
            continue
        end

        if playerClass:GetSettingValue("OwnUnitVFXEnabled") and player == sender then
            table.insert(list, player)
            continue
        end

        if playerClass:GetSettingValue("OtherUnitVFXEnabled") and player ~= sender then
            table.insert(list, player)
        end
    end
    return list
end

function UnitUtils:AddGroundVFX(unitModel: Model)
    local excludeList = UnitUtils:GetRaycastIgnoreList()
    table.insert(excludeList, unitModel)
    local position, ground = Utils:GetPositionOnGround(unitModel.PrimaryPart.Position, nil, excludeList)
    local highlight = Assets.VisualEffects.AoeAssets.Highlight:Clone()
    highlight.Name = "PlacementHighlight"
    highlight.CFrame = CFrame.new(position)
    highlight.Anchored = true
    highlight.CanCollide = false
    highlight.CanQuery = false
    highlight.Parent = unitModel

    TweenService:Create(
        highlight.SurfaceGui.Outer,
        TweenInfo.new(5, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
        { Rotation = 360 }
    ):Play()
    TweenService:Create(
        highlight.SurfaceGui.Inner,
        TweenInfo.new(10, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
        { Rotation = 360 }
    ):Play()

    -- A late join can create units before their floor is available locally.
    if not ground then
        local retryThread
        local destroyConnection = highlight.Destroying:Once(function()
            if retryThread then
                pcall(task.cancel, retryThread)
                retryThread = nil
            end
        end)

        retryThread = task.defer(function()
            for _ = 1, 120 do
                task.wait(0.25)
                local rootPart = unitModel.PrimaryPart
                if not unitModel.Parent or not highlight.Parent or not rootPart then
                    break
                end

                local retryExcludeList = UnitUtils:GetRaycastIgnoreList()
                table.insert(retryExcludeList, unitModel)
                local groundedPosition, groundPart = Utils:GetPositionOnGround(rootPart.Position, nil, retryExcludeList)
                if groundPart then
                    highlight.CFrame = CFrame.new(groundedPosition)
                    break
                end
            end

            destroyConnection:Disconnect()
            retryThread = nil
        end)
    end

    return highlight
end

function UnitUtils:GetAllSkillNames(unitName: string): { [number]: string }
    local unitInfo = Information.Units[unitName]
    if not unitInfo then
        warn(`Unable to find unit info for unit {unitName}`)
        return
    end

    local skillNames = {}
    local skillsInfo = unitInfo.SkillInfo or {}

    for skillName in skillsInfo do
        table.insert(skillNames, skillName)
    end

    return skillNames
end

function UnitUtils:ProvideAllVFXAssets(player: Player, unitName: string)
    local unitName = string.gsub(unitName, "EVO", "")
    Nodes.PROVIDE_UNIT_VFX:FireSelf(player, unitName)
end

function UnitUtils:BuildUnitServer(
    owner: Player,
    placementCFrame: CFrame,
    unitData: Types.UnitData,
    unitId: Types.UnitID
)
    -- Model
    local newUnitModel = Instance.new("Model")
    newUnitModel.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    newUnitModel.Name = unitData.Asset

    local rootPart = Instance.new("Part", newUnitModel)
    rootPart.Size = self:GetUnitBoundingBoxSize(unitData.Asset)
    rootPart.Transparency = 1
    rootPart.Anchored = true
    rootPart.CanCollide = false
    rootPart.Massless = false
    rootPart.Material = Enum.Material.SmoothPlastic
    rootPart.Color = Color3.new(0, 1, 0.164706)
    rootPart.Name = "HumanoidRootPart"

    newUnitModel.PrimaryPart = rootPart
    newUnitModel:PivotTo(placementCFrame)

    -- Physics
    Utils:SetCollisionGroup(newUnitModel, "Unit")

    -- Modifiers
    newUnitModel:AddTag("Unit")
    newUnitModel:AddTag("Hoverable")
    newUnitModel:AddTag("HighlightOnHover")
    newUnitModel:AddTag("Selectable")
    newUnitModel:AddTag("HighlightOnSelect")

    -- Attributes
    newUnitModel:SetAttribute("UnitID", unitId)
    newUnitModel.Parent = workspace.Units

    return newUnitModel
end

return TableUtils.Merge(TableUtils.Merge(UnitUtils, StatUtils), TableUtils.Merge(HitboxFunctions, TargetingFunctions))
