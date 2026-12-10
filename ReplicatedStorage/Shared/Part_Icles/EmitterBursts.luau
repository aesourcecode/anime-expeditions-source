--[[
    EmitterBursts  -  Burst mode of a native ParticleEmitter (attribute EmitMode = "Burst"):
    EmitCount particles every 1 / Rate seconds for EmitDuration, in place of one burst and an
    enabled window.
      EmitterBursts.start(emitter, count, duration, stillCurrent)
          fires the first burst now and keeps the train going for `duration` seconds;
          stillCurrent() -> false ends it early (a newer emit of the same emitter, a Disable,
          the engine going down, the emitter gone)
      EmitterBursts.step(dt)
          advances every running train. Connected to Heartbeat while a train runs; the offline
          test calls it directly.
      EmitterBursts.running() -> number of trains
    Rate and TimeScale are read every frame: a Container's Rate graph, or a script, changes the
    spacing of a running train, and time standing still (TimeScale 0) holds it.
    The emitter's Enabled stays off; every particle comes from :Emit. A frame that owes several
    bursts emits them as one call.
    Consumer: Particles.fireEmitter, the one place a native emitter is fired from.
]]

local RunService = game:GetService("RunService")
local ClockTime = require(script.Parent.ClockTime)

local EmitterBursts = {}

-- A train is over this much before its duration: frame times do not add up to it exactly,
-- and the burst that falls on the end itself is not part of the train.
local END_TOLERANCE_SECONDS = 1e-6

local trains = {}
local heartbeat = nil

function EmitterBursts.running()
    return #trains
end

function EmitterBursts.step(dt)
    local index = #trains
    while index >= 1 do
        local train = trains[index]
        local ended = not train.stillCurrent()
        if not ended then
            -- The duration runs on the emitter's clock scale (ClockTime); TimeScale
            -- already carries it.
            train.elapsed += dt * ClockTime.of(train.emitter)
            ended = train.elapsed >= train.duration - END_TOLERANCE_SECONDS
        end
        if ended then
            trains[index] = trains[#trains]
            trains[#trains] = nil
        else
            local emitter = train.emitter
            train.owed += dt * emitter.Rate * math.clamp(emitter.TimeScale, 0, 1)
            local due = math.floor(train.owed)
            if due > 0 then
                train.owed -= due
                emitter:Emit(train.count * due)
            end
        end
        index -= 1
    end
    if #trains == 0 and heartbeat then
        heartbeat:Disconnect()
        heartbeat = nil
    end
end

function EmitterBursts.start(emitter, count, duration, stillCurrent)
    if count <= 0 then
        return
    end
    emitter:Emit(count)
    if duration <= 0 then
        return
    end
    table.insert(trains, {
        emitter = emitter,
        count = count,
        duration = duration,
        elapsed = 0,
        -- Bursts owed since the last one, as a fraction: Rate * time.
        owed = 0,
        stillCurrent = stillCurrent
    })
    if not heartbeat then
        heartbeat = RunService.Heartbeat:Connect(EmitterBursts.step)
    end
end

return EmitterBursts
