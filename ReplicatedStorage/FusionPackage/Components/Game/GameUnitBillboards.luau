local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Billboards = require(Package.Components.Base.Billboards),
    CircularTimer = require(Package.Components.Base.CircularMeter.Timer),
    GameUnitTimeProcessor = require(Package.Components.Processors.GameUnit.GameUnitTime)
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

    local billboardStates = scope:Billboards()
    local stableKeys = scope:StableKeys(Dependencies.GameUnits)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), unitModel: Model)
        local gameUnitData = scope:KeyOf(Dependencies.GameUnits, unitModel)
        local stunData = scope:KeyOf(gameUnitData, "Stunned")
        local isStunned = scope:IsValid(stunData)
        local unitTime = scope:GameUnitTimeProcessor({ Data = gameUnitData })

        return unitModel,
            scope:Computed(function(use, scope: typeof(scope))
                if not use(isStunned) then
                    return
                end

                local rootPart = scope:ChildOf(unitModel, "HumanoidRootPart")
                local size = scope:PropertyOf(rootPart, "Size")
                local _height = scope:KeyOf(size, "Y")
                local isVisible = scope:Value(false)
                local isClose = scope:Value(false)

                local isHovering = scope:Computed(function(use, scope: typeof(scope))
                    local hoveringInstance = use(Dependencies.HoveringInstance)
                    return hoveringInstance == unitModel
                end)
                local isDetailed = scope:Computed(function(use, scope: typeof(scope))
                    return use(isClose) or use(isHovering)
                end)

                local gui = scope:Computed(function(use, scope: typeof(scope))
                    if use(isVisible) then
                        return scope:New "Frame" {
                            Size = UDim2.fromOffset(64, 64),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,

                            [Children] = {
                                scope:New "UIScale" {},

                                scope:CircularTimer({
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    StartTime = scope:KeyOf(stunData, "StartTime"),
                                    Duration = scope:KeyOf(stunData, "Duration"),
                                    Now = unitTime,
                                    Color = Colors.Yellow,
                                    Reverse = true
                                })
                            }
                        }
                    end
                end)

                billboardStates[rootPart] = {
                    Gui = gui,
                    Visible = isVisible,
                    Detailed = isClose,
                    -- Offset = scope:Computed(function(use, scope: typeof(scope)) local
                    -- height = use(height) or 0 return Vector3.new(0, height / 2 +
                    -- Parameters.OffsetY, 0) end),
                    MaxVisibleDistance = Parameters.VisibleDistance,
                    MaxDetailedDistance = Parameters.DetailedDistance
                }

                table.insert(scope, function()
                    billboardStates[rootPart] = nil
                end)

                return gui
            end)
    end)
end
