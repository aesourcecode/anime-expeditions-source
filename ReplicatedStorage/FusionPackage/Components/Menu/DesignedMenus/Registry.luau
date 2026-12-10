-- Mount these components in the existing menu controller with a view model and OnAction
-- handler. Stories keep their fixtures and actions in a separate folder.
local Registry = {}

for _, name in
    {
        "Quests",
        "Equipment",
        "HeadlinerHunt",
        "Crafting",
        "Battlepass",
        "RelicCollection",
        "ExpeditionPlanner",
        "GuildOperations",
        "BossIntel",
        "UnitMastery"
    }
do
    Registry[name] = require(script.Parent[name])
end

return table.freeze(Registry)
