const APPEAR_TIME = 1.2
const RISE_DURATION = 2
const CROSS_DURATION = 11.8
const SINK_DURATION = 2.5
const DISTANCE = 300

const CROSS_START_TIME = APPEAR_TIME + RISE_DURATION
const CROSS_END_TIME = CROSS_START_TIME + CROSS_DURATION

type Wave = {
    Side: number,
    Ahead: { [any]: true },
    Passed: { [any]: true }
}

export type Sweep = {
    HasAppeared: boolean,
    Waves: { Wave }
}

const WhitebeardTsunami = {
    Sides = table.freeze({ 1, -1 }),
    Distance = DISTANCE,

    AppearTime = APPEAR_TIME,
    RiseDuration = RISE_DURATION,
    CrossDuration = CROSS_DURATION,
    SinkDuration = SINK_DURATION,

    CrossStartTime = CROSS_START_TIME,
    CrossEndTime = CROSS_END_TIME,
    EndTime = CROSS_END_TIME + SINK_DURATION
}

function WhitebeardTsunami.GetAxis(origin: CFrame): Vector3
    const right = origin.RightVector
    return Vector3.new(right.X, 0, right.Z).Unit
end

function WhitebeardTsunami.GetOffset(origin: CFrame, position: Vector3): number
    return (position - origin.Position):Dot(WhitebeardTsunami.GetAxis(origin))
end

function WhitebeardTsunami.GetFront(side: number, elapsed: number): number
    const crossed = math.clamp((elapsed - CROSS_START_TIME) / CROSS_DURATION, 0, 1)
    return side * DISTANCE * (1 - 2 * crossed)
end

function WhitebeardTsunami.NewSweep(): Sweep
    const waves = {}
    for _, side in WhitebeardTsunami.Sides do
        table.insert(waves, { Side = side, Ahead = {}, Passed = {} })
    end
    return { HasAppeared = false, Waves = waves }
end

function WhitebeardTsunami.Advance(sweep: Sweep, elapsed: number, offsets: { [any]: number }): { any }
    const hits = {}
    if elapsed < APPEAR_TIME then
        return hits
    end

    const isAppearing = not sweep.HasAppeared
    sweep.HasAppeared = true

    for _, wave in sweep.Waves do
        const front = WhitebeardTsunami.GetFront(wave.Side, elapsed)

        for target, offset in offsets do
            if wave.Passed[target] then
                continue
            end
            if (offset - front) * wave.Side < 0 then
                wave.Ahead[target] = true
                continue
            end

            wave.Passed[target] = true
            if wave.Ahead[target] or isAppearing then
                table.insert(hits, target)
            end
        end
    end

    return hits
end

return WhitebeardTsunami
