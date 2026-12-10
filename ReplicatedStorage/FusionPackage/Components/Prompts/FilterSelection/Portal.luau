local Package = script:FindFirstAncestor("FusionPackage")

local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local innerScope = Fusion.innerScope

local Portals = Dependencies.Information.Portals
local Components = {}

return function(scope: Fusion.Scope)
    local scope = innerScope(scope, Fusion, State, Components)

    local portalInventory = Dependencies.PortalData
    local portalDict = scope:Computed(function(use, scope: typeof(scope))
        local portalInventory = use(portalInventory) or {}
        local output = {}

        for portalId, portalData in portalInventory do
            local portalData = use(portalData) or {}
            output[portalData.Asset] = true
        end
        return output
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
    local gameModifiers = scope:Computed(function(use, scope: typeof(scope))
        local portalDict = use(portalDict) or {}
        local valueDict, values = {}, {}
        local displayNames = {}

        for portalName in portalDict do
            local portalInfo = Portals.List[portalName]
            if not portalInfo then
                continue
            end

            local possibleModifiers = portalInfo.PossibleModifiers
            for _, gameModifier in possibleModifiers do
                if valueDict[gameModifier] then
                    continue
                end

                local modifierInfo = Dependencies.Information.GameModifiers.List[gameModifier]
                if not modifierInfo then
                    continue
                end

                valueDict[gameModifier] = true
                displayNames[gameModifier] = modifierInfo.DisplayName
                table.insert(values, gameModifier)
            end
        end
        table.sort(values)

        return {
            Values = values,
            DisplayNames = displayNames
        }
    end)

    -- PortalTier
    local tiers = {
        Values = {},
        DisplayNames = {}
    }
    for tier = 1, Portals.MaxTier do
        table.insert(tiers.Values, tier)
        table.insert(tiers.DisplayNames, `Tier {tier}`)
    end
    table.insert(tiers.Values, "Secret")

    return {
        PortalTier = {
            DisplayName = "Portal Tier",
            Values = tiers.Values,
            DisplayNames = tiers.DisplayNames,
            MaxSelections = math.huge,
            LayoutOrder = 2
        },
        PortalElement = {
            DisplayName = "Element",
            Values = scope:KeyOf(elements, "Values"),
            Gradients = scope:KeyOf(elements, "Gradients"),
            Icons = Images.ElementIcons,
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 3
        },
        PortalArchetype = {
            DisplayName = "Archetype",
            Values = scope:KeyOf(archetypes, "Values"),
            Gradients = scope:KeyOf(archetypes, "Gradients"),
            Icons = Images.ArchetypeIcons,
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 4
        },
        PortalModifier = {
            DisplayName = "Game Modifier",
            Values = scope:KeyOf(gameModifiers, "Values"),
            DisplayNames = scope:KeyOf(gameModifiers, "DisplayNames"),
            Gradients = Constants.ModifierGradients,
            Icons = Images.ModifierIcons,
            IconSize = UDim2.fromOffset(40, 40),
            MaxSelections = math.huge,
            LayoutOrder = 5
        }
        -- Extra = { DisplayName = "Extra", Values = {"Locked", "Favorited"}, Icons = {
        -- Favorited = Images.Icons_26px.Star, Locked = Images.Icons_26px.Locked, },
        -- Gradients = { Favorited = Colors.Gradients.BrightYellow, Locked =
        -- Colors.Gradients.White, }, MaxSelections = math.huge, LayoutOrder = 4, },
    }
end
