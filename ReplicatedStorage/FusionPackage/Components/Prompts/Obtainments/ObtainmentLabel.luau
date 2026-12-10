local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    StyledBlock = require(Package.Components.Base.StyledBlock),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    SplitTextLabel = require(Package.Components.Base.SplitTextLabel),
    ObtainmentProcessors = require(Package.Components.Base.SplitTextLabel.Processors.ObtainmentProcessors),
    ShopDataProcessor = require(Package.Components.Processors.ShopData),
    BannerProcessor = require(Package.Components.Processors.Banner),
    BattlepassProcessor = require(Package.Components.Processors.Battlepass),
    TournamentProcessor = require(Package.Components.Processors.Tournament),
    EventProcessor = require(Package.Components.Processors.Event),
    MapProcessor = require(Package.Components.Processors.Map),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    ProductProcessor = require(Package.Components.Processors.Asset.Product),
    RewardCalendarProcessor = require(Package.Components.Processors.RewardCalendar)
}
type ObtainmentInfo = {
    Type: string,
    Amount: number?,

    -- GameDrop
    Gamemode: string?,
    MapName: string?,
    ActName: string?,
    Difficulty: string?,
    Chance: string?,
    Pity: string?,
    Host: boolean?,

    -- EnemyDrop
    EnemyName: string?,

    -- Challenge
    ChallengeType: string?,
    ChallengeTypes: { string }?,

    -- Shop
    Shop: string?,
    ShopKey: string?,
    Currency: string?,
    Price: number?,

    -- Banner
    Banner: string?,

    -- Evolution
    UnitName: string?,
    PrimaryAsset: string?,
    RequiredAssets: { string }?,

    -- Crafting
    CraftingStations: { string }?,
    -- PrimaryAsset: string?,

    -- Battlepass
    Season: string?,

    -- Tournament
    Tournament: string?,
    TournamentType: string?,
    -- Season: number?,

    -- Quest
    QuestCategory: string?,
    QuestName: string?,

    -- Product
    Product: string?,

    -- EventReward
    Event: string?,

    -- Calendar
    Calendar: string?,
    Day: number?,

    -- Lootbox
    Asset: string?,
    -- Chance: number?, Pity: number?,

    -- PortalDrop
    PortalName: string?,
    PortalTiers: string?
}
export type Properties = StyledBlock.Properties & {
    ObtainmentInfo: Fusion.UsedAs<{}>
}
local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 64),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 8)
}

local formatters = {
    Chance = function(toConcat: { string }, info: ObtainmentInfo)
        if info.Chance and info.Chance < 100 then
            if info.Pity then
                table.insert(toConcat, `({info.Chance}% Chance, {info.Pity} Pity)`)
            else
                table.insert(toConcat, `({info.Chance}% Chance)`)
            end
        end
        if info.Host ~= nil then
            if info.Host then
                table.insert(toConcat, `(Host Only)`)
            else
                table.insert(toConcat, `(Non-Host Only)`)
            end
        end
        return toConcat
    end
}

