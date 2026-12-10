local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage.Nodes)

return function(
    context,
    player,
    assetName: string,
    statName: string,
    buffValue: number,
    buffDuration: number?,
    buffType: string?
)
    local player = context.Executor
    local gamePlayer = Nodes.GET_GAME_PLAYER:InvokeSelf(player)
    if not gamePlayer then
        return "Only usable inside games!"
    end

    local gameUnits = gamePlayer.GameUnits
    local isAll = assetName == "All"

    for _, gameUnit in gameUnits do
        local unitName = gameUnit:GetUnitName()
        if isAll or unitName ~= assetName then
            continue
        end

        gameUnit:ApplyBuff(gameUnit, {
            Value = buffValue,
            Stat = statName,
            Duration = buffDuration or 60,
            Type = buffType,
            SourceText = "Command"
        })
    end
    return "Buff(s) applied!"
end
