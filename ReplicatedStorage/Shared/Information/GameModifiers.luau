local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Images = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Images"))

export type GameModifierInfo = {
    DisplayName: string?,
    Icon: string?,
    Description: string?,
    DefaultValue: any,
    Hidden: boolean?,
    MovespeedRelated: boolean? -- counts for Enemy.HasModifierFlag, like the enemy modifier flag
}

local Modifiers = {}

function Modifiers:GetBlacklistedPool(blacklist: { string }?)
    local blacklist = blacklist or {}
    local output = {}

    for modifier, modifierInfo in Modifiers.List do
        if table.find(blacklist, modifier) then
            continue
        end
        if modifierInfo.Hidden then
            continue
        end
        table.insert(output, modifier)
    end
    return output
end

function Modifiers:GetRandom(amount: number?, seed: number?): { [number]: string }
    local random = Random.new(seed)

    local modifiersArray = {}
    local output = {}

    for modifierName, modifierInfo in self.List do
        if table.find(self.RandomBlacklist, modifierName) then
            continue
        end
        if modifierInfo.Hidden then
            continue
        end

        table.insert(modifiersArray, modifierName)
    end

    local limit = math.min(#modifiersArray, (amount or 1))
    for i = 1, limit do
        local index = random:NextInteger(1, #modifiersArray)
        table.insert(output, modifiersArray[index])
        table.remove(modifiersArray, index)
    end

    return output
end

function Modifiers:FilterExclusive(rolledModifiers: { string }, modifierPool: { string }): { string? }
    local modifierPool = table.clone(modifierPool)
    local toRemove = {}

    for index, exclusiveGroup in Modifiers.ExclusiveList do
        local found
        for _, modifier in exclusiveGroup do
            if table.find(rolledModifiers, modifier) then
                found = modifier
                break
            end
        end

        if found then
            for _, modifier in exclusiveGroup do
                if modifier ~= found then
                    table.insert(toRemove, modifier)
                end
            end
        end
    end

    for _, modifier in toRemove do
        local index = table.find(modifierPool, modifier)
        if not index then
            continue
        end
        table.remove(modifierPool, index)
    end
    return modifierPool
end

function Modifiers:GetRandomFromPool(amount: number?, modifierPool: { string }, seed: number?)
    local random = Random.new(seed)
    local modifierPool = table.clone(modifierPool)
    local modifiers = {}

    for i = 1, amount or 1 do
        local index = random:NextInteger(1, #modifierPool)
        table.insert(modifiers, modifierPool[index])
        table.remove(modifierPool, index)
        modifierPool = Modifiers:FilterExclusive(modifiers, modifierPool)

        if #modifierPool <= 0 then
            warn(`Unable to get {amount} of modifiers! Modifiers pool is empty`)
            break
        end
    end

    return modifiers
end

function Modifiers:GetRandomWithValue(
    amount: number?,
    modifierPool: { string },
    seed: number?,
    range: number?
): { [string]: any }
    local random = Random.new(seed)
    local modifiers = Modifiers:GetRandomFromPool(amount, modifierPool, seed)

    local output = {}

    for _, modifier in modifiers do
        local modifierInfo = self.List[modifier]
        local range = range or modifierInfo.Range or 0.25
        if typeof(modifierInfo.DefaultValue) == "number" then
            local min = modifierInfo.DefaultValue * (1 - range)
            local max = modifierInfo.DefaultValue * (1 + range)
            output[modifier] = random:NextInteger(min, max)
        else
            output[modifier] = modifierInfo.DefaultValue
        end
    end

    return output
end

function Modifiers:GetAll(exclusion: { string }): { [number]: string }
    local output = {}
    for k in self.List do
        if exclusion and table.find(exclusion, k) then
            continue
        end
        table.insert(output, k)
    end
    return output
end

Modifiers.RandomBlacklist = {
    "Traitless"
}

Modifiers.ExclusiveList = {
    [1] = {
        "Mirror",
        "Traitless",
        "Resistance"
    },
    [2] = {
        "BossWaves",
        "UpgradeCap",
        "Traitless"
    },
    [3] = {
        "Speedy",
        "Traitless"
    },
    [4] = {
        "Mirror",
        "UpgradeCap"
    }
}

Modifiers.List = {

    -- Expeditions
    ["ExpeditionCardsDisabled"] = {
        DisplayName = "Cards Disabled",
        Icon = Images.ModifierIcons.ExpeditionCardsDisabled,
        Description = "Blood Money and Bounty Hunter Cards are disabled.",
        DefaultValue = true,
        Hidden = true
    },
    ["NoResearchTree"] = {
        DisplayName = "No Research Tree",
        Icon = Images.ModifierIcons.NoResearchTree,
        Description = "Research Tree Upgrades are disabled.",
        DefaultValue = true,
        Hidden = true
    },
    ["NoAnvils"] = {
        DisplayName = "No Anvils",
        Icon = Images.ModifierIcons.NoAnvils,
        Description = "Stat Anvils are disabled.",
        DefaultValue = true,
        Hidden = true
    },
    ["NoTomes"] = {
        DisplayName = "No Tomes",
        Icon = Images.ModifierIcons.NoTomes,
        Description = "Trait Tomes are disabled.",
        DefaultValue = true,
        Hidden = true
    },
    ["NoRepair"] = {
        DisplayName = "No Repair",
        Icon = Images.ModifierIcons.NoRepair,
        Description = "The Repair Hammer is disabled.",
        DefaultValue = true,
        Hidden = true
    },

    -- General
    ["Resistance"] = {
        DisplayName = "Resistance",
        Icon = Images.ModifierIcons.Resistance,
        Description = "Resistances cycle from Flame > Hydro > Gale > Terra > Light > Storm > Dark > Plasma every 30s",
        DefaultValue = 50
    },
    ["NoFarms"] = {
        DisplayName = "No Farms",
        Icon = Images.ModifierIcons.NoFarms,
        Description = "Farm units are disabled.",
        DefaultValue = true
    },
    ["Mirror"] = {
        DisplayName = "Mirror",
        Icon = Images.ModifierIcons.Mirror,
        Description = "Enemies copy ally units' elements as resistances.",
        DefaultValue = 25
    },
    ["UpgradeCap"] = {
        DisplayName = "Upgrade Cap",
        Icon = Images.ModifierIcons.UpgradeCap,
        Description = "Only %s upgrades are allowed across all units.",
        DefaultValue = 25
    },
    ["ShortRange"] = {
        DisplayName = "Short Range",
        Icon = Images.ModifierIcons.ShortRange,
        Description = "All ally units' ranges are decreased by %s%%.",
        Range = 0.2,
        DefaultValue = -25,
        Stat = "Range"
    },
    ["Speedy"] = {
        DisplayName = "Speedy",
        Icon = Images.ModifierIcons.Speedy,
        Description = "Enemies are %s%% faster.",
        DefaultValue = 50,
        MovespeedRelated = true
    },
    ["BossWaves"] = {
        DisplayName = "Boss Waves",
        Icon = Images.ModifierIcons.BossWaves,
        Description = "All enemies are bosses.",
        DefaultValue = true
    },
    ["Traitless"] = {
        DisplayName = "Traitless",
        Icon = Images.ModifierIcons.Traitless,
        Description = "All traits disabled.",
        DefaultValue = true
    },
    ["Shielded"] = {
        DisplayName = "Shielded",
        Icon = Images.ModifierIcons.Shielded,
        Description = "All enemies spawn with %s shields.",
        DefaultValue = 3
    }
}

return Modifiers
