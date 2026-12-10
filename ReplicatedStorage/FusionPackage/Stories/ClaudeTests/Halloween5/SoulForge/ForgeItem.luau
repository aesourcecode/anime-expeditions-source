-- Soul Furnace forge card: the team's Shop.ShopItem, with a status tag for the heat gate,
-- forging timer and can't-buy reasons.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Bar = require(Package.Components.Base.Bar),
    DarkTag = require(Package.Components.Labels.DarkTag),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ShopItem = require(Package.Components.Shop.ShopItem),
    GameShopItemProcessor = require(Package.Components.Processors.GameShopItem)
}

export type Properties = {
    ShopStates: any,
    -- The forge shop item: Name (asset), Price, Currency, RecipeId, Duration,
    -- RequiredHeat, Available, DisabledReason.
    Info: Fusion.UsedAs<any>,
    Index: Fusion.UsedAs<number>,
    HeatLevel: Fusion.UsedAs<number>,
    -- The player's current forge job, if any.
    Forge: Fusion.UsedAs<any>,
    GameTime: Fusion.UsedAs<number?>,
    OnForge: ((recipeId: string) -> ())?,
    LayoutOrder: Fusion.UsedAs<number>?
}

local UNAVAILABLE_TEXT = {
    NoUnits = "Place a unit first",
    NoEnemies = "No enemies on the map",
    NoUnprotectedUnits = "All your units are protected",
    HotbarFull = "Free a hotbar slot",
    NoInventoryUnits = "No inventory units",
    FinalBossActive = "Final boss already active",
    FinalBossDefeated = "Final boss defeated",
    PathLimit = "Path limit reached",
    MatchInactive = "Match inactive",
    MissingEquipment = "Equipment unavailable",
    EquipmentNotConfigured = "Equipment stats pending",
    NoUnitsAvailable = "No units available"
}

const GRADIENT = Utils.overlay(Colors.Gradients.FireGradient)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Recipe
    local shopItemStates = scope:GameShopItemProcessor({
        ShopStates = props.ShopStates,
        Info = props.Info,
        Index = props.Index
    })
    local recipeId = scope:KeyOf(props.Info, "RecipeId")
    local duration = scope:KeyOf(props.Info, "Duration")
    local requiredHeat = scope:KeyOf(props.Info, "RequiredHeat")

    -- States
    local endsIn = scope:Computed(function(use): number?
        local forge = use(props.Forge)
        if not forge or forge.RecipeId ~= use(recipeId) then
            return nil
        end
        return math.max(math.ceil(forge.ReadyAt - (use(props.GameTime) or forge.StartedAt)), 0)
    end)
    local status = scope:Computed(function(use)
        local info = use(props.Info)
        if not info then
            return "Unavailable"
        elseif use(props.HeatLevel) < (info.RequiredHeat or 0) then
            return "Locked"
        elseif use(endsIn) then
            return "Forging"
        elseif use(props.Forge) then
            return "Busy"
        elseif info.Available == false and info.DisabledReason ~= "InsufficientSouls" then
            return "Unavailable"
        elseif info.Available == false or not use(shopItemStates.HasSufficientCurrency) then
            return "Insufficient"
        end
        return "Available"
    end)
    local isForgeable = scope:IsEqual(status, "Available")
    -- One forge at a time, so the card buys straight away without the shop's amount
    -- prompt.
    local itemStates = Utils.merge(shopItemStates, {
        Purchasable = isForgeable,
        PurchasableAmount = scope:Computed(function(use)
            return if use(isForgeable) then 1 else 0
        end),
        HasInsufficientSpace = false
    })
    local tagText = scope:Computed(function(use): string?
        local status = use(status)
        if status == "Locked" then
            return `Needs {use(requiredHeat)} Heat Bars`
        elseif status == "Forging" then
            local seconds = use(endsIn) or 0
            return string.format("Forging %d:%02d", seconds // 60, seconds % 60)
        elseif status == "Unavailable" then
            local info = use(props.Info)
            return (info and UNAVAILABLE_TEXT[info.DisabledReason or ""]) or "Currently unavailable"
        end
        return nil
    end)

    -- Functions
    local function forge()
        if not peek(isForgeable) or not props.OnForge then
            return
        end
        props.OnForge(peek(recipeId))
    end

    return scope:ShopItem({
        Size = UDim2.fromScale(1, 1),
        ItemStates = itemStates,
        OnPurchase = forge,
        LayoutOrder = props.LayoutOrder,

        Overlay = scope:Computed(function(use, scope: typeof(scope))
            local status = use(status)
            if status == "Available" or status == "Busy" or status == "Insufficient" then
                return nil
            end

            return scope:DarkTag({
                Position = UDim2.fromScale(0.5, 0),
                AnchorPoint = Vector2.new(0.5, 0.5),
                FillDirection = if status == "Forging"
                    then Enum.FillDirection.Vertical
                    else Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 6),
                Text = tagText,
                TextSize = 18,
                VerticalPadding = UDim.new(0, 6),
                HorizontalPadding = UDim.new(0, 14),
                ZIndex = 200,

                Content = {
                    Icon = if status == "Locked"
                        then scope:Icon_26px({
                            Size = UDim2.fromOffset(22, 22),
                            Icon = Images.Icons_26px.Locked,
                            LayoutOrder = -1
                        })
                        else nil,
                    Progress = if status == "Forging"
                        then scope:Bar({
                            Size = UDim2.fromOffset(140, 10),
                            Progress = scope:Computed(function(use)
                                local total = math.max(use(duration) or 0, 1)
                                return math.clamp(1 - (use(endsIn) or 0) / total, 0, 1)
                            end),
                            Gradient = GRADIENT,
                            Divisions = 0,
                            IdleShine = false,
                            LayoutOrder = 10
                        })
                        else nil
                }
            })
        end)
    })
end
