local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
local Components = {
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    FormattedStat = require(Package.Components.Processors.String.FormattedStat)
}

type Properties = Block.Properties & {
    BuildingStates: ExpeditionBuildingProcessor.State,
    Title: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    DisplayedStats: Fusion.UsedAs<{ string }>?,
    PreviewNext: Fusion.UsedAs<boolean>?
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    Title = "Upgrade Additions",
    Padding = UDim.new(0, 8),
    DisplayedStats = {
        "SecondsPerFuel",
        "ExpRate",
        "WorthinessRate",
        "TimePerTick",
        "MaxUnits",
        "ExtraBrokenEquipmentChance"
    }
}
local AdditionDisplayText = {
    StatChange = "Improved Stats",
    RewardChange = "Improved Reward Rates",
    TreeUpgrades = "New Research Tree Upgrades",
    ResearchProjects = "New Research Projects",
    MaxUnits = "Max Units",
    MaxLegendary = "Max Legendaries",
    MaxSecrets = "Max Secrets",
    MaxUniqueSecrets = "Max Unique Secrets",
    MaxMythic = "Max Mythics",
    ExpeditionShop = "New Items in Stock",
    ShopPrices = "Lower Item Prices",
    ShopRestock = "Faster Shop Restocks",

    -- Functions
    RerollEquipment = "Reroll Equipment",
    ForgeEquipment = "Forge Equipment",
    ScrapEquipment = "Scrap Equipment",
    RerollQuest = "Reroll Quests"
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local buildingStates: ExpeditionBuildingProcessor.State = props.BuildingStates
    local buildingStats = scope:Output(Utils.merge, buildingStates.Info, buildingStates.UpgradeInfo)
    local nextBuildingStats = scope:Output(Utils.merge, buildingStates.Info, buildingStates.NextUpgradeInfo)
    local functions = scope:KeyOf(buildingStates.Info, "Functions")

    local hasRewardChange = scope:Computed(function(use, scope: typeof(scope))
        local buildingStats = use(buildingStats) or {}
        local nextBuildingStats = use(nextBuildingStats) or {}

        local rewardsPerFuel = buildingStats.RewardsPerFuel or {}
        local nextRewardsPerFuel = nextBuildingStats.RewardsPerFuel or {}
        local output = {}

        for index, nextEntry in nextRewardsPerFuel do
            local rewardEntry = rewardsPerFuel[index] or {}
            local amount = rewardEntry.Amount or 0
            local nextAmount = nextEntry.Amount or 0

            if type(amount) == "table" then
                amount = amount[1]
            end
            if type(nextAmount) == "table" then
                nextAmount = nextAmount[1]
            end
            if amount ~= nextAmount then
                return true
            end

            local chance = rewardEntry.Chance or 0
            local nextChance = nextEntry.Chance or 0

            if type(chance) == "table" then
                chance = chance[1]
            end
            if type(nextChance) == "table" then
                nextChance = nextChance[1]
            end
            if chance ~= nextChance then
                return true
            end
        end
        return false
    end)
    local changedStats = scope:Computed(function(use, scope: typeof(scope))
        local buildingStats = use(buildingStats) or {}
        local nextBuildingStats = use(nextBuildingStats) or {}
        local output = {}

        for _, stat in props.DisplayedStats do
            local value = buildingStats[stat] or 0
            local nextValue = nextBuildingStats[stat] or 0

            if value ~= nextValue then
                output[stat] = nextValue - value
            end
        end
        return output
    end)
    local newFunctions = scope:Computed(function(use, scope: typeof(scope))
        local upgrade = use(buildingStates.NextUpgrade) or 0
        local functions = use(functions) or {}
        local output = {}

        for functionName, functionInfo in functions do
            local requiredUpgrade = functionInfo.RequiredUpgrade or 0

            if requiredUpgrade == upgrade then
                output[functionName] = functionInfo
            end
        end
        return output
    end)

    local treeUpgrades = scope:KeyOf(buildingStates.Info, "Tree", "UpgradeInfo")
    local hasTreeUpgrades = scope:Computed(function(use, scope: typeof(scope))
        local nextUpgradeInfo = use(buildingStates.NextUpgradeInfo) or {}
        if nextUpgradeInfo.TreeUpgrades then
            return true
        end

        local nextUpgrade = use(buildingStates.NextUpgrade)
        if not nextUpgrade then
            return false
        end

        for _, upgradeInfo in use(treeUpgrades) or {} do
            if upgradeInfo.RequiredBuildingUpgrade == nextUpgrade then
                return true
            end
        end
        return false
    end)
    local hasProjects = scope:IsValid(scope:KeyOf(buildingStates.Info, "Projects"))
    local info = scope:KeyOf(buildingStates.NextUpgradeInfo, "Info")

    local additions = scope:Computed(function(use, scope: typeof(scope))
        local buildingName = use(buildingStates.Building)
        local changedStats = use(changedStats)
        local newFunctions = use(newFunctions)
        local info = use(info) or {}
        local output = {}

        for functionName, functionInfo in newFunctions do
            table.insert(output, { Type = "Function", Addition = functionName })
        end
        if use(hasTreeUpgrades) then
            table.insert(output, { Addition = "TreeUpgrades" })
        end
        if use(hasProjects) then
            table.insert(output, { Addition = "ResearchProjects" })
        end
        if use(hasRewardChange) then
            table.insert(output, { Addition = "RewardChange" })
        end
        for stat, statChange in changedStats do
            table.insert(output, { Type = "StatChange", Addition = stat, Value = statChange })
        end
        for key, value in info do
            table.insert(output, { Addition = key, Value = value })
        end
        if buildingName == "ExpeditionShop" then
            table.insert(output, { Addition = "ExpeditionShop" })

            local nextUpgrade = use(buildingStates.NextUpgrade)
            if nextUpgrade == 2 or nextUpgrade == 3 then
                table.insert(output, { Addition = "ShopPrices" })
                table.insert(output, { Addition = "ShopRestock" })
            end
        end
        table.sort(output, function(a, b)
            local additionA, additionB = a.Addition, b.Addition

            if additionA ~= additionB then
                return additionA < additionB
            end
            return tostring(a) < tostring(b)
        end)
        return output
    end)
    local additionCount = scope:Length(additions)

    -- Styling
    local gradient = props.Gradient

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Title = scope:GlowTextLabel({
                AutomaticSize = Enum.AutomaticSize.XY,
                Text = props.Title,
                TextSize = 20,
                TextGradient = gradient,
                GradientRotation = 90,
                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
            }),
            scope:DarkGrayVirtualScroller({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ItemHeight = 36,
                ItemPadding = 4,
                ItemCount = additionCount,
                LayoutOrder = 10,

                RenderItem = function(scope: typeof(scope), index: Fusion.UsedAs<number>)
                    local additionInfo = scope:KeyOf(additions, index)
                    local addition = scope:KeyOf(additionInfo, "Addition")
                    local additionType = scope:KeyOf(additionInfo, "Type")
                    local additionValue = scope:KeyOf(additionInfo, "Value")
                    local displayName = scope:Switch(addition)(AdditionDisplayText, addition)

                    return scope:DarkGrayBlock({
                        Size = UDim2.new(1, 0, 0, 36),
                        AutomaticSize = Enum.AutomaticSize.None,
                        StrokeTransparency = 1,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        CornerRadius = UDim.new(0, 6),

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:Computed(function(use, scope: typeof(scope))
                                if use(additionType) == "StatChange" then
                                    local displayName = scope:Switch(addition)(Constants.StatDisplayNames, addition)
                                    local formattedValue = scope:FormattedStat({
                                        Stat = addition,
                                        Value = additionValue
                                    })

                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Computed(function(use, scope: typeof(scope))
                                            local displayName = use(displayName)
                                            local formattedValue = use(formattedValue)
                                            local value = use(additionValue) or 0
                                            local prefix = if value >= 0 then "+" else ""
                                            return `{prefix}{formattedValue} {displayName}`
                                        end),
                                        TextSize = 20,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true
                                    })
                                else
                                    return scope:StyledTextLabel({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        Text = scope:Switch(additionType)({
                                            Default = scope:Computed(function(use, scope: typeof(scope))
                                                local displayName = use(displayName)
                                                local value = use(additionValue)

                                                if type(value) == "number" then
                                                    return `+{value} {displayName}`
                                                end
                                                return displayName
                                            end),
                                            Function = scope:Output(
                                                string.format,
                                                `New Function: {Utils.weight(Utils.transparency("%s", 0), "ExtraBold")}`,
                                                displayName
                                            ),
                                            StatChange = scope:Computed(function(use, scope: typeof(scope))
                                                local stat = use(addition)
                                                local value = use(additionValue)
                                            end)
                                        }),
                                        TextSize = 20,
                                        TextTransparency = 0.25,
                                        TextXAlignment = Enum.TextXAlignment.Left,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        TextWrapped = true
                                    })
                                end
                            end)
                        }
                    })
                end,
                [Children] = scope:New "UIFlexItem" {
                    FlexMode = Enum.UIFlexMode.Fill
                }
            })
        }
    }))
end
