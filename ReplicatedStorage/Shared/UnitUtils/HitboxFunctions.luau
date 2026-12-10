local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local EnemyTargetBounds = require(ReplicatedStorage.Shared.EnemyTargetBounds)
local isServer = RunService:IsServer()
local isClient = RunService:IsClient()

local ENEMY_SIZE = Vector3.new(1, 2, 1)
local boundingBoxParams = OverlapParams.new()

-- An extra hitbox cast on top of the main one (see UnitUtils:CastHitbox); every field it
-- leaves out comes from the main hitbox
export type HitboxOverride = {
    TargetType: ("Enemy" | "Unit")?,
    OriginCFrame: CFrame?,
    TargetCFrame: CFrame?,
    HitboxType: ("Full" | "Circle" | "Line" | "Cone" | "Global")?,
    HitboxSize: number?,
    Range: number?
}

export type Parameters = {
    TargetType: ("Enemy" | "Unit")?,
    OriginCFrame: CFrame,
    TargetCFrame: CFrame,
    HitboxType: "Full" | "Circle" | "Line" | "Cone" | "Global",
    HitboxSize: number,
    Range: number,
    GameID: string?,
    MapID: string?,
    ExtraHitboxes: { HitboxOverride }?
}

local HitboxFunctions = {}

local function createVisualizer(origin: CFrame, size: Vector3, shape: Enum.PartType)
    if isClient and not workspace:GetAttribute("VisualizeHitboxClient") then
        return
    end

    if isServer and not workspace:GetAttribute("VisualizeHitboxServer") then
        return
    end

    local part = Instance.new("Part")
    part.CanCollide = false
    part.Massless = true
    part.CanQuery = false
    part.Transparency = 0.8
    part.Material = Enum.Material.Neon
    part.Color = Color3.new(1, 0, 0.0156863)
    part.Parent = workspace
    part.Shape = shape
    part.Anchored = true
    part.CFrame = origin
    part.Size = size
    game.Debris:AddItem(part, 0.2)
end

local function getArrayOfUnitModels(baseParts: { BasePart }): { [Model]: CFrame }
    local result = {}
    for _, part in baseParts do
        local unitId = part.Parent and part.Parent:GetAttribute("UnitID")
        if unitId and not result[unitId] then
            result[unitId] = part.Parent:GetPivot()
        end
    end
    return result
end

local function isInsideAABB(origin: CFrame, halfSize: Vector3, point: Vector3, halfEnemy: Vector3): boolean
    local localPos = origin:PointToObjectSpace(point)
    return math.abs(localPos.X) <= halfSize.X + halfEnemy.X
        and math.abs(localPos.Y) <= halfSize.Y + halfEnemy.Y
        and math.abs(localPos.Z) <= halfSize.Z + halfEnemy.Z
end

local function getTargetsInRadius(
    targets: { [string]: CFrame },
    origin: Vector3,
    radius: number,
    boundingBoxParams: RaycastParams,
    gameId: string?,
    targetBounds: { [string]: EnemyTargetBounds.Bounds }?
)
    local result = {}

    for key, targetCFrame: CFrame in targets do
        local pos = targetCFrame.Position
        local bounds = targetBounds and targetBounds[key]
        if bounds then
            if not EnemyTargetBounds.InRadius(bounds, origin, radius) then
                continue
            end
        elseif (pos - origin).Magnitude > radius then
            continue
        end
        result[key] = targetCFrame
    end
    return result
end

local function getTargetsInBox(
    targets: { [string]: CFrame },
    origin: CFrame,
    size: Vector3,
    boundingBoxParams: RaycastParams,
    gameId: string?,
    targetBounds: { [string]: EnemyTargetBounds.Bounds }?
)
    local _visualizer = createVisualizer(origin, size, Enum.PartType.Block)
    local halfSize = size * 0.5
    local result = {}

    for key, targetCFrame in targets do
        local bounds = targetBounds and targetBounds[key]
        if bounds then
            if EnemyTargetBounds.InBox(bounds, origin, size) then
                result[key] = targetCFrame
            end
        elseif isInsideAABB(origin, halfSize, targetCFrame.Position, ENEMY_SIZE * 0.5) then
            result[key] = targetCFrame
        end
    end
    return result
end

local function isInFOV(
    originPosition: Vector3,
    enemyPosition: Vector3,
    fieldOfView: number,
    direction: Vector3
): boolean
    local toEnemy = (enemyPosition - originPosition).Unit
    local dot = direction:Dot(toEnemy)
    local cosThreshold = math.cos(math.rad(fieldOfView / 2))
    return dot >= cosThreshold
end

