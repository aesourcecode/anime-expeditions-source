local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Billboards = require(Package.Components.Base.Billboards),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {
    Position: Fusion.UsedAs<Vector3>,

    [any]: any
}

local MAX_VISIBLE_DISTANCE = 60
local MAX_DETAILED_DISTANCE = 30

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local billboardStates = scope:Billboards()

    local keys = scope:Value({})

    local opts = {
        velocity = Vector3.new(0, 10, 0), -- optional initial pop
        accel = Vector3.new(0, -40, 0), -- stronger gravity if you want
        life = 1.0, -- seconds on screen
        drag = 2.5 -- higher = slows sooner
    }

    scope:BindAction("SendDamageIndicator", function(value: any, position: Vector3)
        local indicatorData = {
            Value = value,
            Position = position
        }

        local currentKeys = peek(keys)
        currentKeys[indicatorData] = true
        keys:set(currentKeys)
    end)

    return scope:ForPairs(keys, function(use, scope: typeof(scope), indicatorData)
        local isVisible = scope:Value(false)

        local isClose = scope:Value(false)

        local gui = scope:Computed(function(use, scope: typeof(scope))
            if use(isVisible) then
                return scope:New "Frame" {
                    Size = UDim2.fromOffset(50, 50),

                    [Children] = {
                        scope:New "UIScale" {}
                    }
                }
            end
        end)

        billboardStates[indicatorData] = {
            Gui = gui,
            Visible = isVisible,
            Detailed = isClose,
            MaxVisibleDistance = MAX_VISIBLE_DISTANCE,
            MaxDetailedDistance = MAX_DETAILED_DISTANCE,
            Scale = false
        }

        table.insert(scope, function()
            billboardStates[indicatorData] = nil
        end)
        return indicatorData, gui
    end)
end
