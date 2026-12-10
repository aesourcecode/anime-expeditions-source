local Model = require(script.Parent.LayoutModel)

export type Profile = {
    Containers: { [string]: { string } },
    Hidden: { string }
}
export type Saved = {
    Version: number,
    Profiles: { [string]: { [string]: Profile } }
}

local Overrides = {}
local devices = { "Desktop", "Touch" }
local contexts = { "Lobby", "Match" }

local function sameList(a, b)
    if #a ~= #b then
        return false
    end
    for index, id in a do
        if b[index] ~= id then
            return false
        end
    end
    return true
end

local function sameLayout(a, b)
    if not sameList(a.Hidden, b.Hidden) then
        return false
    end
    for _, container in Model.ContainerOrder do
        if not sameList(a.Containers[container], b.Containers[container]) then
            return false
        end
    end
    return true
end

-- Absence is intentional: it means the native layout owns every measurement. Never
-- serialize editor coordinates, sizes, fixture availability or animations.
function Overrides.FromSnapshot(snapshot: Model.Snapshot): Saved?
    local profiles = {}
    for _, device in devices do
        local changed = {}
        for _, context in contexts do
            local profile = snapshot.Profiles[device][context]
            if not sameLayout(profile, Model.Default(context)) then
                changed[context] = {
                    Containers = Model.Clone(profile.Containers),
                    Hidden = table.clone(profile.Hidden)
                }
            end
        end
        if next(changed) then
            profiles[device] = changed
        end
    end
    return if next(profiles) then { Version = 1, Profiles = profiles } else nil
end

-- Bounded, complete ID lists: malformed or unsupported data uses the original HUD.
-- Availability never comes from saved data; the live controller owns it.
function Overrides.Validate(saved: any): boolean
    if saved == nil then
        return true
    end
    if type(saved) ~= "table" or saved.Version ~= 1 or type(saved.Profiles) ~= "table" then
        return false
    end
    for key in saved do
        if key ~= "Version" and key ~= "Profiles" then
            return false
        end
    end
    for device, profiles in saved.Profiles do
        if not table.find(devices, device) or type(profiles) ~= "table" then
            return false
        end
        for context, profile in profiles do
            if not table.find(contexts, context) or type(profile) ~= "table" then
                return false
            end
            if type(profile.Containers) ~= "table" or type(profile.Hidden) ~= "table" then
                return false
            end
            for key in profile do
                if key ~= "Containers" and key ~= "Hidden" then
                    return false
                end
            end
            for key in profile.Containers do
                if not table.find(Model.ContainerOrder, key) then
                    return false
                end
            end
            local seen = {}
            for _, container in { "Left", "Right", "BottomLeft", "Hidden" } do
                local list = if container == "Hidden" then profile.Hidden else profile.Containers[container]
                if type(list) ~= "table" or #list > 32 then
                    return false
                end
                local count = 0
                for index, id in list do
                    count += 1
                    if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #list then
                        return false
                    end
                    if type(id) ~= "string" or #id > 40 or seen[id] then
                        return false
                    end
                    local entry = Model.Entry(id)
                    if not entry or not table.find(entry.Contexts, context) then
                        return false
                    end
                    seen[id] = true
                end
                if count ~= #list then
                    return false
                end
            end
            for _, entry in Model.Entries(context) do
                if not seen[entry.Id] then
                    return false
                end
            end
        end
    end
    return true
end

function Overrides.Get(saved: Saved?, context: string, device: string): Profile?
    if not Overrides.Validate(saved) or not saved then
        return nil
    end
    local profiles = saved.Profiles[device]
    return profiles and profiles[context]
end

function Overrides.ToSnapshot(saved: Saved?): Model.Snapshot
    local snapshot = Model.Create()
    if not Overrides.Validate(saved) or not saved then
        return snapshot
    end
    for device, profiles in saved.Profiles do
        for context, profile in profiles do
            snapshot.Profiles[device][context] = {
                Containers = Model.Clone(profile.Containers),
                Hidden = table.clone(profile.Hidden),
                LastLocation = {}
            }
        end
    end
    return snapshot
end

-- Resolve existing records, including their original native constructors, callbacks and
-- state. An override cannot create/unlock a missing HUD control. Unregistered future
-- controls stay in their native container.
function Overrides.Resolve(nativeContainers, saved: Saved?, context: string, device: string)
    local profile = Overrides.Get(saved, context, device)
    if not profile then
        return nativeContainers, false
    end

    local nativeById = {}
    for _, records in nativeContainers do
        for _, record in records do
            nativeById[record.Id] = record
        end
    end
    local resolved, handled = {}, {}
    for _, id in profile.Hidden do
        handled[id] = true
    end
    for _, container in Model.ContainerOrder do
        local records = {}
        for _, id in profile.Containers[container] do
            handled[id] = true
            if nativeById[id] then
                table.insert(records, nativeById[id])
            end
        end
        resolved[container] = records
    end
    for container, records in nativeContainers do
        resolved[container] = resolved[container] or {}
        for _, record in records do
            if not handled[record.Id] then
                table.insert(resolved[container], record)
            end
        end
    end

    local changed = false
    for container, records in resolved do
        local original = nativeContainers[container] or {}
        if sameList(records, original) then
            resolved[container] = original
        else
            changed = true
        end
    end
    return if changed then resolved else nativeContainers, changed
end

-- Mount boundary for eventual production wiring. Nil/invalid/other-profile overrides call
-- the original constructor directly with the same scope/props. There is no new Frame,
-- UIScale, padding, animation, migration or remount in that branch. Runtime callers must
-- provide their actual custom renderer.
function Overrides.Mount(scope, nativeConstructor, nativeProps, customConstructor, saved, context, device)
    local profile = Overrides.Get(saved, context, device)
    if profile == nil then
        return nativeConstructor(scope, nativeProps)
    end
    return customConstructor(scope, nativeProps, profile)
end

return Overrides
