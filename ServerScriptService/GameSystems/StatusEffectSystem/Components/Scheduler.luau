local RunService = game:GetService("RunService")

--[[
Steps every running BaseEffect once per frame, from one Heartbeat connection, instead of
each effect running its own wait loop.

An effect that errors while stepping is warned about and destroyed, so it can't break the
others or error every frame. Signal handlers run on their own threads, so one that yields
doesn't hold up the frame.
]]

local Scheduler = {}

local effects: { [any]: true } = {}
local connection: RBXScriptConnection? = nil

local function stepAll()
    -- Stepping can end effects and apply new ones, so it walks a copy
    for effect in table.clone(effects) do
        if not effects[effect] then
            continue
        end

        local effectName = effect.EffectName
        local success, result = xpcall(effect.Step, debug.traceback, effect)
        if not success then
            warn(`{effectName} errored while stepping and was removed:\n{result}`)
            effects[effect] = nil
            if next(effect) then
                pcall(effect.Destroy, effect)
            end
        end
    end
end

function Scheduler.Add(effect)
    effects[effect] = true
    if not connection then
        connection = RunService.Heartbeat:Connect(stepAll)
    end
end

function Scheduler.Remove(effect)
    effects[effect] = nil
end

return Scheduler
