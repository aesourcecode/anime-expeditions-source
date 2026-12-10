local CoreGui = game:GetService("CoreGui")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local SurfaceBillboardInput = require(Package.Shared.SurfaceBillboardInput)
local TooltipObjects = require(Package.Shared.TooltipState)
local TooltipPositions = require(Package.Shared.TooltipPositionState)

local STATIC_MOUSE_OFFSET = 8
local _SCREEN_MARGINS = 16
local _GUI_INSET = GuiService:GetGuiInset()

local mouseOffset = Vector2.new(12, 8)

local Components = {
    Block = require(Package.Components.Base.Block),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient)
}

type Properties = {

    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local parent = if RunService:IsRunning() then Players.LocalPlayer:WaitForChild("PlayerGui") else CoreGui
    if parent:FindFirstChild("TooltipDisplay") then
        return
    end

    local scope = innerScope(scope, Fusion, State, Components)

    local rawHoveringInstance = scope:Fallback(scope:GetState("HoveringInstance"), Dependencies.HoveringInstance)
    local hoveringInstance = scope:Computed(function(use)
        local hoveringInstance = use(rawHoveringInstance)
        if hoveringInstance ~= nil and hoveringInstance == use(Dependencies.SelectedInstance) then
            return nil
        end
        return hoveringInstance
    end)
    local hoveringTooltipContent = scope:KeyOf(TooltipObjects, hoveringInstance)

    local hoveringGui, hoveringActiveGui = scope:Value(), scope:GetState("HoveringActiveGui")
    local targetGui = scope:Fallback(Dependencies.ForcedTooltipHover, hoveringGui)
    local hoveringSize = scope:PropertyOf(targetGui, "AbsoluteSize")
    local hoveringPosition = scope:PropertyOf(targetGui, "AbsolutePosition")

    local rawMousePosition = scope:MousePosition(false)
    local preferredInput = scope:PreferredInput()
    local isTapping = scope:Value(false)
    local activeTouch: InputObject? = nil

    local absoluteTooltipSize = scope:Value(Vector2.zero)
    local progressSpring = scope:Spring(scope:Value(1), 45)
    local strokeSpring = scope:Spring(scope:Value(1), 10)
    local viewportSize = scope:ViewportSize()
    local guiInset = scope:GuiInset()

    local tooltip = scope:Flatten(
        scope:Fallback(
            scope:KeyOf(TooltipObjects, targetGui),
            Dependencies.ForcedTooltipContent,
            hoveringTooltipContent
        )
    )
    local tooltipType = scope:Output(typeof, tooltip)
    local isTooltipEnabled = scope:Switch(preferredInput)({
        [Enum.PreferredInput.Touch] = isTapping,
        Default = true
    })

    local isAnchorPointAllowed = scope:Computed(function(use)
        local targetGui: GuiObject? = use(targetGui)
        if typeof(targetGui) ~= "Instance" then
            return
        end
        return targetGui:FindFirstAncestorWhichIsA("SurfaceGui") == nil
    end)
    local tooltipAnchorPoint = scope:Computed(function(use)
        if not use(isAnchorPointAllowed) then
            return
        end

        local TooltipPositions = use(TooltipPositions) or {}
        local targetGui = use(targetGui)
        return use(TooltipPositions[targetGui])
    end)
    local hasAnchorPoint = scope:IsValid(tooltipAnchorPoint)

    local anchoredPosition = scope:Computed(function(use, scope: typeof(scope))
        local tooltipAnchorPoint = use(tooltipAnchorPoint) or Vector2.zero
        local sourcePosition = use(hoveringPosition) or Vector2.zero
        local sourceSize = use(hoveringSize) or Vector2.zero
        local progressSpring = use(progressSpring)

        local xOffset = (tooltipAnchorPoint.X - 0.5) * 2 * STATIC_MOUSE_OFFSET * progressSpring
        local yOffset = (tooltipAnchorPoint.Y - 0.5) * 2 * STATIC_MOUSE_OFFSET * progressSpring

        local x = sourcePosition.X + sourceSize.X * tooltipAnchorPoint.X + xOffset
        local y = sourcePosition.Y + sourceSize.Y * tooltipAnchorPoint.Y + yOffset

        return Vector2.new(x, y)
    end)
    local mousePosition = scope:Computed(function(use, scope: typeof(scope))
        local rawMousePosition = use(rawMousePosition) or Vector2.zero
        local guiInset = use(guiInset) or Vector2.zero
        return rawMousePosition - guiInset + mouseOffset
    end)

    local tooltipPosition = scope:Computed(function(use, scope: typeof(scope))
        local position = if use(hasAnchorPoint) then use(anchoredPosition) else use(mousePosition)
        local absoluteSize = use(absoluteTooltipSize) or Vector2.zero
        local anchorPoint = use(tooltipAnchorPoint) or Vector2.one
        local viewportSize = use(viewportSize) or Vector2.zero
        local guiInset = use(guiInset) or Vector2.zero

        return UDim2.fromOffset(
            math.clamp(position.X, 0, math.max(viewportSize.X - guiInset.X - absoluteSize.X * anchorPoint.X, 0)),
            math.clamp(position.Y, 0, math.max(viewportSize.Y - guiInset.Y - absoluteSize.Y * anchorPoint.Y, 0))
        )
    end)

    local anchorPoint = scope:Computed(function(use, scope: typeof(scope))
        local tooltipAnchorPoint = use(tooltipAnchorPoint)
        if tooltipAnchorPoint then
            return Vector2.new(1 - tooltipAnchorPoint.X, 1 - tooltipAnchorPoint.Y)
        end
        return Vector2.zero
    end)

    local function touchViewportPosition(input: InputObject): Vector2
        local position = input.Position
        -- InputObject.Position includes the GUI inset adjustment; the shared pointer path
        -- uses raw viewport pixels like GetMouseLocation().
        local guiInset = GuiService:GetGuiInset()
        return Vector2.new(position.X, position.Y) + guiInset
    end

    local function pointerPosition(): Vector2
        if activeTouch then
            return touchViewportPosition(activeTouch)
        end
        return UserInputService:GetMouseLocation()
    end

    local function findHover(guiObjects, tooltipObjects, skipManaged: boolean)
        local hovering, hoveringActive
        for _, guiObject: GuiObject in guiObjects do
            if skipManaged and SurfaceBillboardInput.IsManaged(guiObject) then
                continue
            end
            if not guiObject.Visible or guiObject.GuiState == Enum.GuiState.NonInteractable then
                continue
            end

            if not hovering and tooltipObjects[guiObject] then
                hovering = guiObject
            end
            if guiObject.Active then
                hoveringActive = guiObject
                break
            end
        end
        return hovering, hoveringActive
    end

    local function update(updateMouse: boolean?, position: Vector2?)
        local mousePos = position or pointerPosition()
        local hovering, hoveringActive

        if peek(isTooltipEnabled) then
            local guiInset = GuiService:GetGuiInset()
            local guiObjects = parent:GetGuiObjectsAtPosition(mousePos.X - guiInset.X, mousePos.Y - guiInset.Y)
            local tooltipObjects = peek(TooltipObjects)
            hovering, hoveringActive = findHover(guiObjects, tooltipObjects, true)

            -- Screen UI keeps priority over world labels. Managed surfaces are hit-tested
            -- from their rendered projection, never canvas-local bounds.
            if not hovering and not hoveringActive then
                hovering, hoveringActive =
                    findHover(SurfaceBillboardInput.QueryAtViewportPosition(mousePos), tooltipObjects, false)
            end
        end

        if updateMouse then
            rawMousePosition:set(mousePos)
        end
        hoveringGui:set(hovering or hoveringActive)
        hoveringActiveGui:set(hoveringActive)
    end
    -- Hit-testing the whole PlayerGui every frame is expensive; only re-test when the
    -- pointer actually moved, with a low-rate fallback so UI moving underneath a
    -- stationary cursor still updates.
    local STATIC_HIT_TEST_INTERVAL = 0.1
    local lastHitTestMousePos: Vector2? = nil
    local lastHitTestTime = 0

    local function updateThrottled()
        local mousePos = pointerPosition()
        local now = os.clock()

        if mousePos == lastHitTestMousePos and now - lastHitTestTime < STATIC_HIT_TEST_INTERVAL then
            return
        end

        lastHitTestMousePos = mousePos
        lastHitTestTime = now
        update(activeTouch ~= nil, mousePos)
    end
    RunService:BindToRenderStep("TooltipController", Enum.RenderPriority.Input.Value, updateThrottled)
    table.insert(scope, function()
        RunService:UnbindFromRenderStep("TooltipController")
    end)

    -- Called every frame by the hover handler; going through the throttled update keeps
    -- GetGuiObjectsAtPosition off the per-frame path (it still re-tests immediately
    -- whenever the pointer moves).
    scope:BindAction("GetHoveringActiveGui", function()
        updateThrottled()
        return peek(hoveringActiveGui)
    end)

    table.insert(
        scope,
        scope:Observer(targetGui):onChange(function()
            progressSpring:addVelocity(-80)
            strokeSpring:setPosition(1)
            strokeSpring:setVelocity(-20)
        end)
    )

    local targetWatchConnection: RBXScriptConnection? = nil
    table.insert(scope, function()
        if targetWatchConnection then
            targetWatchConnection:Disconnect()
            targetWatchConnection = nil
        end
    end)
    table.insert(
        scope,
        scope:Observer(targetGui):onChange(function()
            if targetWatchConnection then
                targetWatchConnection:Disconnect()
                targetWatchConnection = nil
            end

            local target = peek(targetGui)
            if typeof(target) ~= "Instance" then
                return
            end

            targetWatchConnection = target.AncestryChanged:Connect(function()
                if target:IsDescendantOf(game) then
                    return
                end
                if peek(Dependencies.ForcedTooltipHover) == target then
                    Dependencies.ForcedTooltipHover:set(nil)
                end
                if peek(hoveringGui) == target then
                    hoveringGui:set(nil)
                end
            end)
        end)
    )

    table.insert(
        scope,
        UserInputService.InputBegan:Connect(function(input: InputObject)
            if input.UserInputType == Enum.UserInputType.Touch and activeTouch == nil then
                activeTouch = input
                isTapping:set(true)
                update(true, touchViewportPosition(input))
            end
        end)
    )
    table.insert(
        scope,
        UserInputService.InputEnded:Connect(function(input: InputObject)
            if input == activeTouch then
                activeTouch = nil
                isTapping:set(false)
                update(true, touchViewportPosition(input))
            end
        end)
    )

    local function renderTooltip(use, scope: typeof(scope), gui: GuiObject?)
        if not use(isTooltipEnabled) then
            return
        end

        local tooltip = gui or tooltip
        local tooltipType = gui and typeof(gui) or use(tooltipType)

        if tooltipType == "string" or tooltipType == "number" then
            return scope:New "Frame" {
                Size = UDim2.new(),
                AutomaticSize = Enum.AutomaticSize.XY,
                Position = tooltipPosition,
                AnchorPoint = anchorPoint,
                BackgroundTransparency = 1,

                [Fusion.OnChange("AbsoluteSize")] = function(...)
                    absoluteTooltipSize:set(...)
                end,

                [Children] = {
                    scope:New "UIScale" {
                        Scale = scope:DeviceScale()
                    },
                    Content = scope:Block({
                        AutomaticSize = Enum.AutomaticSize.XY,
                        FillDirection = Enum.FillDirection.Horizontal,
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 4),
                        ZIndex = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 10),
                                PaddingRight = UDim.new(0, 10),
                                PaddingTop = UDim.new(0, 7),
                                PaddingBottom = UDim.new(0, 7)
                            },
                            Text = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = tooltip,
                                TextSize = 16,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold)
                            })
                        }
                    }),
                    Styling = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        Position = UDim2.fromScale(1, 1),
                        AnchorPoint = Vector2.one,
                        BackgroundColor3 = Colors.Black,
                        BackgroundTransparency = 0.15,

                        [Children] = {
                            scope:New "UICorner" {
                                CornerRadius = UDim.new(0, 6)
                            },
                            scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.White,
                                Transparency = scope:Lerp(0.75, 0.9, strokeSpring),
                                CornerRadius = UDim.new(0, 5),

                                [Children] = scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = Colors.Gradients.White
                                    })
                                }
                            }),
                            scope:Stroke({
                                Thickness = 2,
                                Color = Colors.Black,
                                Transparency = 0.15,
                                CornerRadius = UDim.new(0, 5),

                                [Children] = scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = Colors.Gradients.White
                                    })
                                }
                            })
                        }
                    }
                }
            }
        elseif tooltipType == "Instance" then
            return scope:Computed(function(use, scope: typeof(scope))
                return scope:New "Frame" {
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Position = tooltipPosition,
                    AnchorPoint = anchorPoint,
                    BackgroundTransparency = 1,
                    Interactable = false,

                    [Fusion.OnChange("AbsoluteSize")] = function(...)
                        absoluteTooltipSize:set(...)
                    end,

                    [Children] = {
                        use(tooltip)
                    }
                }
            end)
        elseif tooltipType == "function" then
            return scope:Computed(function(use, scope: typeof(scope))
                local constructor: (scope: Fusion.Scope) -> GuiObject = use(tooltip)
                return renderTooltip(use, scope, use(constructor(scope)))
            end)
        elseif tooltipType == "boolean" then
            return
        end
    end

    local screenGui = scope:New "ScreenGui" {
        Name = "TooltipDisplay",
        ClipToDeviceSafeArea = false,
        DisplayOrder = 10000,
        Parent = parent,

        [Children] = {
            scope:Computed(renderTooltip)
        }
    }
    screenGui:AddTag("AlwaysEnabled")
    screenGui:AddTag("CutsceneUI")

    return
end
