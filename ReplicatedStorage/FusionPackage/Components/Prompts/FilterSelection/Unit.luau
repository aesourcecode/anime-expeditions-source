local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local PassiveStatusEffects = require(Package.Utils.PassiveStatusEffects)
local State = require(Package.State)
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local traits = scope:Computed(function(use, scope: typeof(scope))
        local Traits = Dependencies.Information.Traits.TraitData
        local values, icons, gradients = {}, {}, {}

        for trait, traitInfo in Traits do
            table.insert(values, trait)
            icons[trait] = traitInfo.Image
            gradients[trait] = Colors.Gradients[traitInfo.Rarity] or Colors.Gradients.Rare
        end
        table.sort(values, function(a, b)
            local infoA, infoB = peek(Traits[a]), peek(Traits[b])
            local chanceA = infoA.Chance or math.huge
            local chanceB = infoB.Chance or math.huge
            if chanceA ~= chanceB then
                return chanceA < chanceB
            end
            return a < b
        end)
        return {
            Values = values,
            Icons = icons,
            Gradients = gradients
        }
    end)
    local elements = scope:Computed(function(use, scope: typeof(scope))
        local Elements = use(Dependencies.Information.Elements) or {}
        local elements = Elements.ElementData or {}
        local values, gradients = {}, {}

        for element, elementInfo in elements do
            table.insert(values, element)
            gradients[element] = elementInfo.Gradient
        end
        table.sort(values)

        return {
            Values = values,
            Gradients = gradients
        }
    end)
    local archetypes = scope:Computed(function(use, scope: typeof(scope))
        local Archetypes = use(Dependencies.Information.Archetypes) or {}
        local archetypes = Archetypes.ArchetypeData or {}
        local values, gradients = {}, {}

        for archetype, archetypeInfo in archetypes do
            table.insert(values, archetype)
            gradients[archetype] = archetypeInfo.Gradient
        end
        table.sort(values)

        return {
            Values = values,
            Gradients = gradients
        }
    end)

    local effectsCategories = scope:Computed(function(use, scope: typeof(scope))
        local statusEffectList = Dependencies.Information.StatusEffects.Effects
        local keywords = Dependencies.Information.Keywords.Keywords
        local UnitData = use(Dependencies.UnitData) or {}
        local unitNames = {}

        local output = {
            StatusEffects = {
                Icons = {},
                Values = {},
                ValueDict = {},
                Gradients = {},
                DisplayNames = {}
            },
            Categories = {
                Values = {},
                ValueDict = {},
                Gradients = {},
                DisplayNames = {}
            }
        }

        for _, unitData in UnitData do
            local unitData = use(unitData) or {}
            local unitName = unitData.Asset
            unitNames[unitName] = true
        end
        for unitName in unitNames do
            local unitInfo = Dependencies.Information:GetAsset(unitName) or {}
            local upgradeInfo = unitInfo.UpgradeInfo or {}

            for _, upgradeStats in upgradeInfo do
                local statusEffects = upgradeStats.StatusEffects or {}
                local tags = upgradeStats.Tags or {}
                for _, passive in upgradeStats.Passives or {} do
                    for _, statusEffect in PassiveStatusEffects[passive] or {} do
                        output.StatusEffects.ValueDict[statusEffect] = true
                    end
                end

                for statusEffect in statusEffects do
                    output.StatusEffects.ValueDict[statusEffect] = true
                end
                for _, tag in tags do
                    local effectInfo = peek(statusEffectList[tag])
                    if effectInfo then
                        output.StatusEffects.ValueDict[tag] = true
                        continue
                    end

                    local keywordInfo = keywords[tag] or {}
                    local keywordType = keywordInfo.Type
                    if keywordType == "Category" then
                        output.Categories.ValueDict[tag] = true
                        continue
                    end
                end
            end
        end
        for statusEffect in output.StatusEffects.ValueDict do
            local effectInfo = peek(statusEffectList[statusEffect]) or {}
            output.StatusEffects.Gradients[statusEffect] = effectInfo.Gradient
            output.StatusEffects.Icons[statusEffect] = effectInfo.Icon
            output.StatusEffects.DisplayNames[statusEffect] = effectInfo.DisplayName or statusEffect
            table.insert(output.StatusEffects.Values, statusEffect)
        end
        for tag in output.Categories.ValueDict do
            local tagInfo = peek(keywords[tag]) or {}
            output.Categories.Gradients[tag] = tagInfo.Gradient
            output.Categories.DisplayNames[tag] = tagInfo.DisplayName or tag
            table.insert(output.Categories.Values, tag)
        end
        table.sort(output.Categories.Values)
        table.sort(output.StatusEffects.Values)
        return output
    end)

    return {
        SortBy = {
            DisplayName = "Sorter",
            Sorter = true,
            Values = { "Damage", "SPA", "Range", "Farm", "Cost", "Level", "Newest", "Oldest" },
            Icons = {
                Damage = Images.StatIcons.Damage,
                Range = Images.StatIcons.Range,
                SPA = Images.StatIcons.SPA
            },
            Gradients = {
                Damage = Colors.Gradients.DamageStat,
                Range = Colors.Gradients.RangeStat,
                SPA = Colors.Gradients.SPAStat
            },
            LayoutOrder = 1
        },
        Rarity = {
            DisplayName = "Rarity",
            Values = Dependencies.Information.OrderedRarities,
            MaxSelections = math.huge,
            LayoutOrder = 2
        },
        Element = {
            DisplayName = "Element",
            Values = scope:KeyOf(elements, "Values"),
            Gradients = scope:KeyOf(elements, "Gradients"),
            Icons = Images.ElementIcons,
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 3
        },
        Archetype = {
            DisplayName = "Archetype",
            Values = scope:KeyOf(archetypes, "Values"),
            Gradients = scope:KeyOf(archetypes, "Gradients"),
            Icons = Images.ArchetypeIcons,
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 4
        },
        Tag = {
            DisplayName = "Category",
            Values = scope:KeyOf(effectsCategories, "Categories", "Values"),
            Gradients = scope:KeyOf(effectsCategories, "Categories", "Gradients"),
            DisplayNames = scope:KeyOf(effectsCategories, "Categories", "DisplayNames"),
            MaxSelections = math.huge,
            LayoutOrder = 5
        },
        StatusEffect = {
            DisplayName = "Status Effect",
            Icons = scope:KeyOf(effectsCategories, "StatusEffects", "Icons"),
            Values = scope:KeyOf(effectsCategories, "StatusEffects", "Values"),
            Gradients = scope:KeyOf(effectsCategories, "StatusEffects", "Gradients"),
            DisplayNames = scope:KeyOf(effectsCategories, "StatusEffects", "DisplayNames"),
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 5
        },
        Extra = {
            DisplayName = "Extra",
            Values = {
                "Shiny",
                "Limited",
                "Favorited",
                "Locked",
                "Cosmetic",
                "InTrainingGrounds"
            },
            Icons = {
                Shiny = Images.Icons_26px.Shiny,
                Limited = Images.Icons_26px.Limited,
                Favorited = Images.Icons_26px.Star,
                Locked = Images.Icons_26px.Locked,
                Cosmetic = Images.Icons_26px.Sparkle,
                InTrainingGrounds = Images.Icons_26px.DualSwords
            },
            Gradients = {
                Shiny = Colors.Gradients.Gem,
                Limited = Colors.Gradients.Exclusive,
                Locked = Colors.Gradients.White,
                Favorited = Colors.Gradients.BrightYellow,
                Cosmetic = Colors.Gradients.BrightPurple,
                InTrainingGrounds = Colors.Gradients.TrainingGrounds
            },
            DisplayNames = {
                InTrainingGrounds = "Training"
            },
            MaxSelections = math.huge,
            LayoutOrder = 6
        },
        Trait = {
            DisplayName = "Trait",
            Values = scope:KeyOf(traits, "Values"),
            Gradients = scope:KeyOf(traits, "Gradients"),
            Icons = scope:KeyOf(traits, "Icons"),
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 7
        },
        DamageStat = {
            DisplayName = "Damage Potential",
            Values = { "F", "C", "B", "A", "S", "SS", "SSS", "Z" },
            MaxSelections = math.huge,
            LayoutOrder = 8
        },
        SPAStat = {
            DisplayName = "SPA Potential",
            Values = { "F", "C", "B", "A", "S", "SS", "SSS", "Z" },
            MaxSelections = math.huge,
            LayoutOrder = 9
        },
        RangeStat = {
            DisplayName = "Range Potential",
            Values = { "F", "C", "B", "A", "S", "SS", "SSS", "Z" },
            MaxSelections = math.huge,
            LayoutOrder = 10
        }
    }
end
