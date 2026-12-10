local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Nodes = require(ReplicatedStorage.Nodes)

local UnitProcessor = require(Package.Components.Processors.Asset.Unit)
local UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats)
local Components = {
    HotbarState = require(Package.Components.Processors.Hotbar),
    SettingProcessor = require(Package.Components.Processors.Setting),
    GameUnitProcessor = require(Package.Components.Processors.GameUnit),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    UnitStatsProcessor = require(Package.Components.Processors.Asset.UnitStats),
    PlacementRangeIndicator = require(Package.Components.Game.RangeIndicator.Placement),
    PlacementHitboxIndicator = require(Package.Components.Game.HitboxIndicator.Placement)
}

type UnitStates = UnitProcessor.State & UnitStatsProcessor.State
type Properties = {
    Text: Fusion.UsedAs<string>?,
    Asset: Fusion.UsedAs<string>?,
    Data: Fusion.UsedAs<Types.UnitData>?,
    UnitStates: UnitStates?,
    RestrictRange: Fusion.UsedAs<boolean>?,
    -- The unit whose range RestrictRange keeps the placement within, when it isn't the
    -- one being placed
    RangeUnitStates: UnitStates?,
    IndicatorColor: Fusion.UsedAs<Color3>?,
    IsQuickPlacementAllowed: Fusion.UsedAs<boolean>?,

    OnPlace: (cframe: CFrame, isQuickPlacing: boolean) -> (),
    OnPlacePhantom: ((cframe: CFrame, isQuickPlacing: boolean) -> ())?,
    OnPlaceBlocked: (() -> ())?,
    OnCancel: () -> (),
    [any]: any
}
local DefaultProperties: Properties = {
    IsQuickPlacementAllowed = true
}

local localPlayer = Players.LocalPlayer
local mouse = localPlayer:GetMouse()
local camera = workspace.CurrentCamera
local offset = CFrame.identity
local activePlacementStates = {}
local fallAnimation = Instance.new("Animation")
fallAnimation.AnimationId = "rbxassetid://94105938872981"

local function playPlacementAnimation(model: Model, fallbackAnimation: Animation)
    local unitAnimationRigs = {}
    for _, descendant in model:GetDescendants() do
        if descendant:IsA("Model") and descendant:HasTag("UnitAnimationRig") then
            table.insert(unitAnimationRigs, descendant)
        end
    end

    if #unitAnimationRigs <= 0 then
        local animationDirectory = model:FindFirstChild("Animations")
        local placementAnimation = animationDirectory and animationDirectory:FindFirstChild("Placement")
            or fallbackAnimation
        return Actions.PlayAnimation(model, placementAnimation, Enum.AnimationPriority.Action3, true)
    end

    local tracks = {}
    for _, rig in unitAnimationRigs do
        local animationDirectory = rig:FindFirstChild("Animations")
        local animation = animationDirectory
                and (animationDirectory:FindFirstChild("Placement") or animationDirectory:FindFirstChild("Idle"))
            or fallbackAnimation
        local track = Actions.PlayAnimation(rig, animation, Enum.AnimationPriority.Action3, true)
        if track then
            table.insert(tracks, track)
        end
    end
    return tracks
end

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

local function ConvertFolderToModel(folder: Folder): Model
    local model = Instance.new("Model")
    model.Name = folder.Name

    for attributeName, attributeValue in folder:GetAttributes() do
        model:SetAttribute(attributeName, attributeValue)
    end
    for _, tag in CollectionService:GetTags(folder) do
        model:AddTag(tag)
    end

    local folderParent = folder.Parent
    for _, child in folder:GetChildren() do
        child.Parent = model
    end

    model.Parent = folderParent
    folder:Destroy()
    return model
end