local function getTargetsInCone(
    targets: { [string]: CFrame },
    origin: CFrame,
    targetCFrame: CFrame,
    range: number,
    coneRadius: number,
    gameId: string?,
    targetBounds: { [string]: EnemyTargetBounds.Bounds }?
)
    local aimCFrame = targetCFrame
    local direction = (targetCFrame.Position - origin.Position).Unit
    local result = {}

    for key, targetCFrame in targets do
        local enemyPos = targetCFrame.Position
        local unitPos = origin.Position
        local distance = (enemyPos - origin.Position).Magnitude

        local bounds = targetBounds and targetBounds[key]
        if bounds then
            if EnemyTargetBounds.InCone(bounds, origin, aimCFrame, range, coneRadius) then
                result[key] = targetCFrame
            end
        elseif distance <= range and isInFOV(unitPos, enemyPos, coneRadius, direction) then
            result[key] = targetCFrame
        end
    end
    return result
end

local function getEnemies(params: Parameters)
    return Nodes.GET_ENEMY_CFRAMES:InvokeSelf(params)
end

local function getUnits(params: Parameters)
    if isServer then
        local units = Nodes.GET_ALL_UNITS:InvokeSelf(params.GameID)
        local cframes = {}

        for key, unit in units do
            cframes[key] = unit:GetCFrame()
        end
        return cframes
    else
        boundingBoxParams.IncludeInstances = CollectionService:GetTagged("Unit")

        return getArrayOfUnitModels(
            workspace:GetPartBoundsInRadius(params.OriginCFrame.Position, params.Range, boundingBoxParams)
        )
    end
end

local function getTargets(params: Parameters)
    local targetType = params.TargetType
    if targetType == "Unit" then
        return getUnits(params)
    end
    return getEnemies(params)
end

-- Return dict where Key = EnemyId:string, Value = CFrame
function HitboxFunctions.Circle(params: Parameters)
    local targetCFrame = params.TargetCFrame
    local hitboxSize = params.HitboxSize
    local gameId = params.GameID
    local targets, targetBounds = getTargets(params)

    createVisualizer(targetCFrame, Vector3.new(hitboxSize * 2, hitboxSize * 2, hitboxSize * 2), Enum.PartType.Ball)
    return getTargetsInRadius(targets, targetCFrame.Position, hitboxSize, boundingBoxParams, gameId, targetBounds)
end

function HitboxFunctions.Radial(params: Parameters)
    return HitboxFunctions.Circle(params)
end

function HitboxFunctions.Single(params: Parameters)
    local targetId = params.TargetID
    local enemyCFrame = Nodes.GET_ENEMY_CFRAME:InvokeSelf(targetId)
    return { [targetId] = enemyCFrame }
end

-- Return dict where Key = EnemyId:string, Value = CFrame
function HitboxFunctions.Full(params: Parameters)
    local originCFrame = params.OriginCFrame
    local range = params.Range
    local gameId = params.GameID
    local targets, targetBounds = getTargets(params)

    createVisualizer(originCFrame, Vector3.new(range * 2, range * 2, range * 2), Enum.PartType.Ball)
    return getTargetsInRadius(targets, originCFrame.Position, range, boundingBoxParams, gameId, targetBounds)
end

function HitboxFunctions.Global(params: Parameters)
    return getEnemies(params)
end

-- Return dict where Key = EnemyId:string, Value = CFrame
function HitboxFunctions.Line(params: Parameters)
    local originCFrame = params.OriginCFrame
    local targetCFrame = params.TargetCFrame
    local hitboxSize = params.HitboxSize
    local range = params.Range
    local gameId = params.GameID
    local targets, targetBounds = getTargets(params)

    local hitboxSize = Vector3.new(hitboxSize, 100, range)
    local hitboxOrigin = CFrame.lookAt(
        Vector3.new(originCFrame.Position.X, originCFrame.Position.Y, originCFrame.Position.Z),
        Vector3.new(targetCFrame.Position.X, originCFrame.Position.Y, targetCFrame.Position.Z)
    )
    hitboxOrigin *= CFrame.new(0, 0, -hitboxSize.Z / 2)
    return getTargetsInBox(targets, hitboxOrigin, hitboxSize, boundingBoxParams, gameId, targetBounds)
end

-- Return dict where Key = EnemyId:string, Value = CFrame
function HitboxFunctions.Cone(params: Parameters)
    local originCFrame = params.OriginCFrame
    local targetCFrame = params.TargetCFrame
    local hitboxSize = params.HitboxSize
    local range = params.Range
    local gameId = params.GameID
    local targets, targetBounds = getTargets(params)
    return getTargetsInCone(targets, originCFrame, targetCFrame, range, hitboxSize, gameId, targetBounds)
end

return HitboxFunctions
