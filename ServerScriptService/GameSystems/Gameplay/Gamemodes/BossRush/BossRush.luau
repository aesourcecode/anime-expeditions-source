local BossRushDirectory = script.Parent
local BaseBossRush = require(BossRushDirectory.BaseBossRush)

local BossRush = {}

function BossRush.new(params)
    local mapName = params.MapName
    if BossRushDirectory:FindFirstChild(mapName) then
        return require(BossRushDirectory[mapName]).new(params)
    else
        return BaseBossRush.new(params)
    end
end

return BossRush
