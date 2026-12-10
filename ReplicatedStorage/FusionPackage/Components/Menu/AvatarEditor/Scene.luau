local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local Out = Fusion.Out
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Appearance = require(script.Parent.Appearance)
local AvatarAnchor = require(script.Parent.AvatarAnchor)
local CameraMath = require(script.Parent.CameraMath)
local EmotePreview = require(script.Parent.EmotePreview)
local MountPreview = require(script.Parent.MountPreview)
local PreviewActor = require(script.Parent.PreviewActor)
local createScenery = require(script.Parent.Scenery)
local stepEditModeAnimations = require(Package.Utils.EditModeAnimations)
local Components = {
    MouseCamera = require(Package.Components.Camera.MouseCamera),
    OverheadGui = require(Package.Components.HUD.PlayerOverhead.OverheadGui),
    SceneryLighting = require(script.Parent.SceneryLighting)
}

export type Properties = {
    Size: Fusion.UsedAs<UDim2>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    ZIndex: Fusion.UsedAs<number>?,
    Visible: Fusion.UsedAs<boolean>?,
    AvatarModel: Fusion.UsedAs<Model?>,
    Appearance: Fusion.UsedAs<{ [string]: any }?>,
    PreviewReady: Fusion.UsedAs<boolean>,
    SceneryModel: Fusion.UsedAs<Model?>?,
    Animation: Fusion.UsedAs<Animation?>?,
    Emote: Fusion.UsedAs<{ [string]: any }?>?,
    EmoteReplay: Fusion.UsedAs<number>?,
    Yaw: Fusion.Value<number>,
    Zoom: Fusion.Value<number>,
    Pitch: Fusion.Value<number>?,
    [any]: any
}

local FIT_DISTANCE = 9

local function prepareSource(source: Model, isCharacter: boolean?): Model?
    local clone = source:Clone()
    if not clone then
        return nil
    end

    -- Preview sources never run gameplay scripts or register their cloned tags.
    for _, descendant in clone:GetDescendants() do
        if
            descendant:IsA("LuaSourceContainer")
            or descendant:IsA("BillboardGui")
            or descendant:IsA("SurfaceGui")
            or descendant:IsA("ProximityPrompt")
            or descendant:IsA("ClickDetector")
        then
            descendant:Destroy()
        else
            for _, tag in descendant:GetTags() do
                descendant:RemoveTag(tag)
            end
            if descendant:IsA("BasePart") then
                descendant.CanCollide = false
                descendant.CanTouch = false
                descendant.CanQuery = false
            elseif descendant:IsA("Humanoid") then
                descendant.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                descendant.AutoRotate = false
            elseif descendant:IsA("Sound") then
                descendant:Stop()
            end
        end
    end
    for _, tag in clone:GetTags() do
        clone:RemoveTag(tag)
    end
    if isCharacter then
        Appearance.ClearEquipped(clone)
        AvatarAnchor.Normalize(clone)
        for _, part in clone:GetDescendants() do
            if part:IsA("BasePart") then
                part.Anchored = part == clone.PrimaryPart
            end
        end
    end

    return clone
end

local function getModelBounds(model: Model?, include: ((BasePart) -> boolean)?, restPose: boolean?): (Vector3, Vector3)
    if not model then
        return Vector3.new(-2, -3, -1), Vector3.new(2, 3, 1)
    end

    local minimum = Vector3.new(math.huge, math.huge, math.huge)
    local maximum = Vector3.new(-math.huge, -math.huge, -math.huge)
    local pivot = model:GetPivot()
    local frames = if restPose then AvatarAnchor.RestFrames(model) else {}
    local foundPart = false

    for _, part in model:GetDescendants() do
        if
            not part:IsA("BasePart")
            or part.Transparency >= 1
            or part:FindFirstAncestor("COSMETIC_VFX")
            or part:FindFirstAncestor("PreviewCosmeticAura")
            or (include and not include(part))
        then
            continue
        end

        local localCFrame = frames[part] or pivot:ToObjectSpace(part.CFrame)
        local halfSize = part.Size * 0.5
        for _, x in { -1, 1 } do
            for _, y in { -1, 1 } do
                for _, z in { -1, 1 } do
                    local corner = localCFrame * Vector3.new(halfSize.X * x, halfSize.Y * y, halfSize.Z * z)
                    minimum = minimum:Min(corner)
                    maximum = maximum:Max(corner)
                    foundPart = true
                end
            end
        end
    end

    if not foundPart then
        return Vector3.new(-2, -3, -1), Vector3.new(2, 3, 1)
    end
    return minimum, maximum
end

