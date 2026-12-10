-- Presentation only. Every deadline uses the server's SessionTime clock.
local Display = {}

local function remaining(deadline: number?, now: number): number?
    if type(deadline) ~= "number" then
        return nil
    end
    return math.max(0, math.ceil(deadline - now))
end

local function seconds(value: number): string
    return string.format("%02d:%02d", math.floor(value / 60), value % 60)
end

function Display.Get(data, now: number)
    local function lane(arrival, roar)
        local roarLeft = remaining(roar, now)
        if roarLeft then
            return { Text = "At Crossing", Detail = "Roar in " .. seconds(roarLeft), Warning = true }
        end
        local left = remaining(arrival, now)
        return {
            Text = if left == nil then "Clear" elseif left == 0 then "Due Now" else "~" .. seconds(left),
            Detail = if left ~= nil then "To crossing" else "",
            Warning = false
        }
    end

    local view = {
        Kaiju = lane(data.KaijuTime, data.KaijuRoar),
        Homunculi = lane(data.HomunculiTime, data.HomunculiRoar),
        Title = "Crossing Clear",
        Timer = "—",
        Hint = "Opposing groups merge when they meet.",
        Warning = false,
        EnvyVisible = false,
        EnvyTitle = "",
        EnvyTimer = "",
        EnvyHint = "",
        EnvyProgress = 0
    }

    local actionLeft = remaining(data.ClashEnd, now)
    local cooldownLeft = remaining(data.CooldownEnd, now)
    local mergeLeft = remaining(data.MergeTime, now)
    if data.ClashStatus == "Merging" and actionLeft and actionLeft > 0 then
        view.Title, view.Timer = "Merging", seconds(actionLeft)
        view.Hint = "A merged monster is forming at the crossing."
        view.Warning = true
    elseif data.ClashStatus == "Roaring" and actionLeft and actionLeft > 0 then
        view.Title, view.Timer = "Monster Roar", seconds(actionLeft)
        view.Hint = "Your units are stunned."
        view.Warning = true
    elseif mergeLeft ~= nil then
        view.Title, view.Timer = "Clash In", "~" .. seconds(mergeLeft)
        view.Hint = "Defeat either group before they meet."
        view.Warning = mergeLeft <= 5
    elseif cooldownLeft and cooldownLeft > 0 then
        view.Title, view.Timer = "Crossing Cooldown", seconds(cooldownLeft)
        view.Hint = "Enemies pass through without stopping."
    elseif data.KaijuRoar or data.HomunculiRoar then
        local first = math.min(data.KaijuRoar or math.huge, data.HomunculiRoar or math.huge)
        view.Title, view.Timer = "Roar In", seconds(remaining(first, now) or 0)
        view.Hint = "Defeat the waiting group to prevent a roar."
        view.Warning = true
    elseif data.KaijuTime or data.HomunculiTime then
        view.Title = "Approaching"
        view.Hint = "Arrival estimates change as enemies move."
    end

    if data.EnvyStatus == "Hidden" then
        local left = remaining(data.EnvyEnd, now) or 0
        view.EnvyVisible = true
        view.EnvyTitle = "Find Jealousy"
        view.EnvyTimer = seconds(left)
        view.EnvyHint = "Select the imitation before it escapes."
        local duration = math.max((data.EnvyEnd or now) - (data.EnvyStart or now), 1)
        view.EnvyProgress = math.clamp(((data.EnvyEnd or now) - now) / duration, 0, 1)
    elseif data.EnvyChanged and now - data.EnvyChanged < 4 then
        view.EnvyVisible = data.EnvyStatus == "Found" or data.EnvyStatus == "Escaped"
        view.EnvyTitle = if data.EnvyStatus == "Found" then "Jealousy Revealed" else "Jealousy Escaped"
        view.EnvyTimer = if data.EnvyStatus == "Found" then "Found" else "Escaped"
        view.EnvyHint = if data.EnvyStatus == "Found"
            then (if data.EnvyFinder then "Found by " .. data.EnvyFinder else "The imitation has been removed.")
            else "Jealousy is heading for your base."
    end

    return view
end

return Display
