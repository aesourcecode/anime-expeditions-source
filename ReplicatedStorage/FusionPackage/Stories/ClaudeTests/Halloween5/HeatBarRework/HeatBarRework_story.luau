-- Soul Furnace heat bar rework (Claude, 2026-10-31): the bar at 0, 3 and 9 filled bars.
-- Mock furnace state; per-bar growth stands in for the replicated catalog
-- (Config.HealthGrowthPerHeat / CandyGrowthPerHeat).
local Package = script:FindFirstAncestor("FusionPackage")

local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local Children = Fusion.Children
local scoped = Fusion.scoped

local Components = {
    Block = require(Package.Components.Base.Block),
    HeatBar = require(script.Parent.HeatBar),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

const HEALTH_GROWTH = 1.12
const CANDY_GROWTH = 1.1

local function required(level: number): number
    return math.floor(100 * 1.5 ^ level)
end

return {
    fusion = Fusion,
    controls = {
        Levels = UILabs.Choose({ "0, 3, 9", "Slider" }, 1),
        Level = UILabs.Slider(3, 0, 12, 1),
        Fill = UILabs.Slider(0.45, 0, 1, 0.05)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)

        local function furnace(scope: typeof(scope), level: number, fill: number)
            return {
                HeatLevel = scope:Value(level),
                HeatSouls = scope:Value(math.floor(required(level) * fill)),
                HeatRequired = scope:Value(required(level)),
                HealthMultiplier = scope:Value(HEALTH_GROWTH ^ level),
                CandyMultiplier = scope:Value(CANDY_GROWTH ^ level),
                HealthGrowth = scope:Value(HEALTH_GROWTH),
                CandyGrowth = scope:Value(CANDY_GROWTH),
                IsBreakthroughShowing = scope:Value(false)
            }
        end

        scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 32),
            Parent = props.target,

            [Children] = {
                scope:New "UIScale" {
                    Scale = scope:DeviceScale()
                },
                scope:Computed(function(use, scope: typeof(scope))
                    if use(props.controls.Levels) == "Slider" then
                        return scope:HeatBar({
                            Furnace = furnace(scope, use(props.controls.Level), use(props.controls.Fill))
                        })
                    end
                    return {
                        scope:HeatBar({ Furnace = furnace(scope, 0, 0), LayoutOrder = 1 }),
                        scope:HeatBar({ Furnace = furnace(scope, 3, 0.45), LayoutOrder = 2 }),
                        scope:HeatBar({ Furnace = furnace(scope, 9, 0.8), LayoutOrder = 3 })
                    }
                end)
            }
        })
        scope:TooltipController({})

        return function()
            scope:doCleanup()
        end
    end
}
