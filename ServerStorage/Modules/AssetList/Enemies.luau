local list = {
    ["Devs"] = 71498308460208,
    ["Dressrosa"] = 98876936402339,
    ["Example"] = 131107237163154,
    ["Expeditions"] = 121768623221193,
    ["FairyKingForest"] = 86582420782592,
    ["FlowerForest"] = 74408592932275,
    ["KingsTomb"] = 112584006943349,
    ["Sandbox"] = 103449862487221,
    ["SchoolGrounds"] = 89951838431074,
    ["SpiritCity"] = 79990814364705,
    ["Template"] = 83363057909867,

    ["EnelPortal"] = 104327069050181,
    ["Summer2026Event"] = 79561082335070,
    ["Summons"] = 74031671316079,
    ["VillainInvasion"] = 91663804261812,
    ["WestCity"] = 109108693581106
}

local newList = {}

for k, v in list do
    newList[k .. "Enemies"] = v
end

return newList
