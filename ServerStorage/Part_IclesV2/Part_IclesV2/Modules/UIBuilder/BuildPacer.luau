--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    BuildPacer  -  spreads the startup UI build over frames.
    UIBuilder:Build marks its thread as paced: there step() yields once the build has run BUDGET_SECONDS
    this frame. On any other thread step() does nothing, so later rebuilds stay synchronous.
    BuildPacer.begin() -> build       on the building thread; build = { frames, cancelled, screenGui }
    BuildPacer.claim(screenGui)       the ScreenGui this thread's build fills (removed on cancel)
    BuildPacer.step()                 yields once the frame's budget is spent
    BuildPacer.finish(build)          the thread stops being paced
    BuildPacer.cancelAll()            every build in flight stops at its next step (teardown)
    A cancelled build raises BuildPacer.CANCELLED from step(); UIBuilder:Build catches it.
]]

local BuildPacer = {}

BuildPacer.CANCELLED = "Part-Icles UI build cancelled"
-- Building time per frame; Studio keeps the rest of a 60 fps frame.
local BUDGET_SECONDS = 0.008

local builds = {}

function BuildPacer.begin()
    local build = { frames = 0, cancelled = false, screenGui = nil, sliceStart = os.clock() }
    builds[coroutine.running()] = build
    return build
end

function BuildPacer.claim(screenGui)
    local build = builds[coroutine.running()]
    if build then
        build.screenGui = screenGui
    end
end

function BuildPacer.step()
    local build = builds[coroutine.running()]
    if not build or os.clock() - build.sliceStart < BUDGET_SECONDS then
        return
    end
    task.wait()
    build.frames += 1
    build.sliceStart = os.clock()
    if build.cancelled then
        error(BuildPacer.CANCELLED, 0)
    end
end

function BuildPacer.finish(build)
    for thread, entry in pairs(builds) do
        if entry == build then
            builds[thread] = nil
        end
    end
end

function BuildPacer.cancelAll()
    for _, build in pairs(builds) do
        build.cancelled = true
    end
end

return BuildPacer
