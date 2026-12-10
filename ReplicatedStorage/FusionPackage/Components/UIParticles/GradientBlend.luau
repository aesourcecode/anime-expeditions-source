-- Shared by the renderer and the editor's preview. No Instances or frame work. Separable
-- blend formulas: https://www.w3.org/TR/compositing-1/#blendingseparable
local B = {}
B.Modes = table.freeze({
    "Normal",
    "Multiply",
    "Screen",
    "Overlay",
    "SoftLight",
    "HardLight",
    "Darken",
    "Lighten",
    "ColorDodge",
    "ColorBurn",
    "Difference",
    "Exclusion",
    "Add",
    "Subtract"
})
local modes = {}
for _, name in B.Modes do
    modes[name] = true
end
local WHITE = ColorSequence.new(Color3.new(1, 1, 1))
export type Settings = {
    BlendColor: (Color3 | false)?,
    BlendMode: string?,
    BlendOpacity: number?,
    Color: (Color3 | ColorSequence)?,
    OverlayColor: (Color3 | false)?,
    [string]: unknown
}
local function finite(n: number?): boolean
    return type(n) == "number" and n == n and math.abs(n) < math.huge
end
function B.Tint(settings: Settings?): (Color3 | false)?
    if not settings then
        return nil
    end
    if settings.BlendColor ~= nil then
        return settings.BlendColor
    end
    return settings.OverlayColor -- Older presets and component overrides still work.
end
function B.Compile(settings: Settings)
    local out: Settings = {}
    for _, name in { "BlendColor", "OverlayColor" } do
        local color = settings[name]
        if color ~= nil then
            assert(
                typeof(color) == "Color3" or color == false,
                "Gradient." .. name .. " must be Color3, false, or omitted"
            )
            if color ~= false then
                for _, c in { color.R, color.G, color.B } do
                    assert(finite(c) and c >= 0 and c <= 1, "Gradient." .. name .. " requires RGB values from 0 to 1")
                end
            end
        end
    end
    out.BlendColor = B.Tint(settings)
    if settings.BlendOpacity ~= nil then
        assert(
            finite(settings.BlendOpacity) and settings.BlendOpacity >= 0 and settings.BlendOpacity <= 1,
            "Gradient.BlendOpacity must be between 0 and 1"
        )
        out.BlendOpacity = settings.BlendOpacity
    end
    if settings.BlendMode ~= nil then
        assert(modes[settings.BlendMode], "Unknown Gradient.BlendMode: " .. tostring(settings.BlendMode))
        out.BlendMode = settings.BlendMode
    end
    return out
end
function B.Channel(base: number, top: number, mode: string): number
    local result
    if mode == "Normal" then
        result = top
    elseif mode == "Multiply" then
        result = base * top
    elseif mode == "Screen" then
        result = base + top - base * top
    elseif mode == "Overlay" then
        result = if base <= 0.5 then 2 * base * top else 1 - 2 * (1 - base) * (1 - top)
    elseif mode == "HardLight" then
        result = if top <= 0.5 then 2 * base * top else 1 - 2 * (1 - base) * (1 - top)
    elseif mode == "SoftLight" then
        if top <= 0.5 then
            result = base - (1 - 2 * top) * base * (1 - base)
        else
            local d = if base <= 0.25 then ((16 * base - 12) * base + 4) * base else math.sqrt(base)
            result = base + (2 * top - 1) * (d - base)
        end
    elseif mode == "Darken" then
        result = math.min(base, top)
    elseif mode == "Lighten" then
        result = math.max(base, top)
    elseif mode == "ColorDodge" then
        result = if base == 0 then 0 else if top == 1 then 1 else math.min(1, base / (1 - top))
    elseif mode == "ColorBurn" then
        result = if base == 1 then 1 else if top == 0 then 0 else 1 - math.min(1, (1 - base) / top)
    elseif mode == "Difference" then
        result = math.abs(base - top)
    elseif mode == "Exclusion" then
        result = base + top - 2 * base * top
    elseif mode == "Add" then
        result = base + top
    elseif mode == "Subtract" then
        result = base - top
    else
        error("Unknown Gradient.BlendMode: " .. mode)
    end
    return math.clamp(result, 0, 1)
