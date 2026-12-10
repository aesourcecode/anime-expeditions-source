local BaseNode = require(script.Parent.BaseNode)

local TRAVEL_DURATION = 30
local MAX_CLEAR_WAIT = 60 * 4

local Assault = setmetatable({}, { __index = BaseNode })
Assault.__index = Assault

export type Class = BaseNode.Class

function Assault.new(gameClass: BaseNode.Game): Class
    return setmetatable(BaseNode.new(gameClass, script.Name) :: any, Assault) :: Class
end

function Assault.OnNodeReached(self: Class)
    self:SpeedBoostDuration(5)
    self:ChangeSpawningPaths()

    if not self:Wait(5) then
        return
    end

    local gameClass = self.GameClass
    gameClass:SetStatus(script.Name)
    gameClass:SetPaused(false)
    gameClass:SetSpawningPaused(false)
    self:SendNodeStarted()
    self.Maid.TravelTimer = self:Delay(TRAVEL_DURATION, function()
        gameClass:SetSpawningPaused(true)

        local startTime = os.time()
        while gameClass:IsActive() and #gameClass.Enemies > 0 do
            if os.time() - startTime >= MAX_CLEAR_WAIT then
                warn(`Assault node stuck waiting on enemies, forcing completion. Remaining: {#gameClass.Enemies}`)
                for _, enemy in gameClass.Enemies do
                    warn(enemy:GetId(), enemy.Replica.Data.Finished, enemy.Replica.Data.Attacking, enemy.Alive)
                end
                break
            end

            if not self:Wait(0.5) then
                return
            end
        end
        gameClass:SendNodeCompleted()
    end)
end

return Assault
