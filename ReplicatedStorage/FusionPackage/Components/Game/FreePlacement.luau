local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Nodes = require(ReplicatedStorage.Nodes)

local Actions = require(Package.Actions)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    HotbarState = require(Package.Components.Processors.Hotbar),
    SettingProcessor = require(Package.Components.Processors.Setting),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    PlacementRangeIndicator = require(Package.Components.Game.RangeIndicator.Placement),
    PlacementHitboxIndicator = require(Package.Components.Game.HitboxIndicator.Placement),
    CircleHitbox = require(Package.Components.Game.HitboxIndicator.Circle.Hitbox)
}

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State
type Properties = {
    Text: Fusion.UsedAs<string>?,
    HitboxSize: Fusion.UsedAs<number>?,
    Asset: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<Types.UnitData>?,
    UnitStates: UnitStates?,
    RestrictRange: Fusion.UsedAs<boolean>?,

    OnPlace: (cframe: CFrame) -> (),
    OnPlacePhantom: ((cframe: CFrame) -> ())?,
    OnCancel: () -> (),
    [any]: any
}

local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()
local camera = workspace.CurrentCamera
local offset = CFrame.identity

local function mouseRaycast(rayParams: RaycastParams)
    local unitRay = mouse.UnitRay
    local rayOrigin = unitRay.Origin
    local rayDirection = unitRay.Direction * 10_000
    local rayResult = workspace:Raycast(rayOrigin, rayDirection, rayParams)
    return rayResult
end

local function restrictRange(unitStates: UnitStates, targetPosition: Vector3, rayParams: RaycastParams): Vector3?
    local cframe: CFrame? = peek(unitStates.CFrame)
    if cframe then
        local range = peek(unitStates.Range) or 1
        local unitPosition = cframe.Position

        local targetXY = Vector3.new(targetPosition.X, 0, targetPosition.Z)
        local unitXY = Vector3.new(unitPosition.X, 0, unitPosition.Z)
        local delta = targetXY - unitXY
        local distance = delta.Magnitude

        if distance > range then
            local clamped = unitPosition + delta.Unit * range

            local rayOrigin = clamped + Vector3.new(0, 100, 0)
            local rayDirection = Vector3.new(0, -1000, 0)
            local rayResult = workspace:Raycast(rayOrigin, rayDirection, rayParams)

            if rayResult then
                return rayResult.Position
            end
            return unitPosition
        end
    end
    return targetPosition
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local isPlacementAllowed = scope:Value(false)
    local unitStates = props.UnitStates or Utils.merge(scope:UnitProcessor(props), scope:UnitStatsProcessor(props))
    local _gameMapStates = scope:GameMapProcessor({})

    -- // Model Setup
    local hitbox = scope:CircleHitbox({
        Size = props.HitboxSize or 2,
        Anchored = true,
        Parent = camera
    })

    -- // Raycast + Positioning
    local modelSize = scope:PropertyOf(hitbox, "Size")
    local halfHeight = scope:Computed(function(use, scope: typeof(scope))
        local modelSize = use(modelSize) or Vector3.zero
        return modelSize.Y / 2
    end)

    local bindId = HttpService:GenerateGUID()
    local isInputAllowed = true
    local placementCFrame

    local rayParams = RaycastParams.new()
    rayParams.IncludeInstances = nil
    local ingnoreList = Actions.GetRaycastIgnoreList()

    RunService:BindToRenderStep(bindId, Enum.RenderPriority.Camera.Value + 50, function()
        local _unitName = peek(unitStates.Asset)
        local hitbox = peek(hitbox)
        local halfHeight = peek(halfHeight) or 0
        if not hitbox then
            return
        end

        if isInputAllowed then
            rayParams.ExcludeInstances = { hitbox, ingnoreList }

            local rayResult = mouseRaycast(rayParams)

            if rayResult then
                -- Restrict range to unit's range
                local isRangeRestricted = peek(props.RestrictRange)
                local targetPosition = rayResult.Position

                if isRangeRestricted then
                    targetPosition = restrictRange(unitStates, targetPosition, rayParams)
                end

                placementCFrame = CFrame.new(targetPosition) * CFrame.new(0, halfHeight, 0) * offset
            end
        end

        if placementCFrame then
            hitbox.CFrame = placementCFrame
        end
        isPlacementAllowed:set(placementCFrame ~= nil)
    end)
    table.insert(scope, function()
        RunService:UnbindFromRenderStep(bindId)
    end)

    -- // Mobile Controls
    local preferredInput = scope:PreferredInput()
    local isTouchInput = scope:IsEqual(preferredInput, Enum.PreferredInput.Touch)

    local mobileControls = scope:Computed(function(use, scope: typeof(scope))
        if not use(isTouchInput) then
            return
        end

        -- Lock camera and movement
        local oldCameraType = camera.CameraType
        camera.CameraType = Enum.CameraType.Scriptable

        table.insert(scope, Actions.ToggleControls(false))
        table.insert(scope, function()
            if not Nodes.EXPEDITION_CAMERA_ENABLED:Get() then
                camera.CameraType = Enum.CameraType.Custom
            end
            isInputAllowed = true
        end)

        -- Only allow placement movement while tapping
        table.insert(
            scope,
            UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
                if gameProcessedEvent or input.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end

                isInputAllowed = true
            end)
        )
        table.insert(
            scope,
            UserInputService.InputEnded:Connect(function(input: InputObject, gameProcessedEvent: boolean)
                if input.UserInputType ~= Enum.UserInputType.Touch then
                    return
                end

                isInputAllowed = false
            end)
        )
    end)

    -- // External States
    local placementState = scope:GetState("PlacementState")
    placementState:set({
        Text = props.Text,
        UnitStates = unitStates,
        IsPhantomAllowed = props.OnPlacePhantom ~= nil
    })
    table.insert(scope, function()
        placementState:set(nil)
    end)

    -- Force compute values
    scope:Observer(mobileControls):onChange(function() end)

    -- Controls
    scope:BindInputEnded("PlaceGameUnit", function()
        if placementCFrame then
            props.OnPlace(placementCFrame * offset)
        else
            props.OnCancel()
        end
    end)
    scope:BindInputBegan("RotateUnit", function()
        offset = offset * CFrame.Angles(0, math.rad(90), 0)
    end)
    scope:BindInputEnded("CancelUnitPlacement", function()
        props.OnCancel()
    end)

    return hitbox
end
