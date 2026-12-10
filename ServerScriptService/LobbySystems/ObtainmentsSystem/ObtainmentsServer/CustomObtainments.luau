--[[
    Note: Do NOT put event obtainments here, as they don't display properly
    after the event ends. Put in EventObtainments instead!
]]
local Obtainments = {
    -- Owned stones can still be charged after the event ends.
    PhilosophersStone = {
        {
            Type = "Text",
            Text = "Win stages with units of every element equipped to fully charge an $IneptStone and transform it."
        }
    },
    Gem = {
        { Type = "AFKChamber" },
        { Type = "Text", Text = "$Area_LevelMilestones Reward" },
        { Type = "Text", Text = "$ExpeditionBuilding_QuestBoard Reward" }
    },
    Gold = {
        { Type = "AFKChamber" },
        { Type = "Text", Text = "$Area_LevelMilestones Reward" },
        { Type = "Text", Text = "$ExpeditionBuilding_QuestBoard Reward" }
    },
    TraitReroll = {
        { Type = "Text", Text = "$Area_LevelMilestones Reward" },
        { Type = "Text", Text = "$ExpeditionBuilding_QuestBoard Reward" }
    },
    EquipmentLock = {
        { Type = "Text", Text = "$ExpeditionBuilding_QuestBoard Reward" }
    },
    EquipmentReroll = {
        { Type = "Text", Text = "$ExpeditionBuilding_QuestBoard Reward" }
    },
    -- ResearchPoint = { { Type = "Text", Text = "Expedition Research Lab Levels" }, },
    BattlepassEXP = {
        { Type = "Text", Text = "Drops from all enemies" }
    },
    ExpeditionGeode = {
        { Type = "Text", Text = "$ExpeditionBuilding_ResourceDrill Reward" }
    },
    ExpeditionGeodeT2 = {
        { Type = "Text", Text = "$ExpeditionBuilding_ResourceDrill Reward" }
    },
    Trunks = {
        { Type = "Text", Text = "$Trunks's Expedition (Enter using $TrunksEVOItem)" }
    },
    TrunksEVOItem = {
        { Type = "Text", Text = "$ExpeditionWestCityExpedition Encounter Node ($Trunks)" }
    },
    FuturisticPayload = {
        { Type = "Text", Text = "$ExpeditionBuilding_ExpeditionShop (Level 3)" }
    },

    Griffith = {
        { Type = "Text", Text = "$Griffith NPC Questline ($StoryRedLake)" }
    },
    RedemptionGriffithShard = {
        { Type = "Text", Text = "$Gamemode_EclipseEvent during $Griffith NPC Questline ($StoryRedLake)" }
    },
    SacrificeGriffithShard = {
        { Type = "Text", Text = "$Gamemode_EclipseEvent during $Griffith NPC Questline ($StoryRedLake)" }
    },

    GriffithSilverEVOItem = {
        { Type = "Text", Text = "Exchange 150 $RedemptionGriffithShard to $Griffith NPC ($StoryRedLake)" }
    },
    GriffithFemtoEVOItem = {
        { Type = "Text", Text = "Exchange 150 $SacrificeGriffithShard to $Griffith NPC ($StoryRedLake)" }
    },

    Sho = {
        { Type = "Text", Text = "Exchange 16 $TornPhoto to $Shinra NPC ($StoryFlamingMonastery)" }
    },
    Aizen = {
        { Type = "Text", Text = "Obtained from $CrumblingFragment" }
    },
    IchigoVastoItem = {
        { Type = "Text", Text = "Clear Act 3 of $Item_FourthGate" }
    }
}

return Obtainments
