-- Pure presentation timing. Server time keeps reconnects and delayed replicas aligned.
local Timeline = {}

function Timeline.Evaluate(state, now: number)
    local phase = state and state.Phase
    local startedAt = state and state.StartedAt
    if typeof(startedAt) ~= "number" then
        return 1, 1, false
    end
    local elapsed = math.max(0, now - startedAt)
    local duration = math.max(0, tonumber(state.Duration) or 0)
    if phase == "Blackout" then
        -- A stale replica must never leave the player behind a black screen.
        if elapsed > duration + 1 then
            return 1, 1, false
        end
        return 1 - math.clamp(elapsed / 0.35, 0, 1), 1, true
    elseif phase == "Transforming" then
        -- Reveal the real hotbar while the server changes its slots in order.
        return 1, 1, elapsed <= duration + 0.6
    elseif phase == "Reveal" then
        local flash = 1 - 0.18 * math.max(0, 1 - elapsed / 0.18)
        return 1, flash, elapsed < math.max(duration, 0.18)
    end
    return 1, 1, false
end

function Timeline.IsFresh(state, now: number): boolean
    return state ~= nil
        and typeof(state.StartedAt) == "number"
        and now - state.StartedAt >= -0.25
        and now - state.StartedAt <= 0.4
end

return table.freeze(Timeline)
