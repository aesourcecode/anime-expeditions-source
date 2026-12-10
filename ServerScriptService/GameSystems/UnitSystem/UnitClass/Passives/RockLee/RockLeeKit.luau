local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Information = require(ReplicatedStorage.Shared.Information)

local BuffClass = require(ServerScriptService.GameSystems.BuffSystem.BuffClass)

-- Shared by Rock Lee's passives (not a passive itself)
local RockLeeKit = {}

-- Only Skill1 has a sheet row; the others are only reached through $RockLeePassive2, and
-- their hitboxes live in SkillInfo (AssetInfo/Units/RockLee)
RockLeeKit.Skills = {
    Basic = "Skill1",
    OneManLotus = "Skill2",
    ReleaseOfPain = "Skill3"
}

RockLeeKit.Passives = {
    TrainingWeights = "RockLeePassive1",
    EightGates = "RockLeePassive2"
}

-- Gates 3 & 4 swap to this model (AssetList/Units entry)
RockLeeKit.TransformationName = "RockLeeTransformation"

-- His only SPA sources; $RockLeePassive2 refuses every other SPA buff
RockLeeKit.StackIds = {
    TrainingWeightsSPA = "RockLeePassive1_SPA",
    Gate2Damage = "RockLeePassive2_Gate2Damage",
    ReleaseSPA = "RockLeePassive2_SPA",
    ReleaseDamage = "RockLeePassive2_Damage"
}

-- Gates 3 & 4: Release of Pain keeps its Circle and also hits every enemy in range
RockLeeKit.ReleaseOfPainExtraHitboxes = table.freeze({ table.freeze({ HitboxType = "Full" }) })

-- One-Man Lotus targets the strongest enemy on the whole map
RockLeeKit.MapRange = 99_999

RockLeeKit.OneManLotusPendingKey = "RockLeeOneManLotus"

function RockLeeKit.IsKitSPABuff(buff: BuffClass.Class): boolean
    local stackId = buff:GetStackId()
    return stackId == RockLeeKit.StackIds.TrainingWeightsSPA or stackId == RockLeeKit.StackIds.ReleaseSPA
end

-- Keyword display name from the sheet, so timers match the description
function RockLeeKit.GetKeywordName(keyword: string, fallback: string): string
    local keywordInfo = Information.Keywords.Keywords[keyword]
    return keywordInfo and keywordInfo.DisplayName or fallback
end

return RockLeeKit
