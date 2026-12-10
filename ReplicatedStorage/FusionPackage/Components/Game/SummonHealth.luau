local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope

local SurfaceBillboard = require(Package.Components.Base.SurfaceBillboard)

local Components = {
    SurfaceHealthState = require(Package.Components.Processors.SurfaceEnemyState),
    EnemyHealthBar = require(Package.Components.Base.Bar.EnemyHealth),
    Billboards = require(Package.Components.Base.Billboards)
}

type Properties = {

    [any]: any
}

local Y_OFFSET = 1.25
local MAX_VISIBLE_DISTANCE = 60
local MAX_DETAILED_DISTANCE = 30

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local createSurface = SurfaceBillboard.Owner(scope)
    local billboardStates = scope:Billboards()
    local stableKeys = ClientData.Summons:Keys(scope)

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), summon: Model)
        local rootPart = scope:ChildOf(summon, "HumanoidRootPart")
        local size = scope:PropertyOf(rootPart, "Size")
        local height = scope:KeyOf(size, "Y")
        local isVisible = scope:Value(false)
        local isClose = scope:Value(false)

        local isHovering = scope:Computed(function(use, scope: typeof(scope))
            local hoveringInstance = use(Dependencies.HoveringInstance)
            return hoveringInstance == summon
        end)
        local isDetailed = scope:Computed(function(use, scope: typeof(scope))
            return use(isClose) or use(isHovering)
        end)

        local display = scope:Computed(function(use, scope: typeof(scope))
            if not use(isVisible) then
                return
            end

            local surface = createSurface(scope)
            -- Owned by this visible bar's scope; offscreen bars subscribe to no fields.
            local view = ClientData.Summons:View(scope, summon)
            local healthStates = {
                Health = view:Value("Health"),
                MaxHealth = view:Value("MaxHealth"),
                Shield = view:Value("Shield"),
                Overhealth = view:Value("Overhealth"),
                DecayedHealth = view:Value("DecayedHealth"),
                MaxOverhealth = view:Select({ "MaxOverhealth", "Overhealth" }, function(maximum, current)
                    return if maximum ~= nil then maximum else current
                end),
                Name = view:Select({ "Name", "ModelName" }, function(name, modelName)
                    return if name ~= nil then name else modelName
                end)
            }
            local state = scope:SurfaceHealthState(healthStates)
            surface.Updater = state
            local gui = scope:EnemyHealthBar({
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Parent = surface.Layers.Health,
                EnemyStates = state.States,
                HealthColor = Colors.Green,
                Detailed = isDetailed,
                LayerParents = surface.Layers,
                LayoutOrder = 50
            })
            return { Gui = gui, Surface = surface, Container = surface.Container }
        end)
        local gui = scope:KeyOf(display, "Gui")
        local surface = scope:KeyOf(display, "Surface")

        billboardStates[rootPart] = {
            Gui = gui,
            Surface = surface,
            Visible = isVisible,
            Detailed = isClose,
            Offset = scope:Computed(function(use, scope: typeof(scope))
                local height = use(height) or 0
                return Vector3.new(0, height / 2 + Y_OFFSET, 0)
            end),
            MaxVisibleDistance = MAX_VISIBLE_DISTANCE,
            MaxDetailedDistance = MAX_DETAILED_DISTANCE
        }

        table.insert(scope, function()
            billboardStates[rootPart] = nil
        end)
        return summon, scope:KeyOf(display, "Container")
    end)
end
