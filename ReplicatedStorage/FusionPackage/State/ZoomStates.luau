local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local Utils = require(Package.Utils)
local xtypeof = require("@packages/Fusion").xtypeof
local DeviceScale = require(Package.State.DeviceScale)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local function ZoomStates(
    scope: Fusion.Scope,
    guiObject: Fusion.UsedAs<GuiObject?>,
    minScale: Fusion.UsedAs<number>?,
    maxScale: Fusion.UsedAs<number>?
)
    local minScale, maxScale = minScale or 0.6, maxScale or 1.6

    local deviceScale = DeviceScale(scope)
    local positionOffset = scope:Value(Vector2.zero)
    local scale = scope:Value(1)

    local connections = {}
    table.insert(scope, connections)

    local function onInputChanged()
        for _, connection in connections do
            connection:Disconnect()
        end
        table.clear(connections)

        local guiObject: GuiObject? = peek(guiObject)
        if not guiObject then
            return
        end

        local initialPinchScale
        local dragInputCount = 0

        table.insert(
            connections,
            guiObject.InputBegan:Connect(function(beganInput: InputObject)
                if Utils.isValidDragInput(beganInput) then
                    local scope = innerScope(scope)
                    local lastPos = UserInputService:GetMouseLocation()

                    dragInputCount += 1

                    table.insert(
                        scope,
                        RunService.RenderStepped:Connect(function()
                            if dragInputCount > 1 then
                                return
                            end

                            local currentPos = UserInputService:GetMouseLocation()
                            local delta = currentPos - lastPos
                            lastPos = currentPos

                            local deviceScale = peek(deviceScale)
                            positionOffset:set(peek(positionOffset) + delta / deviceScale)
                        end)
                    )
                    table.insert(scope, function()
                        dragInputCount -= 1
                    end)
                    table.insert(
                        scope,
                        UserInputService.InputEnded:Connect(function(endInput: InputObject)
                            if Utils.isValidDragInput(endInput) then
                                scope:doCleanup()
                            end
                        end)
                    )
                end
            end)
        )
        table.insert(
            connections,
            guiObject.TouchPinch:Connect(function(_, offset, _, state)
                if state == Enum.UserInputState.Begin then
                    initialPinchScale = peek(scale)
                elseif state == Enum.UserInputState.Change then
                    scale:set(math.clamp(initialPinchScale + offset, peek(minScale), peek(maxScale)))
                end
            end)
        )
        table.insert(
            connections,
            guiObject.InputChanged:Connect(function(changedInput: InputObject)
                if changedInput.UserInputType == Enum.UserInputType.MouseWheel then
                    local currentScale = peek(scale)
                    local delta = changedInput.Position.Z
                    local offset = delta * 0.1
                    scale:set(math.clamp(currentScale + offset, peek(minScale), peek(maxScale)))
                end
            end)
        )
    end

    if xtypeof(guiObject) == "State" then
        table.insert(scope, scope:Observer(guiObject):onBind(onInputChanged))
    else
        onInputChanged()
    end

    return {
        GuiObject = guiObject,
        Offset = positionOffset,
        Scale = scale
    }
end
export type State = typeof(ZoomStates())
return ZoomStates