end
function B.Apply(source: ColorSequence, tint: Color3, mode: string, opacity: number): ColorSequence
    if
        opacity == 0
        or ((mode == "Overlay" or mode == "SoftLight" or mode == "HardLight") and tint == Color3.new(0.5, 0.5, 0.5))
    then
        return source
    end
    local function blend(base: Color3): Color3
        local function channel(c: number, top: number): number
            return c + (B.Channel(c, top, mode) - c) * opacity
        end
        return Color3.new(channel(base.R, tint.R), channel(base.G, tint.G), channel(base.B, tint.B))
    end
    local candidates = {}
    local keys = source.Keypoints
    for i, a in keys do
        candidates[#candidates + 1] = ColorSequenceKeypoint.new(a.Time, blend(a.Value))
        local b = keys[i + 1]
        if not b then
            break
        end
        local crossings = {}
        local function add(alpha)
            if alpha > 0 and alpha < 1 then
                crossings[#crossings + 1] = a.Time + alpha * (b.Time - a.Time)
            end
        end
        for _, channels in
            {
                { a.Value.R, b.Value.R, tint.R },
                { a.Value.G, b.Value.G, tint.G },
                { a.Value.B, b.Value.B, tint.B }
            }
        do
            local from, to, top = channels[1], channels[2], channels[3]
            if from == to then
                continue
            end
            local threshold
            if mode == "Overlay" then
                threshold = 0.5
            elseif mode == "Darken" or mode == "Lighten" or mode == "Difference" or mode == "Subtract" then
                threshold = top
            elseif mode == "Add" or mode == "ColorDodge" or mode == "ColorBurn" then
                threshold = 1 - top
            elseif mode == "SoftLight" then
                threshold = 0.25
            end
            if threshold then
                add((threshold - from) / (to - from))
            end
            -- Dodge with white and Burn with black have discontinuities at the endpoints.
            -- A native ColorSequence approximates them with short ramps.
            if mode == "ColorDodge" and top == 1 then
                add((0.00001 - from) / (to - from))
            end
            if mode == "ColorBurn" and top == 0 then
                add((0.99999 - from) / (to - from))
            end
        end
        if mode == "SoftLight" then
            for step = 1, 31 do
                add(step / 32)
            end
        end
        table.sort(crossings)
        for _, time in crossings do
            if time - candidates[#candidates].Time > 0.000001 and b.Time - time > 0.000001 then
                candidates[#candidates + 1] =
                    ColorSequenceKeypoint.new(time, blend(a.Value:Lerp(b.Value, (time - a.Time) / (b.Time - a.Time))))
            end
        end
    end
    if #candidates <= 20 then
        return ColorSequence.new(candidates)
    end
    -- Bounded approximation to Roblox's 20-key limit. Preserve endpoints and repeatedly
    -- add the knot with the largest RGB interpolation error.
    local retained = { 1, #candidates }
    while #retained < 20 do
        local best: number?, slot: number?, error: number = nil, nil, -1
        for i = 1, #retained - 1 do
            local a, b = candidates[retained[i]], candidates[retained[i + 1]]
            for j = retained[i] + 1, retained[i + 1] - 1 do
                local key = candidates[j]
                local value = a.Value:Lerp(b.Value, (key.Time - a.Time) / (b.Time - a.Time))
                local distance = math.max(
                    math.abs(value.R - key.Value.R),
                    math.abs(value.G - key.Value.G),
                    math.abs(value.B - key.Value.B)
                )
                if distance > error then
                    best, slot, error = j, i + 1, distance
                end
            end
        end
        if not best or error < 0.000001 then
            break
        end
        table.insert(retained, slot :: number, best)
    end
    local result = {}
    for _, i in retained do
        result[#result + 1] = candidates[i]
    end
    return ColorSequence.new(result)
end
type BlendCache = {
    _blendMode: string?,
    _blendOpacity: number?,
    _blendResult: ColorSequence?,
    _blendSource: (Color3 | ColorSequence)?,
    _blendTint: (Color3 | false)?
}
function B.Resolve(
    base: (ColorSequence | Settings)?,
    override: (ColorSequence | Settings)?,
    cache: BlendCache
): ColorSequence
    local function get<T>(read: (ColorSequence | Settings) -> T?, fallback: T): T
        local value = if override then read(override) else nil
        if value == nil and base then
            value = read(base)
        end
        return if value == nil then fallback else value
    end
    -- Resolve the call-site Color first, then apply the layer's blend. Every explicit
    -- blend override wins independently, including BlendColor=false.
    local source: Color3 | ColorSequence = get(function(settings)
        return if typeof(settings) == "ColorSequence" then settings else settings.Color
    end, WHITE)
    local tint: Color3 | false = get(function(settings)
        return if typeof(settings) == "ColorSequence" then nil else B.Tint(settings)
    end, false)
    local mode: string = get(function(settings)
        return if typeof(settings) == "ColorSequence" then nil else settings.BlendMode
    end, "Overlay")
    local opacity: number = get(function(settings)
        return if typeof(settings) == "ColorSequence" then nil else settings.BlendOpacity
    end, 1)
    if
        cache._blendSource == source
        and cache._blendTint == tint
        and cache._blendMode == mode
        and cache._blendOpacity == opacity
    then
        return cache._blendResult :: ColorSequence
    end
    local color: ColorSequence = if typeof(source) == "Color3" then ColorSequence.new(source) else source
    local result = if tint == false or opacity == 0 then color else B.Apply(color, tint, mode, opacity)
    cache._blendSource, cache._blendTint, cache._blendMode, cache._blendOpacity, cache._blendResult =
        source, tint, mode, opacity, result
    return result
end
return table.freeze(B)
