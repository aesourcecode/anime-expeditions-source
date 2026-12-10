-- Soul Forge as a souls shop (Claude, 2026-10-31): the forge cards are the team's
-- Shop.ShopItem fed by the real forge shop item shape. Fixture items copy
-- Gamemodes.SoulFurnace.Config (RecipeOrder, costs, times, heat gates).
local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local peek = Fusion.peek
local scoped = Fusion.scoped

local Components = {
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    TooltipController = require(Package.Components.Tooltips.TooltipController),
    -- Live panel so the auto-forge priority BuyAccessory is what UI Labs exercises.
    ForgePanel = require(Package.Components.Gamemodes.SoulFurnace.ForgePanel)
}

const DATA_KEY = "SoulFurnaceForge_Story"
const MAX_AUTO_FORGE_PRIORITY = 6
const GLOBAL_RECIPES = {
    FinalBoss = true,
    OpenPath = true,
    ClosePath = true,
    Concert = true,
    MonsterMash = true
}
const RECIPES = {
    { "DamageBoost", "DMGBoost", 25, 5, 0 },
    { "RangeBoost", "RNGBoost", 25, 5, 0 },
    { "SpeedBoost", "SPABoost", 25, 5, 0 },
    { "RandomUnit", "RandomUnit", 100, 25, 0 },
    { "PumpkinArmor", "PumpkinArmor", 75, 30, 0 },
    { "FinalBoss", "FinalBoss", 500, 60, 0 },
    { "OpenPath", "UnlockPath", 50, 15, 4 },
    { "ClosePath", "ClosePath", 50, 15, 4 },
    { "Concert", "Concert", 100, 30, 8 },
    { "MonsterMash", "MonsterMash", 150, 30, 8 },
    { "PeronaEquipment", "PeronaEquipment", 100, 1, 0 },
    { "BrookEquipment", "BrookEquipment", 100, 1, 0 },
    { "UnohanaEquipment", "UnohanaEquipment", 100, 1, 0 },
    { "CidEquipment", "CidEquipment", 100, 1, 0 },
    { "AlucardEquipment", "AlucardEquipment", 100, 1, 0 }
}
-- Server availability reasons shown on some cards, as ForgeShop sends them.
const DISABLED = { DamageBoost = "NoUnits", RangeBoost = "NoUnits", SpeedBoost = "NoUnits", ClosePath = "PathLimit" }

local function buildItems(): { any }
    local items = {}
    for index, recipe in RECIPES do
        local recipeId, asset, cost, duration, requiredHeat = table.unpack(recipe)
        items[index] = {
            Name = asset,
            Asset = asset,
            RecipeId = recipeId,
            Price = cost,
            Currency = "HalloweenSouls",
            Duration = duration,
            RequiredHeat = requiredHeat,
            Available = DISABLED[recipeId] == nil,
            DisabledReason = DISABLED[recipeId],
            Repeatable = true,
            Target = if GLOBAL_RECIPES[recipeId] then "Global" else "Self"
        }
    end
    return items
end

local function syncGamePlayerState(souls: number, priorities: { [string]: number })
    Dependencies.GamePlayerState:set({
        SoulFurnace = {
            Souls = souls,
            AutoForgePriorities = priorities
        }
    })
end

return {
    fusion = Fusion,
    controls = {
        Bars = UILabs.Slider(4, 0, 10, 1),
        Souls = UILabs.Slider(320, 0, 1000, 10),
        Forging = UILabs.Choose({ "None", "RandomUnit", "PumpkinArmor" }, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)
        local items = buildItems()
        local autoForgePriorities = scope:Value({
            DamageBoost = 1,
            RandomUnit = 2
        })

        local previousGamePlayerState = peek(Dependencies.GamePlayerState)
        local function pushWallet()
            syncGamePlayerState(peek(props.controls.Souls), peek(autoForgePriorities))
        end
        scope:Observer(props.controls.Souls):onBind(pushWallet)
        scope:Observer(autoForgePriorities):onBind(pushWallet)

        local function setAutoForgePriority(recipeId: string, priority: number?)
            local nextPriorities = table.clone(peek(autoForgePriorities))
            local current = nextPriorities[recipeId] or 0
            local target = priority or (current + 1)
            if target <= MAX_AUTO_FORGE_PRIORITY then
                nextPriorities[recipeId] = target
            else
                nextPriorities[recipeId] = nil
            end
            autoForgePriorities:set(nextPriorities)
        end

        scope:BindAction("SoulFurnace_SetAutoForgePriority", setAutoForgePriority)
        scope:BindAction("SoulFurnace_DisableAutoForgePriority", function(recipeId: string)
            local nextPriorities = table.clone(peek(autoForgePriorities))
            nextPriorities[recipeId] = nil
            autoForgePriorities:set(nextPriorities)
        end)

        local shop = scope:ShopDataProcessor({
            DataKey = DATA_KEY,
            ShopKey = "Forge",
            ShopData = {
                [DATA_KEY] = {
                    Shops = {
                        Forge = {
                            Name = "Soul Furnace Smelt",
                            Currency = "HalloweenSouls",
                            CurrencyPaths = { HalloweenSouls = { "SoulFurnace", "Souls" } },
                            Items = items
                        }
                    }
                }
            },
            PlayerData = {}
        })
        local heatLevel = scope:Computed(function(use)
            return use(props.controls.Bars)
        end)
        local forge = scope:Computed(function(use)
            local recipeId = use(props.controls.Forging)
            if recipeId == "None" then
                return nil
            end
            return { RecipeId = recipeId, StartedAt = 0, ReadyAt = 18, SecondsLeft = 12 }
        end)

        scope:ForgePanel({
            Parent = props.target,
            Furnace = {
                Items = shop.Items,
                Shop = shop,
                HeatLevel = heatLevel,
                ForgeTier = scope:Computed(function(use)
                    local bars = use(heatLevel)
                    return if bars >= 8 then 3 elseif bars >= 4 then 2 else 1
                end),
                TierGates = { 0, 4, 8 },
                Souls = props.controls.Souls,
                Forge = forge,
                GameTime = 6,
                Recipes = {},
                Boosts = {},
                AutoForgePriorities = autoForgePriorities,
                MaxAutoForgePriority = MAX_AUTO_FORGE_PRIORITY
            },
            OnForge = function(recipeId: string)
                print("Forge", recipeId)
            end,
            OnClose = function() end
        })
        scope:TooltipController({})

        return function()
            scope:doCleanup()
            Dependencies.GamePlayerState:set(previousGamePlayerState)
        end
    end
}
