-- Every call returns fresh, local story data. These are not gameplay rules.
local Fixtures = {}

function Fixtures.Create(scenario: string)
    local data = {
        RouteId = "fixture-route",
        RouteTitle = "Northern Passage",
        Objectives = {
            { Id = "stages", Description = "Clear 8 stages", Progress = 5, Goal = 8 },
            { Id = "enemies", Description = "Defeat 200 enemies", Progress = 200, Goal = 200 },
            {
                Id = "squad",
                Description = "Complete a stage with no more than three units placed",
                Progress = 0,
                Goal = 1
            }
        }
    }
    if scenario == "Complete" then
        for _, objective in data.Objectives do
            objective.Progress = objective.Goal
        end
    elseif scenario == "Empty" then
        data.Objectives = {}
    elseif scenario == "Long Title" then
        data.RouteTitle = "Northern Passage: Through the Frozen Watchtowers Beyond the Last Expedition Outpost"
    end
    return data
end

function Fixtures.ChangeProgress(data, id: string, delta: number)
    local nextData = table.clone(data)
    nextData.Objectives = {}
    for index, objective in data.Objectives do
        local nextObjective = table.clone(objective)
        if objective.Id == id then
            nextObjective.Progress = math.clamp(objective.Progress + delta, 0, objective.Goal)
        end
        nextData.Objectives[index] = nextObjective
    end
    return nextData
end

return Fixtures
