-- UI-side eligibility only. The owner supplies data and handles the request.
export type Objective = {
    Id: string,
    Description: string,
    Progress: number,
    Goal: number
}

export type Data = {
    RouteId: string,
    RouteTitle: string,
    Objectives: { Objective }
}

export type Request = {
    RouteId: string,
    RouteTitle: string,
    ObjectiveIds: { string }
}

local Readiness = {}

local function isFinite(value: number): boolean
    return value == value and value > -math.huge and value < math.huge
end

function Readiness.Summary(data: Data)
    local completed = 0
    for _, objective in data.Objectives do
        if
            isFinite(objective.Goal)
            and objective.Goal > 0
            and isFinite(objective.Progress)
            and objective.Progress >= objective.Goal
        then
            completed += 1
        end
    end

    local total = #data.Objectives
    return {
        Completed = completed,
        Total = total,
        Ready = total > 0 and completed == total
    }
end

function Readiness.DisplayProgress(objective: Objective): (number, number)
    if not isFinite(objective.Goal) or objective.Goal <= 0 then
        return 0, 1
    end
    local progress = if isFinite(objective.Progress) then objective.Progress else 0
    return math.clamp(progress, 0, objective.Goal), objective.Goal
end

function Readiness.CanContinue(data: Data, busy: boolean?, visible: boolean?): boolean
    return visible ~= false and busy ~= true and Readiness.Summary(data).Ready
end

function Readiness.RequestContinue(
    data: Data,
    busy: boolean?,
    visible: boolean?,
    onContinue: ((Request) -> ())?
): boolean
    if not onContinue or not Readiness.CanContinue(data, busy, visible) then
        return false
    end

    local objectiveIds = {}
    for _, objective in data.Objectives do
        table.insert(objectiveIds, objective.Id)
    end
    onContinue({
        RouteId = data.RouteId,
        RouteTitle = data.RouteTitle,
        ObjectiveIds = objectiveIds
    })
    return true
end

return Readiness
