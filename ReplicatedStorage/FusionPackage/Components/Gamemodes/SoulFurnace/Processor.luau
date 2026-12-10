-- Soul Furnace match state for the HUD and forge. Everything is read from the game
-- replicas.
local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local innerScope = Fusion.innerScope
local peek = Fusion.peek
local Actions = require(Package.Actions)
local Components = {
    ShopDataProcessor = require(Package.Components.Processors.ShopData)
}

export type Properties = {
    GameState: Fusion.UsedAs<any>?,
    GamePlayerState: Fusion.UsedAs<any>?
}

local function processor(scope: Fusion.Scope, props: Properties?)
    local scope = innerScope(scope, Fusion, State, Components)
    local props: Properties = props or {}
    local gameState = props.GameState or Dependencies.GameState
    local gamePlayerState = props.GamePlayerState or Dependencies.GamePlayerState

    -- Shared furnace
    local furnace = scope:KeyOf(gameState, "SoulFurnace")
    local rawHeatLevel = scope:KeyOf(furnace, "HeatLevel")
    local rawHeatSouls = scope:KeyOf(furnace, "HeatSouls")
    local rawHeatRequired = scope:KeyOf(furnace, "HeatRequired")
    local rawForgeTier = scope:KeyOf(furnace, "ForgeTier")
    local heatLevel = scope:Computed(function(use)
        return use(rawHeatLevel) or 0
    end)
    local heatSouls = scope:Computed(function(use)
        return use(rawHeatSouls) or 0
    end)
    local heatRequired = scope:Computed(function(use)
        return math.max(use(rawHeatRequired) or 1, 1)
    end)
    local forgeTier = scope:Computed(function(use)
        return use(rawForgeTier) or 1
    end)
    local breakthroughEndsAt = scope:KeyOf(furnace, "BreakthroughEndsAt")
    local gameTime = scope:KeyOf(gameState, "GameTime")
    local rawHealthMultiplier = scope:KeyOf(furnace, "HealthMultiplier")
    local rawCandyMultiplier = scope:KeyOf(furnace, "CandyMultiplier")
    local healthMultiplier = scope:Computed(function(use)
        return use(rawHealthMultiplier) or 1
    end)
    local candyMultiplier = scope:Computed(function(use)
        return use(rawCandyMultiplier) or 1
    end)
    -- Heat bars needed for each forge tier, from the server's breakthrough levels.
    local breakthroughLevels = scope:KeyOf(furnace, "Breakthroughs")
    local tierGates = scope:Computed(function(use)
        local levels = use(breakthroughLevels) or {}
        return { 0, levels.ForgeTierII, levels.ForgeTierIII }
    end)

    -- Catalog (static per attempt)
    local catalog = scope:KeyOf(gameState, "SoulFurnaceCatalog")
    local rawRecipes = scope:KeyOf(catalog, "Recipes")
    local rawBreakthroughs = scope:KeyOf(catalog, "Breakthroughs")
    local breakthroughs = scope:Computed(function(use)
        return use(rawBreakthroughs) or {}
    end)
    -- Enemy HP / candy multiplier per filled bar (Config), for the heat bar's next-bar
    -- preview.
    local healthGrowth = scope:KeyOf(catalog, "HealthGrowthPerHeat")
    local candyGrowth = scope:KeyOf(catalog, "CandyGrowthPerHeat")

    -- This player
    local wallet = scope:KeyOf(gamePlayerState, "SoulFurnace")
    local rawSouls = scope:KeyOf(wallet, "Souls")
    local rawPendingCandy = scope:KeyOf(wallet, "PendingCandy")
    local rawEarnedCandy = scope:KeyOf(wallet, "EarnedCandy")
    local souls = scope:Computed(function(use)
        return use(rawSouls) or 0
    end)
    local pendingCandy = scope:Computed(function(use)
        return use(rawPendingCandy) or 0
    end)
    -- Total this run, including what was already paid out (PendingCandy drops to 0 once
    -- rewards settle).
    local earnedCandy = scope:Computed(function(use)
        return use(rawEarnedCandy) or 0
    end)
    local forge = scope:KeyOf(wallet, "Forge")
    local rawForgeQueue = scope:KeyOf(wallet, "ForgeQueue")
    local forgeQueue = scope:Computed(function(use)
        return use(rawForgeQueue) or {}
    end)
    local rawForgeQueueSize = scope:KeyOf(catalog, "ForgeQueueSize")
    local forgeQueueSize = scope:Computed(function(use)
        return use(rawForgeQueueSize) or 1
    end)
    local rawAutoForgePriorities = scope:KeyOf(wallet, "AutoForgePriorities")
    local autoForgePriorities = scope:Computed(function(use)
        return use(rawAutoForgePriorities) or {}
    end)
    local rawMaxAutoForgePriority = scope:KeyOf(catalog, "MaxAutoForgePriority")
    local maxAutoForgePriority = scope:Computed(function(use)
        return use(rawMaxAutoForgePriority) or 6
    end)

    local dataKey = scope:KeyOf(wallet, "ShopDataKey")
    local shop = scope:ShopDataProcessor({
        DataKey = dataKey,
        ShopKey = "Forge"
    })
    local recipes = scope:Computed(function(use)
        local output = {}
        for recipeId, recipe in use(rawRecipes) or {} do
            output[recipeId] = table.clone(recipe)
        end
        for index, item in use(shop.Items) or {} do
            local recipe = output[item.RecipeId]
            if recipe then
                recipe.CanPurchase = item.Available
                recipe.DisabledReason = item.DisabledReason
                recipe.ShopIndex = index
                recipe.Asset = item.Asset
                recipe.Icon = item.Icon
            end
        end
        return output
    end)

    -- Derived
    local isBreakthroughShowing = scope:Computed(function(use)
        local endsAt = use(breakthroughEndsAt)
        return endsAt ~= nil and (use(gameTime) or 0) < endsAt
    end)
    local nextBreakthrough = scope:Computed(function(use)
        local level = use(heatLevel)
        local best: number? = nil
        for key in use(breakthroughs) do
            local breakthroughLevel = tonumber(key)
            if breakthroughLevel and breakthroughLevel > level and (not best or breakthroughLevel < best) then
                best = breakthroughLevel
            end
        end
        return best
    end)

    return {
        HeatLevel = heatLevel,
        HeatSouls = heatSouls,
        HeatRequired = heatRequired,
        ForgeTier = forgeTier,
        TierGates = tierGates,
        HealthMultiplier = healthMultiplier,
        CandyMultiplier = candyMultiplier,
        HealthGrowth = healthGrowth,
        CandyGrowth = candyGrowth,
        GameTime = gameTime,
        Recipes = recipes,
        Breakthroughs = breakthroughs,
        Souls = souls,
        PendingCandy = pendingCandy,
        EarnedCandy = earnedCandy,
        Forge = forge,
        ForgeQueue = forgeQueue,
        ForgeQueueSize = forgeQueueSize,
        Shop = shop,
        Items = shop.Items,
        LastForgeResult = scope:KeyOf(wallet, "LastForgeResult"),
        -- Applied forge boost totals per stat (Damage/Range/SPA), as positive fractions.
        Boosts = scope:KeyOf(wallet, "Boosts"),
        LaneResistances = scope:KeyOf(furnace, "LaneResistances"),
        AdditionalPaths = scope:KeyOf(furnace, "AdditionalPaths"),
        Purchase = function(recipeId: string)
            local recipe = peek(recipes)[recipeId]
            local key = peek(dataKey)
            if not key or not recipe or not recipe.ShopIndex then
                return false, "MatchInactive"
            end
            return Actions.ShopPurchaseItem(key, "Forge", recipe.ShopIndex, 1)
        end,
        CancelForge = function(jobId: number)
            Actions.SendGameRequest("CancelSoulFurnaceForge", jobId)
        end,
        SetAutoForgePriority = function(recipeId: string, priority: number?)
            Actions.SendGameRequest("SetSoulFurnaceAutoForgePriority", recipeId, priority)
        end,
        DisableAutoForgePriority = function(recipeId: string)
            Actions.SendGameRequest("DisableSoulFurnaceAutoForgePriority", recipeId)
        end,
        AutoForgePriorities = autoForgePriorities,
        MaxAutoForgePriority = maxAutoForgePriority,
        IsBreakthroughShowing = isBreakthroughShowing,
        NextBreakthrough = nextBreakthrough
    }
end

export type State = typeof(processor(...))

return processor
