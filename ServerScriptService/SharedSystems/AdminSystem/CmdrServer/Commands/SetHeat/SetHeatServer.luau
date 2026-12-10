local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

return function(_context, player: Player, heatLevel: number)
    if heatLevel < 0 then
        return "HeatLevel must be 0 or higher"
    end

    local currentGame = Nodes.PLAYER_GET_CURRENT_GAME:InvokeSelf(player)
    local state = currentGame and currentGame.SoulFurnaceState
    if not state then
        return `{player.Name} is not in Soul Furnace`
    end

    local previous = state.HeatLevel
    state.HeatLevel = heatLevel
    state.HeatSouls = 0

    if heatLevel > previous and currentGame.AnnounceSoulFurnaceBreakthrough then
        for level = heatLevel, previous + 1, -1 do
            if currentGame:AnnounceSoulFurnaceBreakthrough(level) then
                break
            end
        end
    end

    currentGame:ReplicateSoulFurnace()
    if currentGame.ScheduleAllAutoForges then
        currentGame:ScheduleAllAutoForges()
    end

    return `Soul Furnace HeatLevel set to: {heatLevel} (was: {previous})`
end