local function AddPathHighlight(scope: Fusion.Scope, pathInstance: Instance, color: Color3)
    local pathParent = pathInstance.Parent
    if not pathParent then
        return
    end

    local childCount = #pathParent:GetChildren()
    local highlightTarget: Instance
    if childCount < 15 then
        highlightTarget = pathInstance
    elseif pathParent:IsA("Folder") then
        highlightTarget = ConvertFolderToModel(pathParent)
    elseif pathParent:IsA("Model") then
        highlightTarget = pathParent
    else
        return
    end

    if highlightTarget:FindFirstChild("PathHighlightInstance") then
        return
    end

    local pathHighlight = Instance.new("Highlight")
    pathHighlight.Name = "PathHighlightInstance"
    pathHighlight.FillColor = color
    pathHighlight.FillTransparency = 0.85
    pathHighlight.OutlineColor = color
    pathHighlight.OutlineTransparency = 0.65
    pathHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
    pathHighlight.Parent = highlightTarget

    table.insert(scope, function()
        if not highlightTarget.Parent then
            return
        end

        local existingHighlight = highlightTarget:FindFirstChild("PathHighlightInstance")
        if existingHighlight then
            existingHighlight:Destroy()
        end
    end)
end

local function AddGroundHighlight(scope: Fusion.Scope, placementInstance: Instance, color: Color3)
    local groundModel = placementInstance
    while groundModel and groundModel.Name ~= "Ground" do
        groundModel = groundModel.Parent
    end
    if not groundModel then
        return
    end

    if groundModel:IsA("Folder") then
        groundModel = ConvertFolderToModel(groundModel)
    elseif not groundModel:IsA("Model") then
        return
    end

    if groundModel:FindFirstChild("GroundPlacementHighlightInstance") then
        return
    end

    local groundHighlight = Instance.new("Highlight")
    groundHighlight.Name = "GroundPlacementHighlightInstance"
    groundHighlight.FillColor = color
    groundHighlight.FillTransparency = 0.85
    groundHighlight.OutlineColor = color
    groundHighlight.OutlineTransparency = 0.65
    groundHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
    groundHighlight.Parent = groundModel

    table.insert(scope, function()
        if not groundModel.Parent then
            return
        end

        local existingHighlight = groundModel:FindFirstChild("GroundPlacementHighlightInstance")
        if existingHighlight then
            existingHighlight:Destroy()
        end
    end)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local placementScope = scope

    -- States
    local isPlacementAllowed = scope:Value(false)
    local isQuickPlacing = Actions.GetInputState("QuickPlacement")
    local unitStates = props.UnitStates or Utils.merge(scope:UnitProcessor(props), scope:UnitStatsProcessor(props))
    local isUnplaceable = scope:KeyOf(unitStates.UpgradeStats, "Unplaceable")
    local indicatorColor = scope:Computed(function(use)
        local overrideColor = use(props.IndicatorColor)
        if overrideColor then
            return overrideColor
        end
        return if use(isPlacementAllowed) then Colors.White else Colors.PlacementRed
    end)

    -- // Model Setup
    local placementModel = scope:Computed(function(use, scope: typeof(scope))
        local unitModel = use(unitStates.Model)
        if not unitModel then
            return
        end

        -- A placed unit (relocating) shows its current transformation; hotbar units have
        -- none
        local modelAsset = use(unitStates.TransformedAsset) or use(unitStates.Asset)
        local newModel: Model = Actions.BuildUnitClient(modelAsset, {
            Shiny = use(unitStates.Shiny),
            Trait = use(unitStates.Trait),
            Skin = use(unitStates.Skin),
            Accessory = use(unitStates.Accessory)
        })
        table.insert(scope, newModel)
        stepEditModeAnimations(scope, newModel)

        for _, basePart in newModel:QueryDescendants("BasePart") do
            basePart.CanQuery = false
        end

        newModel.PrimaryPart.Anchored = true
        newModel.Parent = camera

        playPlacementAnimation(newModel, fallAnimation)

        -- Highlight
        local highlightColor = indicatorColor
        scope:New "Highlight" {
            FillColor = highlightColor,
            FillTransparency = 0.5,
            OutlineColor = highlightColor,
            OutlineTransparency = 0,
            DepthMode = Enum.HighlightDepthMode.Occluded,
            Parent = newModel
        }
        return newModel
    end)
    local boundingBox = scope:Computed(function(use, scope: typeof(scope))
        local placementModel = use(placementModel)
        local unitName = use(unitStates.Asset)

        if not unitName or not placementModel then
            return
        end

        local boundingBox = Actions.GetUnitBoundingBox(unitName)
        if boundingBox then
            scope:Hydrate(boundingBox) {
                Parent = placementModel
            }
            scope:New "Weld" {
                Part0 = boundingBox,
                Part1 = placementModel.PrimaryPart,
                Parent = boundingBox
            }
        end

        Actions.SetCollisionGroup(placementModel, "Unit")
        return boundingBox
    end)

    -- // Display Bounding Boxes
    local displayPlacementHitboxes = scope:SettingProcessor("DisplayPlacementHitboxes")
    local placementHitboxes = scope:Computed(function(use, scope: typeof(scope))
        local isDisplayingPlacementHitboxes = use(displayPlacementHitboxes.Value)

        use(boundingBox)

        if not isDisplayingPlacementHitboxes then
            return
        end

        for _, hitbox: Part in CollectionService:GetTagged("UnitBoundingBox") do
            hitbox.Transparency = 0.8
            hitbox.Material = Enum.Material.Neon
            hitbox.Color = Color3.new(1, 0, 0.0156863)

            table.insert(scope, function()
                hitbox.Transparency = 1
                hitbox.Material = Enum.Material.SmoothPlastic
                hitbox.Color = Color3.new(1, 1, 1)
            end)
        end
    end)

    -- // Highlights
    local placementInstances = CollectionService:GetTagged("GroundPlacement")
    local pathInstances = CollectionService:GetTagged("Path")

    if RunService:IsRunning() then
        for _, instance in placementInstances do
            AddGroundHighlight(scope, instance, Colors.IndicatorBlue)
        end
        for _, instance in pathInstances do
            AddPathHighlight(scope, instance, Colors.PlacementRed)
        end
    end

    -- // Raycast + Positioning
    local modelSize = scope:PropertyOf(boundingBox, "Size")
    local halfHeight = scope:Computed(function(use, scope: typeof(scope))
        local modelSize = use(modelSize) or Vector3.new(2, 3, 1)
        return modelSize.Y / 2
    end)

    local isIndicatorVisible = scope:Value(false)
    local bindId = HttpService:GenerateGUID()
    local isInputAllowed = true

    local ingnoreList = Actions.GetRaycastIgnoreList()
    local targetCFrame = peek(unitStates.CFrame) or CFrame.identity
    local rayParams = RaycastParams.new()
    rayParams.IncludeInstances = nil

    -- The placement-allowed check (blockcast + collision test against every placed unit)
    -- is only re-run when the preview actually moved, with a 10 Hz fallback so changes
    -- under a stationary cursor (e.g. another player placing a unit) are still picked up.
    local ALLOWED_CHECK_INTERVAL = 0.1
    local lastCheckedCFrame: CFrame? = nil
    local lastAllowedCheck = 0

    RunService:BindToRenderStep(bindId, Enum.RenderPriority.Camera.Value + 50, function()
        local unitName = peek(unitStates.Asset)
        local placementModel = peek(placementModel)
        local halfHeight = peek(halfHeight) or 0
        if not placementModel then
            return
        end

        if isInputAllowed then
            rayParams.ExcludeInstances = { placementModel, ingnoreList }

            local rayResult = mouseRaycast(rayParams)
            if rayResult then
                -- Restrict range to unit's range
                local isRangeRestricted = peek(props.RestrictRange)
                local targetPosition = rayResult.Position

                if isRangeRestricted then
                    targetPosition = restrictRange(props.RangeUnitStates or unitStates, targetPosition, rayParams)
                end

                targetCFrame = CFrame.new(targetPosition) * CFrame.new(0, halfHeight, 0)
            end
        end

        local primaryPart = placementModel.PrimaryPart or placementModel:FindFirstChildWhichIsA("BasePart")
        primaryPart.CFrame = targetCFrame * offset

        local now = os.clock()
        if targetCFrame ~= lastCheckedCFrame or now - lastAllowedCheck >= ALLOWED_CHECK_INTERVAL then
            lastCheckedCFrame = targetCFrame
            lastAllowedCheck = now
            isPlacementAllowed:set(not peek(isUnplaceable) and Actions.IsPlacementAllowed(unitName, targetCFrame))
        end

        -- Only create indicator after first RenderStepped, or else Spring position will
        -- animate from world origin
        if not peek(isIndicatorVisible) then
            isIndicatorVisible:set(true)
        end
    end)
    table.insert(scope, function()
        RunService:UnbindFromRenderStep(bindId)
    end)

    -- // Range + Hitbox Indicators
    local hotbarStates = scope:HotbarState()
    local isMaxRangeShown = scope:SettingProcessor("PlacementMaxRange")
    local isHitboxIndicatorHidden = hotbarStates.HideHitboxIndicator
    local isRangeIndicatorHidden = hotbarStates.HideRangeIndicator

    local indicators = scope:Computed(function(use, scope: typeof(scope))
        if not use(isIndicatorVisible) then
            return
        end

        if not use(isRangeIndicatorHidden) then
            scope:PlacementRangeIndicator({
                UnitStates = unitStates,
                Color = scope:Computed(function(use)
                    return use(props.IndicatorColor) or (not use(isPlacementAllowed) and Colors.PlacementRed or nil)
                end),
                Parent = placementModel
            })
            if use(isMaxRangeShown.Value) then
                local maxStates = scope:UnitStatsProcessor({
                    Asset = unitStates.Asset,
                    Data = unitStates.Data,
                    Upgrade = unitStates.MaxUpgrade
                })

                scope:PlacementRangeIndicator({
                    UnitStates = maxStates,
                    Color = Colors.DarkGray,
                    Parent = placementModel
                })
            end
        end
        if not use(isHitboxIndicatorHidden) then
            scope:PlacementHitboxIndicator({
                UnitStates = unitStates,
                Color = scope:Computed(function(use)
                    return use(props.IndicatorColor) or (not use(isPlacementAllowed) and Colors.PlacementRed or nil)
                end),
                Parent = placementModel
            })
        end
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
        -- table.insert(scope, function() camera.CameraType = oldCameraType isInputAllowed =
        -- true end)

        table.insert(scope, function()
            if camera.CameraType == Enum.CameraType.Scriptable and not Nodes.EXPEDITION_CAMERA_ENABLED:Get() then
                camera.CameraType = oldCameraType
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

    -- Quick Placement
    scope:BindInput("QuickPlacement", function(isPressed: boolean)
        isQuickPlacing = isPressed
    end)

    -- // External States
    local placementState = scope:GetState("PlacementState")
    local currentPlacementState = {
        Text = props.Text,
        UnitStates = unitStates,
        IsPhantomAllowed = props.OnPlacePhantom ~= nil,
        IsPlacementAllowed = isPlacementAllowed,
        IsQuickPlacementAllowed = props.IsQuickPlacementAllowed
    }
    table.insert(activePlacementStates, currentPlacementState)
    placementState:set(currentPlacementState)

    table.insert(scope, function()
        local index = table.find(activePlacementStates, currentPlacementState)
        if index then
            table.remove(activePlacementStates, index)
        end
        if peek(placementState) == currentPlacementState then
            placementState:set(activePlacementStates[#activePlacementStates])
        end
    end)

    -- Force compute values
    scope:Observer(indicators):onChange(function() end)
    scope:Observer(mobileControls):onChange(function() end)
    scope:Observer(placementHitboxes):onChange(function() end)

    -- Controls

    local hasResolved = false

    scope:BindInputBegan("PlaceGameUnit", function()
        hasResolved = false
    end)

    scope:BindInputEnded("PlaceGameUnit", function()
        if hasResolved then
            return
        end

        hasResolved = true

        if targetCFrame then
            if not peek(isPlacementAllowed) then
                if props.OnPlaceBlocked then
                    props.OnPlaceBlocked()
                else
                    local notification = if peek(isUnplaceable)
                        then "This unit cannot be placed!"
                        else "You cannot place a unit there!"
                    Actions.SendNotification(notification, "Warning")
                end
                return
            end

            props.OnPlace(targetCFrame * offset, isQuickPlacing)
        else
            props.OnCancel()
        end
    end)
    scope:BindInputBegan("RotateUnit", function()
        offset = offset * CFrame.Angles(0, math.rad(90), 0)
    end)
    scope:BindInputEnded("CancelUnitPlacement", function()
        props.OnCancel()
        placementScope:doCleanup()
    end)
    if props.OnPlacePhantom then
        scope:BindInputEnded("PlaceGamePhantom", function()
            if not peek(isPlacementAllowed) then
                local notification = if peek(isUnplaceable)
                    then "This unit cannot be placed!"
                    else "You cannot place a unit there!"
                Actions.SendNotification(notification, "Warning")
                return
            end
            props.OnPlacePhantom(targetCFrame * offset, isQuickPlacing)
        end)
    end

    return placementModel
end
