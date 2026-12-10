local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {
    Billboards = require(Package.Components.Base.Billboards),
    CircularTimer = require(Package.Components.Base.CircularMeter.Timer)
}

type Properties = {
    [any]: any
}
local Parameters = {
    OffsetY = 0,
    VisibleDistance = 60,
    DetailedDistance = 30
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local _stableKeys = scope:StableKeys(Dependencies.GameUnits)
    local selectedInstance = scope:Value()
    local draggingUnit = scope:GetState("DraggingUnit")
    local placementState = scope:GetState("PlacementState")

    local deviceScale = scope:DeviceScale()
    local dragScope: typeof(scope)

    scope:BindInputBegan("SelectInstance", function()
        if peek(placementState) then
            return
        end

        local hoveringInstance = peek(Dependencies.HoveringInstance)
        selectedInstance:set(hoveringInstance)
    end)

    scope:Observer(selectedInstance):onChange(function()
        if dragScope then
            dragScope:doCleanup()
            dragScope = nil
        end

        local instance = peek(selectedInstance)
        if not instance then
            return
        end

        dragScope = innerScope(scope, Fusion, State, Components)

        local dragActivated = dragScope:Value(false)
        local dragOrigin = UserInputService:GetMouseLocation()

        table.insert(
            dragScope,
            UserInputService.InputChanged:Connect(function(input: InputObject)
                if peek(dragActivated) then
                    return
                end

                if Utils.isValidDragInput(input, "Changed") then
                    local newPosition = UserInputService:GetMouseLocation()
                    local deviceScale = peek(deviceScale)

                    if (newPosition - dragOrigin).Magnitude >= 32 * deviceScale then
                        draggingUnit:set(instance)
                    else
                        draggingUnit:set(nil)
                    end
                end
            end)
        )
        dragScope:BindInputEnded("SelectInstance", function()
            task.spawn(Actions.PlaceGameUnitInputAction)
            draggingUnit:set(nil)
            selectedInstance:set(nil)
        end)
    end)
end
