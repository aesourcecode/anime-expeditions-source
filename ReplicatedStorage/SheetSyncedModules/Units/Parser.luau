--[[
Info.Summonable = {"Standard", "Mini"} Info.DisplayName = "Frieren" Info.Description =
"Frieren" Info.PlacementType = "Ground"

Info.Type = "Unit" Info.Rarity = "Mythic" Info.Model = script.Model Info.ViewportOffset =
CFrame.new(0,0,0)

-- Info.Archetype = "Physical" Info.Element = "Terra" Info.PlacementLimit = 4

Info.UpgradeInfo = { [0] = { -- AttackInfo SkillName = "Skill1", DisplayName = "Sword
Lunge",

        -- Stats
        Cost = 500,
        Damage = 100,
        Range = 40,
        SPA = 5,

        -- Hitbox
        HitboxType = "Line",
        HitboxSize = 10,

        -- DOT
        StatusEffects = {
            Fire = {
                Damage = 0.50,
                Duration = 5,
            },
        },

        DoTType = "Fire", string?
        DoTDamage = 0.50, number?
        DoTDuration = 5, number?

        -- Abilities
        Abilities = {}
    },
}
]]

local ServerStorage = game:GetService("ServerStorage")
local AssetInfo = ServerStorage.AssetInfo
local UnitAssetInfo = AssetInfo.Units

local function getBackupAoESize(attackType: string, range: number)
    if attackType == "Circle" then
        return range * 0.5
    elseif attackType == "Cone" then
        return 60
    elseif attackType == "Line" then
        return 10
    end
end

local function getTags(tagsData: { string } | string): { string }
    local tagsData = tagsData or {}

    if typeof(tagsData) == "string" then
        return { tagsData }
    elseif typeof(tagsData) == "table" then
        return tagsData
    else
        return {}
    end
end

local function getAssetInfo(unitName)
    local module = UnitAssetInfo:FindFirstChild(unitName)
    if not module then
        return {}
    end

    local success, result = pcall(require, module)
    return success and result or {}
end

local function addUpgradeStats(info, upgradeStats)
    local unitName = upgradeStats["Internal Name"]
    if not unitName then
        return
    end

    local unitInfo = info[unitName]
    if not unitInfo then
        local summonable = upgradeStats["Summonable"] or {}
        summonable = typeof(summonable) == "table" and summonable or { summonable }

        local serverInfo = getAssetInfo(unitName)

        unitInfo = {
            Type = "Unit",
            Asset = unitName,
            Hidden = upgradeStats["Hidden"],
            Limited = upgradeStats["Limited"],
            AscensionDisabled = upgradeStats["AscensionDisabled"],
            BlockRerolls = upgradeStats["Block Rerolls"] == true,
            DisplayName = upgradeStats["Unit Name"] or unitName,
            Rarity = upgradeStats["Rarity"],
            Archetype = upgradeStats["Archetype"],
            Element = upgradeStats["Element"],
            Class = upgradeStats["Class"],
            PlacementLimit = upgradeStats["Cap"],
            Update = upgradeStats["Update"],
            Summonable = summonable,
            UpgradeInfo = {},

            ViewportOffset = serverInfo.ViewportOffset,
            TransformationViewportOffsets = serverInfo.TransformationViewportOffsets,
            ShinyTransformationViewportOffsets = serverInfo.ShinyTransformationViewportOffsets,
            SkillInfo = serverInfo.SkillInfo,
            VFXName = serverInfo.VFXName
        }
        info[unitName] = unitInfo
    end

    local upgrade = upgradeStats["Upg"]
    if upgrade then
        local range = upgradeStats["RNG"] or 10
        local hitboxType = upgradeStats["Attack Type"]
        local hitboxSize = upgradeStats["AOE Size"] or getBackupAoESize(hitboxType, range)

        -- Status Effects
        local effectName = upgradeStats["DOT Type"]
        local effectScaling = upgradeStats["DOT Scaling"]
        local effectDuration = upgradeStats["DOT Duration"]
        local effectTicks = upgradeStats["DOT Ticks"]
        local statusEffects

        if effectName then
            statusEffects = {
                [effectName] = {
                    Scaling = effectScaling,
                    Duration = effectDuration,
                    Ticks = effectTicks
                }
            }
        end

        local passives = upgradeStats["Passives"]
        if type(passives) ~= "table" then
            passives = { passives }
        end

        local abilities = upgradeStats["Abilities"]
        if type(abilities) ~= "table" then
            abilities = { abilities }
        end

        -- Indexes adjusted on server because remotes don't allow broken arrays (upgrade 0
        -- was being lost)
        unitInfo.UpgradeInfo[upgrade + 1] = {
            -- AttackInfo
            SkillName = nil,
            DisplayName = upgradeStats["Attack Name"],
            Ticks = upgradeStats["Number of Attacks"],

            -- Hitbox
            HitboxType = hitboxType,
            HitboxSize = hitboxSize,

            -- Stats
            Cost = upgradeStats["Cost"],
            Damage = upgradeStats["DMG"],

            AttackSpeed = upgradeStats["ATKSPD"] or 1,
            SPA = upgradeStats["SPA"],
            Farm = upgradeStats["Farm"],
            CritChance = (upgradeStats["Crit Chance"] or 0) * 100,
            CritDamage = (upgradeStats["Crit Damage"] or 0.5) * 100,
            DoTDamage = (upgradeStats["DOT Damage%"] or 0) * 100,
            Range = range,

            -- States
            Unplaceable = upgradeStats["Unplaceable"],
            Unsellable = upgradeStats["Unsellable"],
            SellMultiplier = upgradeStats["Sell Multiplier"],

            -- Status Effects
            StatusEffects = statusEffects,

            -- Passives
            Passives = passives,

            -- Abilities
            Abilities = abilities,

            -- Tags
            Tags = getTags(upgradeStats["Tags"])
        }
    end
end

return function(rows: { [string]: {} })
    local info = {}

    for _, upgradeStats in rows do
        addUpgradeStats(info, upgradeStats)
    end

    for unitName, unitInfo in info do
        local attackNames = {}
        local skillNames = {}
        local skillIndex = 1

        for upgrade, upgradeStats in unitInfo.UpgradeInfo do
            local attackName = upgradeStats.DisplayName
            if not attackName then
                continue
            end

            if not skillNames[attackName] then
                skillNames[attackName] = `Skill{skillIndex}`
                skillIndex += 1
            end

            local skillName = skillNames[attackName]
            upgradeStats.SkillName = skillName
            upgradeStats.DisplayName = upgradeStats.DisplayName or skillName
        end
    end
    return info
end