local function sizeAroundCenter(bounds, center: Vector3): Vector3
    local minimum = (bounds.Minimum - center):Abs()
    local maximum = (bounds.Minimum + bounds.Size - center):Abs()
    return minimum:Max(maximum) * 2
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Presentation states
    local component = scope:Value()
    local regionSize = scope:Value(Vector2.one)
    local regionPosition = scope:Value(Vector2.zero)
    local screenGui = scope:AncestorOfClass(component, "ScreenGui")
    local screenEnabled = scope:PropertyOf(screenGui, "Enabled")
    local isVisible = scope:Computed(function(use)
        return use(props.Visible) ~= false and use(screenEnabled) == true
    end)
    local pitch = props.Pitch or scope:Value(CameraMath.DefaultPitch)
    local camera = workspace.CurrentCamera
    local viewportSize = scope:PropertyOf(camera, "ViewportSize")
    local fieldOfView = scope:PropertyOf(camera, "FieldOfView")
    local scenerySource = scope:Computed(function(use, scope: typeof(scope))
        if not use(isVisible) then
            return nil
        end
        local supplied = use(props.SceneryModel)
        local scenery = if supplied then prepareSource(supplied) else createScenery()
        if scenery then
            table.insert(scope, scenery)
        end
        return scenery
    end)

    local cosmeticMount = scope:Computed(function(use)
        for _, entry in use(props.Appearance) or {} do
            if entry.Mount then
                return entry
            end
        end
        return nil
    end)
    local previewMount = scope:Computed(function(use)
        local entry = use(cosmeticMount)
        return if entry then entry.Mount else use(props.Mount)
    end)
    local regularMount = scope:Computed(function(use)
        return if use(cosmeticMount) then nil else use(props.Mount)
    end)
    local regularMountSource = MountPreview.Source(scope, regularMount)
    local mountSource = scope:Computed(function(use)
        local entry = use(cosmeticMount)
        return if entry then entry.Source else use(regularMountSource)
    end)
    local avatarSource = scope:Computed(function(use, scope: typeof(scope))
        if not use(isVisible) then
            return nil
        end
        local source = use(props.AvatarModel)
        local clone = source and prepareSource(source, true)
        if clone then
            table.insert(scope, clone)
        end
        return clone
    end)
    local renderedSource = scope:Value(nil)
    local actorState = scope:Value(nil)
    local bodyBounds = scope:Computed(function(use)
        local minimum, maximum = AvatarAnchor.BodyBounds(use(props.AvatarModel))
        return { Minimum = minimum, Size = maximum - minimum }
    end)
    -- Measure joint rest poses, including emotes, so load timing and the previous
    -- animation cannot change the framing when returning to the same selection.
    local sourceBounds = scope:Computed(function(use)
        local actor = use(actorState)
        local source = actor and actor.Model
        local minimum, maximum = getModelBounds(source, nil, true)
        return {
            Minimum = minimum,
            Size = maximum - minimum
        }
    end)
    local focusedBounds = scope:Computed(function(use)
        local slot = use(props.SelectedSlot)
        local actor = use(actorState)
        if not actor or not slot or (slot.AccessorySubType ~= "Hat" and slot.AssetType ~= "Title") then
            return nil
        end
        local model = actor.Model
        local head = model:FindFirstChild("Head")
        local accessory = model:FindFirstChild("Preview" .. slot.Id)
        if not head then
            return nil
        end
        local minimum, maximum = getModelBounds(model, function(part)
            return part == head or (accessory and part:IsDescendantOf(accessory)) == true
        end, true)
        return { Minimum = minimum, Size = maximum - minimum }
    end)
    -- Commit one complete framing target per selection. Loading a mount/emote must not
    -- first fit the bare avatar, then fit its props a second time.
    local framingRequest = scope:Computed(function(use)
        if use(props.PreviewReady) == false or use(regionSize).X < 2 then
            return nil
        end
        local source = use(avatarSource)
        local actor = use(actorState)
        if not actor or actor.Source ~= source then
            return nil
        end
        local bounds = use(sourceBounds)
        local emote = use(props.Emote)
        local body = use(bodyBounds)
        local center = Vector3.new(0, (body.Minimum + body.Size * 0.5).Y, 0)
        local rootHeight = -body.Minimum.Y
        local mount = source:FindFirstChild("PreviewMount")
        if mount then
            local minimum = getModelBounds(source, function(part)
                return part:IsDescendantOf(mount)
            end, true)
            rootHeight = math.max(rootHeight, -minimum.Y)
            center = Vector3.new(0, (bounds.Minimum + bounds.Size * 0.5).Y, 0)
        end
        -- Fit around the body axis instead of translating an asymmetric cosmetic or an
        -- emote partner onto it. Rotation keeps the same center and distance.
        local dimensions = sizeAroundCenter(bounds, center)
        local slot = use(props.SelectedSlot)
        local isHat = slot and slot.AccessorySubType == "Hat"
        local isTitle = slot and slot.AssetType == "Title"
        if isHat or isTitle then
            local focused = use(focusedBounds)
            if not focused then
                return nil
            end
            center = Vector3.new(0, (focused.Minimum + focused.Size * 0.5).Y, 0)
            dimensions = sizeAroundCenter(focused, center)
            dimensions = dimensions:Max(Vector3.new(3.5, 4, 3))
            -- Reserve space above the head for the native title/name display.
            center += Vector3.new(0, if isTitle then 0.8 else 0.2, 0)
        end
        local size = use(regionSize)
        local viewport = use(viewportSize) or Vector2.one
        local fov = use(fieldOfView) or 70
        local fit
        if use(previewMount) or EmotePreview.Supports(emote) then
            fit = CameraMath.FitOrbitScale(dimensions, size, viewport.Y, fov, FIT_DISTANCE)
        else
            fit = CameraMath.FitScale(dimensions.X, dimensions.Y, size.X, size.Y, viewport.Y, fov, FIT_DISTANCE) * 0.86
        end
        return {
            Distance = FIT_DISTANCE / fit,
            Focus = center,
            RootHeight = rootHeight
        }
    end)
    local framing = scope:Value({ Distance = 12, Focus = Vector3.zero, RootHeight = 3 })
    local pendingFrame
    scope:Observer(framingRequest):onBind(function()
        if pendingFrame then
            task.cancel(pendingFrame)
            pendingFrame = nil
        end
        local request = peek(framingRequest)
        if request then
            pendingFrame = task.delay(0.08, function()
                pendingFrame = nil
                framing:set(request)
            end)
        end
    end)
    table.insert(scope, function()
        if pendingFrame then
            task.cancel(pendingFrame)
        end
    end)
    local baseDistance = scope:Spring(scope:KeyOf(framing, "Distance"), 10, 1)
    local focus = scope:Spring(scope:KeyOf(framing, "Focus"), 10, 1)
    local rootHeight = scope:Spring(scope:KeyOf(framing, "RootHeight"), 10, 1)
    local smoothZoom = scope:Spring(props.Zoom, 16, 1)
    local distance = scope:Computed(function(use)
        return CameraMath.ZoomDistance(use(baseDistance), use(smoothZoom))
    end)
    local targetYaw = scope:Computed(function(use)
        use(actorState)
        local source = use(avatarSource)
        return use(props.Yaw) + (if source then source:GetAttribute("PreviewYaw") or 0 else 0)
    end)
    local unwrappedYaw = scope:Value(0)
    scope:Observer(targetYaw):onBind(function()
        local current = peek(unwrappedYaw)
        unwrappedYaw:set(current + CameraMath.WrapYaw(peek(targetYaw) - current))
    end)
    local smoothYaw = scope:Spring(unwrappedYaw, 12, 1)
    local smoothPitch = scope:Spring(pitch, 12, 1)
    local groundPosition = scope:Computed(function(use)
        local scenery = use(scenerySource)
        return if scenery then scenery:GetAttribute("PreviewGroundPosition") or Vector3.zero else Vector3.zero
    end)
    local sceneOffsets = scope:Computed(function(use)
        local sceneryOffset, avatarOffset =
            CameraMath.SceneOffsets(use(focus), use(rootHeight), use(groundPosition), use(smoothPitch), use(smoothYaw))
        return { Scenery = sceneryOffset, Avatar = avatarOffset }
    end)

    -- Pointer capture stays stable as camera values change.
    local mousePosition: Vector2? = nil
    local mouseCaptureConnection: RBXScriptConnection? = nil
    local touches: { [InputObject]: Vector2 } = {}
    local touchOrder: { InputObject } = {}
    local pinchSpan: number? = nil

    -- Input callbacks
    local function releaseMouse()
        mousePosition = nil
        if mouseCaptureConnection then
            mouseCaptureConnection:Disconnect()
            mouseCaptureConnection = nil
        end
    end

    local function resetInput()
        releaseMouse()
        pinchSpan = nil
        table.clear(touches)
        table.clear(touchOrder)
    end

    local function rotateBy(delta: Vector2)
        if delta.Magnitude == 0 then
            return
        end
        local size = peek(regionSize)
        props.Yaw:set(CameraMath.DragYaw(peek(props.Yaw), delta.X, size.X))
        pitch:set(CameraMath.DragPitch(peek(pitch), delta.Y, size.Y))
    end

    local function updateMouse(position: Vector2?)
        if not mousePosition or not peek(isVisible) then
            return
        end
        -- InputObject positions account for the GUI inset; polling must match them.
        if not position then
            local inset = GuiService:GetGuiInset()
            position = UserInputService:GetMouseLocation() - inset
        end
        rotateBy(position - mousePosition)
        mousePosition = position
    end

    local function captureMouse(position: Vector2)
        releaseMouse()
        mousePosition = position
        mouseCaptureConnection = RunService.RenderStepped:Connect(function()
            if not peek(isVisible) then
                releaseMouse()
                return
            end
            updateMouse()
            if not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
                releaseMouse()
            end
        end)
    end

    local function refreshPinchSpan()
        if #touchOrder == 2 then
            pinchSpan = (touches[touchOrder[1]] - touches[touchOrder[2]]).Magnitude
        else
            pinchSpan = nil
        end
    end

    local function inputBegan(input: InputObject)
        if not peek(isVisible) then
            return
        end
        local position = Vector2.new(input.Position.X, input.Position.Y)
        if input.UserInputType == Enum.UserInputType.MouseButton1 and #touchOrder == 0 then
            captureMouse(position)
        elseif input.UserInputType == Enum.UserInputType.Touch and #touchOrder < 2 and not touches[input] then
            touches[input] = position
            table.insert(touchOrder, input)
            releaseMouse()
            refreshPinchSpan()
        end
    end

    local function inputChanged(input: InputObject)
        if not peek(isVisible) then
            return
        end
        local position = Vector2.new(input.Position.X, input.Position.Y)
        if input.UserInputType == Enum.UserInputType.MouseMovement and mousePosition then
            updateMouse(position)
        elseif input.UserInputType == Enum.UserInputType.Touch and touches[input] then
            local previousPosition = touches[input]
            touches[input] = position
            if #touchOrder == 2 then
                local previousSpan = pinchSpan
                refreshPinchSpan()
                if previousSpan and pinchSpan then
                    props.Zoom:set(CameraMath.PinchZoom(peek(props.Zoom), previousSpan, pinchSpan))
                end
            else
                rotateBy(position - previousPosition)
            end
        end
    end

    local function inputEnded(input: InputObject)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            -- A quick press and release may happen before the first render step.
            if input.UserInputState ~= Enum.UserInputState.Cancel then
                updateMouse(Vector2.new(input.Position.X, input.Position.Y))
            end
            releaseMouse()
        elseif touches[input] then
            if input.UserInputState ~= Enum.UserInputState.Cancel then
                inputChanged(input)
            end
            touches[input] = nil
            local index = table.find(touchOrder, input)
            if index then
                table.remove(touchOrder, index)
            end
            refreshPinchSpan()
        end
    end

    local function scrollZoom(input: InputObject)
        if input.UserInputType == Enum.UserInputType.MouseWheel and peek(isVisible) then
            props.Zoom:set(CameraMath.ClampZoom(peek(props.Zoom) + input.Position.Z * 0.1))
        end
    end

    table.insert(scope, UserInputService.InputChanged:Connect(inputChanged))
    table.insert(scope, UserInputService.InputEnded:Connect(inputEnded))
    table.insert(scope, UserInputService.WindowFocusReleased:Connect(resetInput))
    scope:Observer(isVisible):onChange(resetInput)
    table.insert(scope, resetInput)

    -- World presentation is scoped to visibility, including the background and lights.
    local function mountOverhead(modelScope: Fusion.Scope, model: Model)
        local modelScope = innerScope(modelScope, Fusion, State, Components)
        local source = peek(avatarSource)
        local rendered = { Source = source, Model = model }
        renderedSource:set(rendered)
        table.insert(modelScope, function()
            if peek(renderedSource) == rendered then
                renderedSource:set(nil)
            end
        end)
        stepEditModeAnimations(modelScope, model)
        local head = model:FindFirstChild("Head", true)
        if not head or not head:IsA("BasePart") then
            return
        end

        local overhead = modelScope:OverheadGui({
            Name = "PreviewOverhead",
            Parent = component,
            AnchorPoint = Vector2.new(0.5, 1),
            Player = props.PreviewPlayer,
            Username = props.Username,
            DisplayName = props.PlayerName,
            OverheadData = props.OverheadData,
            Detailed = true,
            ZIndex = 10,
            UIScale = modelScope:New "UIScale" {
                Scale = 0.85
            }
        })

        -- Project the same head offset as PlayerOverhead into GUI coordinates.
        table.insert(
            modelScope,
            RunService.RenderStepped:Connect(function()
                local frame = peek(component)
                local currentCamera = workspace.CurrentCamera
                if not frame or not currentCamera then
                    return
                end
                local point, onScreen = currentCamera:WorldToScreenPoint(
                    head.Position + currentCamera.CFrame.UpVector * (1.3 * model:GetScale())
                )
                local scale = math.max(peek(props.DesignScale) or 1, 0.001)
                overhead.Position = UDim2.fromOffset(
                    (point.X - frame.AbsolutePosition.X) / scale,
                    (point.Y - frame.AbsolutePosition.Y) / scale
                )
                overhead.Visible = onScreen and peek(isVisible) and model.Parent ~= nil
            end)
        )
    end

    local presentation = scope:Computed(function(use, scope: typeof(scope))
        if not use(isVisible) then
            return nil
        end

        -- The scenery stays fixed. Fit, pitch, and zoom all move the camera; the avatar
        -- only turns around its body anchor or rises onto its mount.
        local referenceCamera = CFrame.new(camera.CFrame.Position + Vector3.new(0, 10000, 0))
        local sceneryCFrame = referenceCamera
        local cameraCFrame = scope:Computed(function(use)
            local point = use(regionPosition) + use(regionSize) * Vector2.new(0.5, 0.52)
            local inset = GuiService:GetGuiInset()
            local ray = CameraMath.StageCFrame(
                CFrame.identity,
                point + inset,
                use(viewportSize),
                use(fieldOfView),
                use(distance)
            )
            return sceneryCFrame * use(sceneOffsets).Scenery:Inverse() * ray:Inverse()
        end)
        local avatarCFrame = scope:Computed(function(use)
            local origin = use(groundPosition) + Vector3.new(0, use(rootHeight), 0)
            return sceneryCFrame
                * CFrame.new(origin)
                * CFrame.Angles(0, math.rad(CameraMath.WrapYaw(use(smoothYaw))), 0)
        end)
        scope:MouseCamera(cameraCFrame)

        local scenery = use(scenerySource)
        if scenery then
            -- Static scenery needs one clone and one placement, preserving map shadows.
            scenery:PivotTo(sceneryCFrame)
            scenery.Parent = camera
            scope:SceneryLighting(scenery:FindFirstChild("LightingPreset"))
            table.insert(scope, function()
                if scenery.Parent == camera then
                    scenery.Parent = nil
                end
            end)
        end
        local avatarPresentation = scope:Computed(function(use, scope: typeof(scope))
            local model = use(avatarSource)
            if not model then
                return
            end
            model:PivotTo(peek(avatarCFrame))
            model.Parent = camera
            mountOverhead(scope, model)
            scope:Observer(avatarCFrame):onChange(function()
                model:PivotTo(peek(avatarCFrame))
            end)
            PreviewActor(scope, {
                Model = model,
                Appearance = props.Appearance,
                Ready = props.PreviewReady,
                Animation = props.Animation,
                Mount = previewMount,
                MountSource = mountSource,
                Emote = props.Emote,
                EmoteAssets = props.EmoteAssets,
                EmoteReplay = props.EmoteReplay,
                EmoteExtraData = props.EmoteExtraData,
                GuiParent = peek(component),
                GuiScale = function()
                    return peek(props.DesignScale) or 1
                end,
                OnChanged = function(state)
                    actorState:set(state)
                end
            })
            table.insert(scope, function()
                actorState:set(nil)
            end)
        end)
        scope:Observer(avatarPresentation):onBind(function() end)

        scope:New "Attachment" {
            Name = "AvatarEditorLight",
            CFrame = scope:Computed(function(use)
                return use(avatarCFrame) * CFrame.new(0, 4, -5)
            end),
            Parent = workspace.Terrain,

            [Children] = scope:New "PointLight" {
                Color = Color3.fromRGB(222, 238, 255),
                Brightness = 0.5,
                Range = 10
            }
        }
    end)
    scope:Observer(presentation):onBind(function() end)

    return component:set(scope:New "Frame" {
        Name = "AvatarScene",
        Size = props.Size or UDim2.fromScale(1, 1),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,
        ZIndex = props.ZIndex,
        BackgroundTransparency = 1,

        [Out("AbsoluteSize")] = regionSize,
        [Out("AbsolutePosition")] = regionPosition,

        [Children] = {
            props[Children],
            scope:New "TextButton" {
                Name = "OrbitInput",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Selectable = false,
                Active = true,
                ZIndex = 0,

                [OnEvent("InputBegan")] = inputBegan,
                [OnEvent("InputChanged")] = scrollZoom
            }
        }
    })
end
