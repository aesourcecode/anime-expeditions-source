local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))

local ElementsInfo = require(ReplicatedStorage.Shared.Information.Elements)

local Cards = {}

for _, elementType in ElementsInfo:GetAllValid() do
    local setName = "BossRush" .. elementType
    local gradient = Colors.Gradients[elementType]

    local function addCard(suffix, info)
        -- info.Sets = { setName }
        info.Gradient = gradient
        -- info.IsStackable = true
        info.Element = elementType
        Cards[setName .. suffix] = info
    end

    addCard("ElementDamage", {
        Name = elementType .. " Element Damage",
        Description = "Attacks from " .. elementType .. " element deal +$Value% more damage",
        Stat = elementType,
        Type = "Add",
        Value = 10
    })

    addCard("Resistance", {
        Name = elementType .. " Resistance",
        Description = "Apply $Value% " .. elementType .. " resistance to the main boss",
        Module = "BossRushResistance",
        Type = "Add",
        Value = -10
    })

    addCard("Damage", {
        Name = elementType .. " Damage",
        Description = elementType .. " units gain $Value% Damage",
        Module = "BossRushElementBuff",
        Stats = { "Damage" },
        Type = "Multiply",
        Value = 10
    })

    addCard("SPA", {
        Name = elementType .. " Speed",
        Description = elementType .. " units gain $Value% SPA",
        Module = "BossRushElementBuff",
        Stats = { "SPA" },
        Type = "Multiply",
        Value = -10
    })

    addCard("Range", {
        Name = elementType .. " Range",
        Description = elementType .. " units gain +$Value% range",
        Module = "BossRushElementBuff",
        Stats = { "Range" },
        Type = "Multiply",
        Value = 10
    })

    addCard("Crit", {
        Name = elementType .. " Crit",
        Description = elementType .. " units gain +$Value% crit chance and crit damage",
        Module = "BossRushElementBuff",
        Stats = { "CritChance", "CritDamage" },
        Type = "Add",
        Value = 10
    })

    -- addCard("Penetration", { Name = elementType .. " Penetration", Description =
    -- elementType .. " attacks ignore $Value% of enemy " .. elementType .. " resistance",
    -- Stat = elementType .. "Penetration", Type = "Add", Value = 10, })
end

-- Automatically set icon based off element if not manually set
for upgradeName, upgradeInfo in Cards do
    if not upgradeInfo.Icon and upgradeInfo.Element then
        upgradeInfo.Icon = Images.ElementIcons[upgradeInfo.Element]
    end
end

return Cards
