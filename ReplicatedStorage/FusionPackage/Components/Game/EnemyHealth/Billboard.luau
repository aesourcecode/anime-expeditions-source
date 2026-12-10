local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    ReplicaEnemy = require(Package.Components.Processors.ReplicaEnemy),
    EnemyHealthBar = require(Package.Components.Base.Bar.EnemyHealth),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

type Properties = {

    [any]: any
}

local MAX_VISIBLE_DISTANCE = 80
local _MAX_DETAILED_DISTANCE = 40
local UPDATE_TIME = 1 / 10

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local stableKeys = ClientData.Enemies:Keys(scope)

    local billboards = scope:ForValues(stableKeys, function(use, scope: typeof(scope), enemy: Model)
        local rootPart = scope:ChildOf(enemy, "HumanoidRootPart")
        local size = scope:PropertyOf(rootPart, "Size")
        local _height = scope:KeyOf(size, "Y")
        local isVisible = scope:Value(true)

        local isClose = scope:Value(false)
        local isHovering = scope:Computed(function(use, scope: typeof(scope))
            local hoveringInstance = use(Dependencies.HoveringInstance)
            return hoveringInstance == enemy
        end)
        local isDetailed = scope:Computed(function(use, scope: typeof(scope))
            return use(isClose) or use(isHovering)
        end)

        local gui = scope:Computed(function(use, scope: typeof(scope))
            if use(isVisible) then
                local enemyStates = scope:ReplicaEnemy({ Enemy = enemy })
                local health = enemyStates.Health
                local maxHealth = enemyStates.MaxHealth
                local name = enemyStates.Name
                local overhealth = enemyStates.Overhealth
                local shield = enemyStates.Shield
                local hasShield = scope:Computed(function(use, scope: typeof(scope))
                    local shield = use(shield)
                    return type(shield) == "number" and shield > 0
                end)

                return scope:New "BillboardGui" {
                    Size = UDim2.fromScale(2.5, 0.5),
                    StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0),
                    LightInfluence = 0,
                    Brightness = 1.5,
                    MaxDistance = MAX_VISIBLE_DISTANCE,
                    Parent = rootPart,

                    [Children] = {
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0.5),
                            Position = UDim2.fromScale(0, 0.2),
                            AnchorPoint = Vector2.new(0, 0.5),
                            Text = name,
                            -- TextScaled = true,
                            StrokeThickness = 1,
                            TextXAlignment = Enum.TextXAlignment.Left
                            -- StrokeThickness = scale,
                        }),
                        -- scope:ScaledBar { Position = UDim2.fromScale(0, 0.2),
                        -- AnchorPoint = Vector2.new(0, 0.5), Color = Colors.Green,
                        -- Progress = scope:Computed(function(use, scope: typeof(scope))
                        -- local health = use(health) or 0 local maxHealth =
                        -- use(maxHealth) or 1 return health / maxHealth end), IdleShine =
                        -- false, ShineOnProgress = false, --UseSpring = false,
                        -- VisualizeDecrease = true, LayoutOrder = 10,

                        --  [Children] = { scope:StyledTextLabel { Size =
                        --  UDim2.fromScale(1, 0.9), Position = UDim2.fromScale(0, 0.5),
                        --  AnchorPoint = Vector2.new(0, 0.5), Text = "250/250",
                        --  TextScaled = true, --StrokeThickness = scale, }, } },
                        --  scope:ScaledBar { Position = UDim2.fromScale(0, 0),
                        --  AnchorPoint = Vector2.new(0, 0.5), Color = Colors.Green,
                        --  Progress = scope:Computed(function(use, scope: typeof(scope))
                        --  local health = use(health) or 0 local maxHealth =
                        --  use(maxHealth) or 1 return health / maxHealth end), IdleShine =
                        --  false, ShineOnProgress = false, --UseSpring = false,
                        --  VisualizeDecrease = true, LayoutOrder = 10,

                        --  [Children] = { scope:StyledTextLabel { Size =
                        --  UDim2.fromScale(1, 0.9), Position = UDim2.fromScale(0, 0.5),
                        --  AnchorPoint = Vector2.new(0, 0.5), Text = "250/250",
                        --  TextScaled = true, --StrokeThickness = scale, }, } },
                        scope:EnemyHealthBar({
                            EnemyStates = enemyStates,
                            Size = UDim2.fromScale(1, 1),
                            Position = UDim2.fromScale(0, 1),
                            AnchorPoint = Vector2.new(0, 1),
                            Progress = scope:Computed(function(use, scope: typeof(scope))
                                local health = use(health) or 0
                                local maxHealth = use(maxHealth) or 1
                                return health / maxHealth
                            end),
                            LayoutOrder = 10,

                            [Children] = {
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0.9),
                                    Position = UDim2.fromScale(0, 0.5),
                                    AnchorPoint = Vector2.new(0, 0.5),
                                    Text = "250/250",
                                    -- TextScaled = true,
                                    StrokeThickness = 1
                                    -- StrokeThickness = scale,
                                })
                            }
                        })
                    }
                }
            end
        end)

        return scope:Observer(gui):onChange(function() end)
    end)
    scope:Observer(billboards):onChange(function() end)

    return
end
