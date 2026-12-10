type IdleState = {
    Owners: number,
    Weights: { [AnimationTrack]: number },
    Connection: RBXScriptConnection?
}
local SUPPRESSED_IDLE_WEIGHT = 0.001
local idleStates: { [Animator]: IdleState } = {}

local function suspendIdleAnimations(animator: Animator): () -> ()
    local state = idleStates[animator]
    if state then
        state.Owners += 1
    else
        const currentState: IdleState = { Owners = 1, Weights = {} }
        state = currentState
        idleStates[animator] = currentState
        local function suppress(track: AnimationTrack)
            if track.Priority == Enum.AnimationPriority.Idle then
                if currentState.Weights[track] == nil then
                    currentState.Weights[track] = track.WeightTarget
                end
                -- A zero weight retires the track in Animator, preventing safe
                -- restoration.
                track:AdjustWeight(math.min(currentState.Weights[track], SUPPRESSED_IDLE_WEIGHT), 0)
            end
        end
        currentState.Connection = animator.AnimationPlayed:Connect(suppress)
        for _, track in animator:GetPlayingAnimationTracks() do
            suppress(track)
        end
    end

    local released = false
    return function()
        if released then
            return
        end
        released = true
        state.Owners -= 1
        if state.Owners > 0 then
            return
        end
        idleStates[animator] = nil
        if state.Connection then
            state.Connection:Disconnect()
        end
        for track, weight in state.Weights do
            -- The idle script still owns playback; never restart a stopped track.
            pcall(function()
                if track.IsPlaying then
                    track:AdjustWeight(weight, 0.1)
                end
            end)
        end
    end
end

return suspendIdleAnimations
