local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Package = script:FindFirstAncestor("FusionPackage")

local ClientData = require(Package.ClientData)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local SurfaceBillboard = require(Package.Components.Base.SurfaceBillboard)
local WinterRules = require(ReplicatedStorage.Shared.WinterRules)

local Components = {
    ReplicaEnemy = require(Package.Components.Processors.ReplicaEnemy),
    SurfaceEnemyState = require(Package.Components.Processors.SurfaceEnemyState),
    EnemyHealthBar = require(Package.Components.Base.Bar.EnemyHealth),
    FrozenUnitBillboard = require(Package.Components.Base.Bar.FrozenUnitBillboard),
    Billboards = require(Package.Components.Base.Billboards),
    SettingProcessor = require(Package.Components.Processors.Setting)
}

type Properties = {

    [any]: any
}
local Parameters = {
    OffsetY = 1.25,
    VisibleDistance = 60,
    DetailedDistance = 30,
    CaptainScale = 1.25
}

-- Winter captive bonus from WinterRules by name, else the Subtitle text with no icon
local function captiveBonus(scope: any, enemyStates: any)
    return scope:Computed(function(use)
        local name = use(enemyStates.DisplayName)
        for _, captive in WinterRules.Captives.Pool do
            if captive.Name == name then
                return { Stat = captive.Bonus.Stat, Text = captive.Text }
            end
        end
        local subtitle = use(enemyStates.Subtitle)
        return if subtitle then { Text = subtitle } else nil
    end)
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local createSurface = SurfaceBillboard.Owner(scope)
    local billboardStates = scope:Billboards()
    local stableKeys = ClientData.Enemies:Keys(scope)

    local displayEnemyTags = scope:SettingProcessor("DisplayEnemyTags")
    local displayStatusEffects = scope:SettingProcessor("DisplayEnemyStatusEffects")
    local wave = scope:KeyOf(Dependencies.GameState, "Wave")

    return scope:ForPairs(stableKeys, function(use, scope: typeof(scope), enemy: Model)
        local rootPart = scope:ChildOf(enemy, "HumanoidRootPart")
        local size = scope:PropertyOf(rootPart, "Size")
        local height = scope:KeyOf(size, "Y")
        local isVisible = scope:Value(false)
        local isClose = scope:Value(false)
        local enemyView = ClientData.Enemies:View(scope, enemy)
        local healthBarOffset = enemyView:Value("HealthBarOffset")
        local healthBarScale = enemyView:Value("HealthBarScale")
        local healthBarDistance = enemyView:Value("HealthBarDistance")

        local isHovering = scope:Computed(function(use, scope: typeof(scope))
            local hoveringInstance = use(Dependencies.HoveringInstance)
            return hoveringInstance == enemy
        end)
        local isDetailed = scope:Computed(function(use, scope: typeof(scope))
            return use(isClose) or use(isHovering)
        end)

        local display = scope:Computed(function(use, scope: typeof(scope))
            if not use(isVisible) then
                return
            end

            local surface = createSurface(scope)
            local enemyStates = scope:ReplicaEnemy({ Enemy = enemy })

            -- Winter captives and the Captain's ice (Captive is tagged at spawn)
            if peek(enemyStates.Tags)[WinterRules.CaptiveTag] then
                local isCaptain = scope:Computed(function(use)
                    return use(enemyStates.Tags)[WinterRules.CaptainTag] == true
                end)
                local gui = scope:FrozenUnitBillboard({
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Parent = surface.Layers.Health,
                    Name = enemyStates.Name,
                    Health = enemyStates.Health,
                    MaxHealth = enemyStates.MaxHealth,
                    Bonus = captiveBonus(scope, enemyStates),
                    Captain = isCaptain,
                    Wave = wave,
                    ReleaseWave = WinterRules.Captain.ReleaseWave
                })
                return { Gui = gui, Surface = surface, Container = surface.Container, Captain = isCaptain }
            end

            local state = scope:SurfaceEnemyState(enemyStates)
            surface.Updater = state
            local gui = scope:EnemyHealthBar({
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Parent = surface.Layers.Health,
                EnemyStates = state.States,
                Detailed = isDetailed,
                DisplayTags = displayEnemyTags.Value,
                DisplayStatusEffects = displayStatusEffects.Value,
                LayerParents = surface.Layers,
                StableStatusEffects = true,
                LayoutOrder = 50
            })
            return { Gui = gui, Surface = surface, Container = surface.Container }
        end)
        local gui = scope:KeyOf(display, "Gui")
        local surface = scope:KeyOf(display, "Surface")
        local isCaptain = scope:KeyOf(display, "Captain")

        billboardStates[rootPart] = {
            Gui = gui,
            Surface = surface,
            Visible = isVisible,
            Detailed = isClose,
            Offset = scope:Computed(function(use, scope: typeof(scope))
                local offsetY = use(healthBarOffset)
                if type(offsetY) == "number" then
                    return Vector3.new(0, offsetY, 0)
                end
                local rootHeight = use(height) or 0
                return Vector3.new(0, rootHeight / 2 + Parameters.OffsetY, 0)
            end),
            ScaleMultiplier = scope:Computed(function(use)
                local scale = use(healthBarScale)
                if type(scale) == "number" then
                    return scale
                end
                return if use(isCaptain) then Parameters.CaptainScale else 1
            end),
            MaxVisibleDistance = scope:Computed(function(use)
                local distance = use(healthBarDistance)
                return if type(distance) == "number" then distance else Parameters.VisibleDistance
            end),
            MaxDetailedDistance = Parameters.DetailedDistance
        }

        table.insert(scope, function()
            billboardStates[rootPart] = nil
        end)
        return enemy, scope:KeyOf(display, "Container")
    end)
end