local infoProcessors = {
    GameDrop = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        local mapStates = scope:MapProcessor(info)

        return scope:Computed(function(use, scope: typeof(scope))
            local mapDisplayName = use(mapStates.DisplayName)

            local actName = use(mapStates.ActName)
            local difficulty = use(mapStates.Difficulty)
            local toConcat = {}

            if mapDisplayName then
                if actName then
                    table.insert(toConcat, `{actName} of`)
                end
                if info.Gamemode and info.MapName then
                    table.insert(toConcat, `${info.Gamemode}{info.MapName}`)
                else
                    table.insert(toConcat, mapDisplayName)
                end
            end
            if info.Gamemode then
                if mapDisplayName then
                    table.insert(toConcat, `(${info.Gamemode})`)
                elseif Dependencies.Information:GetAssetType(info.Gamemode) == "Rift" then
                    if info.Gamemode == "KaijuEventRift" then
                        table.insert(toConcat, `Helicopter may appear after completing $Rift_{info.Gamemode}`)
                    end
                else
                    table.insert(toConcat, `${info.Gamemode} stages`)
                end
            end
            if difficulty then
                table.insert(toConcat, `on {difficulty} Mode`)
            end
            formatters.Chance(toConcat, info)
            return table.concat(toConcat, " ")
        end)
    end,
    EnemyDrop = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        local mapStates = scope:MapProcessor(info)

        return scope:Computed(function(use, scope: typeof(scope))
            local mapDisplayName = use(mapStates.DisplayName)

            local actName = use(mapStates.ActName)
            local difficulty = use(mapStates.Difficulty)
            local toConcat = {}

            local enemyKey = string.gsub(info.EnemyName, " ", "")
            table.insert(toConcat, `Drops from ${enemyKey} in`)

            if info.Gamemode == "Challenge" then
                table.insert(toConcat, `{info.ChallengeType} ${info.Gamemode} stages`)
            else
                if mapDisplayName then
                    if actName then
                        table.insert(toConcat, `{actName} of`)
                    end
                    if info.Gamemode and info.MapName then
                        table.insert(toConcat, `${info.Gamemode}{info.MapName}`)
                    else
                        table.insert(toConcat, mapDisplayName)
                    end
                end
                if info.Gamemode then
                    if mapDisplayName then
                        table.insert(toConcat, `(${info.Gamemode})`)
                    else
                        table.insert(toConcat, `${info.Gamemode} stages`)
                    end
                end
                if difficulty then
                    table.insert(toConcat, `on {difficulty} Mode`)
                end
                if info.Chance and info.Chance < 100 then
                    if info.Pity then
                        table.insert(toConcat, `({info.Chance}% Chance, {info.Pity} Pity)`)
                    else
                        table.insert(toConcat, `({info.Chance}% Chance)`)
                    end
                end
            end
            return table.concat(toConcat, " ")
        end)
    end,
    ChallengeTypes = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)
        local typeConcat = table.concat(info.ChallengeTypes or {}, ", ")
        return `$Challenge stages ({typeConcat})`
    end,
    Shop = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        local shopStates = scope:ShopDataProcessor({
            DataKey = info.Shop,
            ShopKey = info.ShopKey
        })

        return scope:Computed(function(use, scope: typeof(scope))
            local shopName = use(shopStates.Name)
            local toConcat = {}

            table.insert(toConcat, `Purchasable from {shopName}`)

            if info.Currency then
                table.insert(toConcat, `(${info.Currency})`)
            end
            return table.concat(toConcat, " ")
        end)
    end,
    Banner = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        return scope:Computed(function(use, scope: typeof(scope))
            local toConcat = {}

            table.insert(toConcat, `Summonable from $Banner_{info.Banner}`)

            if info.Chance then
                table.insert(toConcat, `({info.Chance}% Chance)`)
            end
            return table.concat(toConcat, " ")
        end)
    end,
    Evolution = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)
        local toConcat = { `Evolvable from ${info.UnitName}` }

        local requiredAssets = info.RequiredAssets or (if info.PrimaryAsset then { info.PrimaryAsset } else {})
        local formatted = {}
        for _, assetName in requiredAssets do
            table.insert(formatted, `${assetName}`)
        end
        if #formatted > 0 then
            table.insert(toConcat, `using {table.concat(formatted, ", ")}`)
        end
        return table.concat(toConcat, ", ")
    end,
    CraftingStations = function(_, info: ObtainmentInfo)
        local craftingStations = info.CraftingStations or {}
        local formatted = {}

        for _, craftingStation in craftingStations do
            if craftingStation == "Crafting" then
                table.insert(formatted, "Crafting Station ($Area_Crafting)")
            elseif craftingStation == "Armory Forge" then
                table.insert(formatted, "Armory Forge ($Area_Expedition)")
            end
        end
        if info.PrimaryAsset then
            table.insert(formatted, `using ${info.PrimaryAsset}`)
        end
        return `Craftable at {table.concat(formatted, ", ")}`
    end,
    Index = function(_, _)
        return "$Area_Index Reward"
    end,
    Battlepass = function(scope: Fusion.Scope, info: ObtainmentInfo)
        if info.Season == "SummerFishingEvent" then
            return "Fishing Milestones Reward"
        end

        local scope = innerScope(scope, Fusion, State, Components)

        local battlepassStates = scope:BattlepassProcessor({
            DataKey = info.Season
        })

        return scope:Output(string.format, "%s Battlepass Reward", battlepassStates.Name)
    end,
    Tournament = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        if info.TournamentType then
            return `$Tournament Reward ({info.TournamentType})`
        end

        local tournamentStates = scope:TournamentProcessor({
            TournamentId = info.Tournament,
            Season = info.Season
        })
        return scope:Computed(function(use, scope: typeof(scope))
            local tournamentName = use(tournamentStates.TournamentName)
            local seasonDisplay = use(tournamentStates.DisplaySeason)
            return `{tournamentName} Season {seasonDisplay} Leaderboard Reward`
        end)
    end,
    Quest = function(_, info: ObtainmentInfo)
        if string.find(info.QuestCategory, "Achievement") then
            return `${info.QuestCategory}{info.QuestName} Achievement Reward`
        end
        if info.QuestName then
            return `${info.QuestCategory}{info.QuestName} Quest Reward`
        else
            return `$QuestCategory_{info.QuestCategory} Quests Reward`
        end
    end,
    EventReward = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        local eventStates = scope:EventProcessor({
            EventId = info.Event
        })
        return scope:Computed(function(use, scope: typeof(scope))
            local timerText = use(eventStates.TimerText)
            return `$Event_{info.Event} Reward (Event, {timerText})`
        end)
    end,
    Product = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        local productStates = scope:ProductProcessor({
            Asset = info.Product
        })

        return scope:Computed(function(use, scope: typeof(scope))
            local displayName = use(productStates.DisplayName)
            return `{displayName} (Store Product)`
        end)
    end,
    Calendar = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)

        local calendarStates = scope:RewardCalendarProcessor(info)

        return scope:Computed(function(use, scope: typeof(scope))
            local displayName = use(calendarStates.Name)
            return `{displayName} Calendar Reward (Day #{info.Day})`
        end)
    end,
    Lootbox = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)
        local toConcat = { `${info.Asset} Reward` }

        if info.Chance and info.Chance < 100 then
            if info.Pity then
                table.insert(toConcat, `({info.Chance}% Chance, {info.Pity} Pity)`)
            else
                table.insert(toConcat, `({info.Chance}% Chance)`)
            end
        end
        return table.concat(toConcat, " ")
    end,
    StoreReward = function(scope: Fusion.Scope, info: ObtainmentInfo)
        return "Purchasable in the Store"
    end,
    AFKChamber = function(_, info: ObtainmentInfo)
        return `Drops from $Area_AFKChamber`
    end,
    Text = function(_, info: ObtainmentInfo)
        return info.Text
    end,
    PortalDrop = function(scope: Fusion.Scope, info: ObtainmentInfo)
        local scope = innerScope(scope, Fusion, State, Components)
        local toConcat = {}

        local portalName = info.PortalName or ""
        if info.PortalTier then
            table.insert(toConcat, `$Portal{portalName}{info.PortalTier}`)
            formatters.Chance(toConcat, info)
        else
            table.insert(toConcat, `$Portal{portalName}`)

            if info.PortalTiers then
                table.insert(toConcat, Utils.transparency(`(Tier {table.concat(info.PortalTiers, ", ")})`, 0.5))
            else
                formatters.Chance(toConcat, info)
            end
        end
        return table.concat(toConcat, " ")
    end
}
return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local obtainmentInfo = props.ObtainmentInfo
    local text = scope:Flatten(scope:Computed(function(use, scope: typeof(scope))
        local obtainmentInfo = use(obtainmentInfo) or {}
        local processor = infoProcessors[obtainmentInfo.Type]
        if not processor then
            return
        end

        local success, result = pcall(processor, scope, obtainmentInfo)
        if success then
            return result
        else
            warn(result)
        end
    end))

    return scope:DarkGrayBlock(Utils.merge(props, {
        Content = {
            props.Content,

            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 18),
                PaddingRight = UDim.new(0, 18)
            },
            scope:SplitTextLabel({
                AutomaticSize = Enum.AutomaticSize.Y,
                Text = text,
                TextSize = 20,
                TextTransparency = 0.25,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextWrapped = true,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                Processors = scope:ObtainmentProcessors(props),

                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
