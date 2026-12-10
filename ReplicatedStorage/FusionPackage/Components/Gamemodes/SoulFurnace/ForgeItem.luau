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
    GameShopItemProcessor = require(Package.Components.Processors.GameShopItem),
    ForgeProgress = require(script.Parent.ForgeProgress),
    ForgeAutoPriorityButton = require(script.Parent.ForgeAutoPriorityButton)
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
    -- Boost cards only: the boost bought so far, e.g. "+03%".
    BoostText: Fusion.UsedAs<string?>?,
    -- Auto-forge priority map from SoulFurnace wallet: { [recipeId]: number }.
    AutoForgePriorities: Fusion.UsedAs<{ [string]: number }?>?,
    MaxAutoForgePriority: Fusion.UsedAs<number?>?,
    OnForge: ((recipeId: string) -> ())?,
    LayoutOrder: Fusion.UsedAs<number>?
}

local UNAVAILABLE_TEXT: { [string]: string } = {
    NoUnits = "Place a unit first",
    NoEnemies = "No enemies on the map",
    NoUnprotectedUnits = "All your units are protected",
    HotbarFull = "Free a hotbar slot",
    NoInventoryUnits = "No inventory units",
    FinalBossActive = "Final boss already active",
    FinalBossDefeated = "Final boss defeated",
    PathLimit = "Path limit reached",
    QueueFull = "Forge queue full",
    BoostCapped = "Boost already maxed",
    MatchInactive = "Match inactive",
    MissingEquipment = "Equipment unavailable",
    EquipmentInventoryFull = "Equipment inventory full",
    EquipmentNotConfigured = "Equipment stats pending",
    NoUnitsAvailable = "No units available",
    MissingTrait = "Trait tome unavailable"
}

local function withoutTargetLabel(text: string?): string?
    if text == nil then
        return nil
    end
    local cleaned = string.gsub(text, "%s*%([Ss][Ee][Ll][Ff]%)", "")
    cleaned = string.gsub(cleaned, "%s*%([Gg][Ll][Oo][Bb][Aa][Ll]%)", "")
    return cleaned
end

-- Utils.overlay is annotated as returning Color3, but returns a ColorSequence for a
-- gradient input.
const GRADIENT = (Utils.overlay(Colors.Gradients.FireGradient) :: any) :: ColorSequence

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
        return forge.SecondsLeft
    end)
    local status = scope:Computed(function(use)
        local info = use(props.Info)
        if not info then
            return "Unavailable"
        elseif use(props.HeatLevel) < (info.RequiredHeat or 0) then
            return "Locked"
        elseif info.Available == false and info.DisabledReason ~= "InsufficientSouls" then
            return "Unavailable"
        elseif info.Available == false or not use(shopItemStates.HasSufficientCurrency) then
            return "Insufficient"
        end
        return "Available"
    end)
    local isForgeable = scope:IsEqual(status, "Available")
    -- A forging card can still be bought again; the purchase joins the queue.
    local tagStatus = scope:Computed(function(use): string?
        local status = use(status)
        if use(endsIn) then
            return "Forging"
        elseif status == "Locked" or status == "Unavailable" then
            return status
        end
        return nil
    end)
    -- Each click queues one, so the card buys straight away without the shop's amount
    -- prompt.
    local itemStates = Utils.merge(shopItemStates, {
        DisplayName = scope:Computed(function(use)
            local info = use(props.Info)
            if info and info.Category == "MythicTraits" then
                return info.DisplayName
            end
            return withoutTargetLabel(use(shopItemStates.DisplayName))
        end),
        Description = scope:Computed(function(use): string?
            local info = use(props.Info)
            local description = withoutTargetLabel(use(shopItemStates.Description))
            -- Trait tomes share the ExpeditionTome template ("Apply the %s trait...");
            -- other descriptions can hold a literal %.
            local trait = info and info.Data and info.Data.Trait
            if trait and description then
                return string.format(description, trait)
            end
            return description
        end),
        Purchasable = isForgeable,
        PurchasableAmount = scope:Computed(function(use)
            return if use(isForgeable) then 1 else 0
        end),
        HasInsufficientSpace = false
    })
    local tagText = scope:Computed(function(use): string?
        local status = use(tagStatus)
        if status == "Locked" then
            return `Needs {use(requiredHeat)} Heat Bars`
        elseif status == "Forging" then
            local seconds = use(endsIn) or 0
            return string.format("Forging %d:%02d", seconds // 60, seconds % 60)
        elseif status == "Unavailable" then
            local info = use(props.Info)
            local reason: string = if info then info.DisabledReason or "" else ""
            return UNAVAILABLE_TEXT[reason] or "Currently unavailable"
        end
        return nil
    end)

    -- Functions
    local function forge()
        local onForge = props.OnForge
        if not peek(isForgeable) or not onForge then
            return
        end
        onForge(peek(recipeId))
    end

    -- Boost counter on the icon's bottom-left corner. It lives inside the icon so it
    -- follows the hover animation.
    local boostTag: Fusion.Child = scope:Computed(function(use, scope: typeof(scope)): Fusion.Child
        local text = use(props.BoostText)

        return {
            Tag = if text
                then scope:DarkTag({
                    Position = UDim2.new(0, -8, 1, -8),
                    AnchorPoint = Vector2.new(0, 0.5),
                    Text = text,
                    TextSize = 16,
                    VerticalPadding = UDim.new(0, 4),
                    HorizontalPadding = UDim.new(0, 10),
                    ZIndex = 200
                })
                else nil
        }
    end)

    -- Status tag on the card's top edge.
    local overlay: Fusion.Child = scope:Computed(function(use, scope: typeof(scope)): Fusion.Child
        local status = use(tagStatus)

        return {
            Status = if status
                then scope:DarkTag({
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
                                Progress = scope:ForgeProgress(endsIn, duration),
                                UseSpring = false,
                                Gradient = GRADIENT,
                                Divisions = 0,
                                IdleShine = false,
                                LayoutOrder = 10
                            })
                            else nil
                    }
                })
                else nil
        }
    end)

    local isRepeatable = scope:Computed(function(use)
        local info = use(props.Info)
        return info == nil or info.Repeatable ~= false
    end)
    local autoForgePriority = scope:Computed(function(use): number?
        local id = use(recipeId)
        local priorities = use(props.AutoForgePriorities)
        if not id or not priorities then
            return nil
        end
        return priorities[id]
    end)
    local buyAccessory: Fusion.Child = scope:Computed(function(use, scope: typeof(scope)): Fusion.Child
        if not use(isRepeatable) then
            return nil
        end
        return scope:ForgeAutoPriorityButton({
            RecipeId = recipeId,
            Priority = autoForgePriority,
            MaxPriority = props.MaxAutoForgePriority
        })
    end)

    return scope:ShopItem({
        Size = UDim2.fromScale(1, 1),
        ItemStates = itemStates,
        OnPurchase = forge,
        LayoutOrder = props.LayoutOrder,

        IconContent = boostTag,
        Overlay = overlay,
        BuyAccessory = buyAccessory
    })
end
