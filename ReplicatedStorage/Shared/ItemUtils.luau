local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Information = require(ReplicatedStorage.Shared.Information)
local Types = require(ReplicatedStorage.Shared.Types)
local UnitUtils = require(ReplicatedStorage.Shared.UnitUtils)

local raycastWaterParams = RaycastParams.new()
raycastWaterParams.FilterType = Enum.RaycastFilterType.Exclude

local waterOverlapParams = OverlapParams.new()
waterOverlapParams.FilterType = Enum.RaycastFilterType.Include

local ItemUtils = {}

-- Capture zone around the player's character, and spot if there are any water parts in a
-- general radius.
function ItemUtils:IsPlayerNearWater(player: Player, radius: number?): (boolean, { BasePart? })
    local character = player and player.Character
    local root = character and character.PrimaryPart
    if not character or not root then
        return false
    end

    waterOverlapParams.FilterDescendantsInstances = CollectionService:GetTagged("Water")

    local nearbyParts = workspace:GetPartBoundsInRadius(root.Position, radius or 20, waterOverlapParams)
    return #nearbyParts > 0, nearbyParts
end

function ItemUtils:IsPositionNearWater(position: Vector3, radius: number?): (boolean, { BasePart? })
    waterOverlapParams.FilterDescendantsInstances = CollectionService:GetTagged("Water")
    local nearbyParts = workspace:GetPartBoundsInRadius(position, radius or 4, waterOverlapParams)
    return #nearbyParts > 0, nearbyParts
end

-- Raycast from a point to target position to detect if water is visible.
function ItemUtils:RaycastToWater(origin: Vector3, target: Vector3): RaycastResult?
    local direction = target - origin
    if direction.Magnitude < 0.01 then
        return
    end

    raycastWaterParams.FilterDescendantsInstances = UnitUtils:GetRaycastIgnoreList()

    local paddedDirection = direction + direction.Unit * 0.5
    local result = workspace:Raycast(origin, paddedDirection, raycastWaterParams)

    if result and result.Instance and result.Instance:HasTag("Water") then
        return result
    end

    -- If missed, confirm around radius
    local checkPosition = result and result.Position or origin + paddedDirection
    local isNear, nearbyParts = ItemUtils:IsPositionNearWater(checkPosition)
    if not isNear then
        return
    end

    return {
        Position = checkPosition,
        Instance = nearbyParts[1]
    } :: RaycastResult
end

function ItemUtils:SetPartProperties(part: BasePart, props: {}?)
    props = props or {}
    part.Anchored = props.Anchored or false
    part.CanCollide = props.CanCollide or false
    part.CanQuery = props.CanQuery or false
    part.CanTouch = props.CanTouch or false
end

function ItemUtils:GetAssetAnimation(assetModel: Model, animationName: string): Animation?
    local animationsFolder = assetModel and assetModel:FindFirstChild("Animations")
    local animation = animationsFolder and animationsFolder:FindFirstChild(animationName)

    if not animation then
        warn(`No "{animationName}" animation found under {assetModel and assetModel.Name}/Animations`)
    end
    return animation
end

function ItemUtils:EquipModelToCharacter(character: Model, assetModel: Model, assetData: Types.AssetData): Model
    assert(assetModel and assetModel.ClassName == "Model", `Can't equip a non-model type to character!`)
    assert(character and character.ClassName == "Model", `Character does not exist!`)
    assert(typeof(assetData) == "table" and assetData.Asset, `AssetData is missing to equip model!`)

    local assetType = Information:GetAssetType(assetData.Asset)
    if ItemUtils[`Equip{assetType}ToCharacter`] then
        return ItemUtils[`Equip{assetType}ToCharacter`](character, assetModel, assetType)
    end

    local model = assetModel:Clone()
    for _, child in model:GetChildren() do
        if not child:IsA("BasePart") then
            continue
        end

        ItemUtils:SetPartProperties(child)

        local isLimbPart = character:FindFirstChild(child.Name)
        if not isLimbPart then
            continue
        end

        child.CFrame = character[child.Name].CFrame

        local joint = Instance.new("Motor6D")
        joint.Part0 = character[child.Name]
        joint.Part1 = child
        joint.Parent = child
        joint.Name = "Handle"
    end

    model.Parent = character
    return model
end

function ItemUtils:UnequipModelFromCharacter(character: Model, assetId: Types.AssetID)
    if not character then
        return
    end
    if assetId and character:FindFirstChild(assetId) then
        character:FindFirstChild(assetId):Destroy()
    end
end

return ItemUtils
