-- Named property snapshots, separate from the layer clipboard. No live model, GUI, or
-- Instance references are retained. Validate the complete paste once.
local S = require(script.Parent.Schema)
type Entry = {
    Clear: boolean?,
    Path: string,
    Value: unknown
}
export type Data = { Properties: { Entry }, Version: number }
local Clipboard = {}
local function array(value: unknown, maximum: number)
    assert(type(value) == "table" and getmetatable(value) == nil, "Properties must be a plain array")
    local count = 0
    for key in value do
        assert(
            type(key) == "number" and key % 1 == 0 and key >= 1 and key <= #value,
            "Properties must be a dense array"
        )
        count += 1
    end
    assert(count == #value and count > 0 and count <= maximum, "Select one or more properties to copy")
end
function Clipboard.Validate(data: unknown): Data
    assert(type(data) == "table" and getmetatable(data) == nil and data.Version == 1, "Unsupported property clipboard")
    const record = data :: { [unknown]: unknown }
    for key in record do
        assert(key == "Version" or key == "Properties", "Unknown property clipboard field")
    end
    array(record.Properties, #S.Fields)
    local seen = {}
    for _, raw in record.Properties :: { unknown } do
        assert(type(raw) == "table" and getmetatable(raw) == nil, "Invalid copied property")
        const entry = raw :: { [unknown]: unknown }
        for key in entry do
            assert(key == "Path" or key == "Value" or key == "Clear", "Unknown copied property field")
        end
        assert(
            type(entry.Path) == "string" and S.ByPath[entry.Path] and not seen[entry.Path],
            "Unknown or duplicate copied property: " .. tostring(entry.Path)
        )
        assert(
            (entry.Clear == true and entry.Value == nil) or (entry.Clear == nil and entry.Value ~= nil),
            "Invalid copied property value"
        )
        seen[entry.Path] = true
    end
    return data :: Data
end
function Clipboard.Capture(config, paths)
    S.Validate(config)
    assert(not config.Layers, "Copy properties from one layer")
    array(paths, #S.Fields)
    local data = { Version = 1, Properties = {} }
    for _, path in paths do
        local field = S.ByPath[path]
        assert(field, "Unknown property: " .. tostring(path))
        assert(
            not field.Group.Key or config[field.Group.Key] ~= nil,
            "Add the optional group before copying its properties"
        )
        -- Copy displayed defaults too: a missing Speed must paste zero, not retain the
        -- destination's Speed. Explicit Clear represents optional nil values.
        local value = S.Clone(S.Get(config, path))
        data.Properties[#data.Properties + 1] =
            { Path = path, Value = value, Clear = if value == nil then true else nil }
    end
    return Clipboard.Validate(data)
end
function Clipboard.Merge(config, data: unknown)
    const validated = Clipboard.Validate(data)
    local out = S.Clone(config)
    local function put(entry: Entry)
        local field = S.ByPath[entry.Path]
        local parent = if field.Group.Key then out[field.Group.Key] else out
        parent[field.Name] = S.Clone(entry.Value)
        if entry.Path == "Gradient.BlendColor" then
            parent.OverlayColor = nil
        end
    end
    -- Apply root fields first so newly added groups use the pasted Space.
    for _, entry in validated.Properties do
        if not S.ByPath[entry.Path].Group.Key then
            put(entry)
        end
    end
    -- Add groups before writing any of their leaves, so explicit clears are honored
    -- regardless of selection order. Clone the destination only once.
    for _, entry in validated.Properties do
        local group = S.ByPath[entry.Path].Group
        if group.Key and not out[group.Key] and not entry.Clear then
            out[group.Key] = S.GroupDefaults(out, group)
        end
    end
    for _, entry in validated.Properties do
        local key = S.ByPath[entry.Path].Group.Key
        if key and out[key] then
            put(entry)
        end
    end
    S.Validate(out) -- Cross-field constraints are checked before touching the model.
    return out
end
return Clipboard
