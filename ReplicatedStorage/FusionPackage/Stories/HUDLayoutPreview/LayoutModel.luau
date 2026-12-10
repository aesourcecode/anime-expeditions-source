local Catalog = require(script.Parent.Catalog)

export type Location = { Container: string, Index: number }
export type Layout = {
    Containers: { [string]: { string } },
    Hidden: { string },
    LastLocation: { [string]: Location }
}
export type Snapshot = { Version: number, Profiles: { [string]: { [string]: Layout } } }
export type Container = {
    Id: string,
    Label: string,
    Position: Vector2,
    Size: Vector2,
    Columns: number,
    Rows: number,
    Cell: Vector2,
    Gap: number,
    Context: string?
}

local LayoutModel = {}
LayoutModel.ContainerOrder = { "Left", "Right", "BottomLeft" }

function LayoutModel.Clone<T>(value: T): T
    if type(value) ~= "table" then
        return value
    end
    local copy = {}
    for key, child in value do
        copy[key] = LayoutModel.Clone(child)
    end
    return copy :: any
end

function LayoutModel.Entry(id: string)
    for _, entry in Catalog do
        if entry.Id == id then
            return entry
        end
    end
    return nil
end

function LayoutModel.Entries(context: string)
    local entries = {}
    for _, entry in Catalog do
        if table.find(entry.Contexts, context) then
            table.insert(entries, entry)
        end
    end
    return entries
end

-- Only the editor overview uses these positions. They are never saved or applied to a
-- native HUD. The runtime adapter keeps the existing parent frames. Dimensions and the
-- 12px internal gap come from the live HUD constructors.
function LayoutModel.ContainerSpecs(context: string, device: string): { Container }
    local touch = device == "Touch"
    local specs = {
        {
            Id = "Left",
            Label = "Left",
            Position = Vector2.new(if touch then 92 else 52, 184),
            Size = Vector2.new(240, 502),
            Columns = 2,
            Rows = 5,
            Cell = Vector2.new(94, 90),
            Gap = 12,
            Context = context
        },
        {
            Id = "Right",
            Label = "Right",
            Position = Vector2.new(if touch then 1276 else 1316, 208),
            Size = Vector2.new(240, 478),
            Columns = 1,
            Rows = 5,
            Cell = Vector2.new(200, 90),
            Gap = 12,
            Context = context
        },
        {
            Id = "BottomLeft",
            Label = "Bottom Left",
            Position = Vector2.new(if touch then 224 else 52, 696),
            Size = Vector2.new(688, 108),
            Columns = 9,
            Rows = 1,
            Cell = Vector2.new(64, 64),
            Gap = 12,
            Context = context
        }
    }
    return specs
end

function LayoutModel.Available(entry, context: string, scenario)
    if not table.find(entry.Contexts, context) then
        return false
    end
    local gate = entry.Gate
    if gate == "Fishing" then
        return scenario.Fishing == true and scenario.Gamemode ~= "Expedition"
    end
    if context ~= "Match" then
        return true
    end
    if gate == "UnitManagement" then
        return scenario.UnitManagement == true
    end
    if gate == "Party" then
        return scenario.Party == true
    end
    if gate == "StageInfo" then
        return scenario.Gamemode ~= "Lobby" and scenario.Gamemode ~= "Sandbox"
    end
    if gate == "AutoPlay" then
        -- The story passes the current Information.AutoPlayUtils blacklist.
        return not (scenario.AutoPlayBlacklist or {})[scenario.Gamemode]
    end
    if gate == "Sandbox" then
        return scenario.Gamemode == "Sandbox"
    end
    return true
end

function LayoutModel.Filter(layout: Layout, context: string, scenario): Layout
    local filtered = LayoutModel.Clone(layout)
    for _, name in { "Left", "Right", "BottomLeft", "Hidden" } do
        local list = if name == "Hidden" then filtered.Hidden else filtered.Containers[name]
        for index = #list, 1, -1 do
            local entry = LayoutModel.Entry(list[index])
            if not entry or not LayoutModel.Available(entry, context, scenario) then
                table.remove(list, index)
            end
        end
    end
    return filtered
end

function LayoutModel.Spec(context: string, device: string, id: string): Container?
    for _, spec in LayoutModel.ContainerSpecs(context, device) do
        if spec.Id == id then
            return spec
        end
    end
    return nil
end

function LayoutModel.Default(context: string): Layout
    local layout = { Containers = {}, Hidden = {}, LastLocation = {} }
    for _, name in LayoutModel.ContainerOrder do
        layout.Containers[name] = {}
    end
    for _, entry in LayoutModel.Entries(context) do
        local home = entry.Home[context]
        if entry.Hidden then
            table.insert(layout.Hidden, entry.Id)
            layout.LastLocation[entry.Id] = { Container = home, Index = 1 }
        else
            table.insert(layout.Containers[home], entry.Id)
        end
    end
    if context == "Match" then
        layout.Containers.BottomLeft = {
            "Fishing",
            "FishingRod",
            "UnitInventory",
            "ItemInventory",
            "Quests",
            "Events",
            "Play"
        }
    end

    return layout
end

function LayoutModel.Create(): Snapshot
    local profiles = {}
    for _, device in { "Desktop", "Touch" } do
        profiles[device] = { Lobby = LayoutModel.Default("Lobby"), Match = LayoutModel.Default("Match") }
    end
    return { Version = 3, Profiles = profiles }
end

function LayoutModel.Locate(layout: Layout, id: string): Location?
    for _, name in LayoutModel.ContainerOrder do
        local index = table.find(layout.Containers[name], id)
        if index then
            return { Container = name, Index = index }
        end
    end
    local index = table.find(layout.Hidden, id)
    return if index then { Container = "Hidden", Index = index } else nil
end

function LayoutModel.SizeFor(entry, spec: Container): Vector2
    if entry.Kind == "Menu" and entry.Width == 90 and spec.Id == "BottomLeft" then
        return Vector2.new(64, 64)
    end
    return Vector2.new(entry.Width, entry.Height)
end

function LayoutModel.Span(entry, spec: Container): number
    local size = LayoutModel.SizeFor(entry, spec)
    return math.ceil((size.X + spec.Gap) / (spec.Cell.X + spec.Gap))
end

-- Native flow: variable-height rows with 12px gaps. Wide Store/Events controls retain
-- 192x64; match actions retain 200x48; Small menu buttons are truly 64x64.
function LayoutModel.Pack(ids: { string }, spec: Container)
    local placements = {}
    local x, y, rowHeight, row = 0, 0, 0, 0
    local width = spec.Size.X - 40
    local height = spec.Size.Y - 44
    local origin = spec.Position + Vector2.new(20, 40)
    for index, id in ids do
        local entry = LayoutModel.Entry(id)
        if not entry then
            return nil
        end
        local size = LayoutModel.SizeFor(entry, spec)
        if size.X > width then
            return nil
        end
        if x > 0 and (spec.Columns == 1 or x + size.X > width) then
            x = 0
            y += rowHeight + spec.Gap
            rowHeight = 0
            row += 1
        end
        if row >= spec.Rows or y + size.Y > height then
            return nil
        end
        local point = origin + Vector2.new(if spec.Id == "Right" then width - size.X else x, y)
        placements[id] = {
            Position = point,
            Size = size,
            Scale = 1,
            SlotPosition = point,
            SlotSize = size,
            Container = spec.Id,
            Index = index
        }
        x += size.X + spec.Gap
        rowHeight = math.max(rowHeight, size.Y)
    end
    return placements
end

function LayoutModel.Placements(layout: Layout, context: string, device: string)
    local placements = {}
    for _, spec in LayoutModel.ContainerSpecs(context, device) do
        local packed = LayoutModel.Pack(layout.Containers[spec.Id], spec)
        if packed then
            for id, placement in packed do
                placements[id] = placement
            end
        end
    end
    return placements
end

local function remove(layout: Layout, location: Location)
    local list = if location.Container == "Hidden" then layout.Hidden else layout.Containers[location.Container]
    table.remove(list, location.Index)
end

function LayoutModel.Move(
    layout: Layout,
    id: string,
    destination: string,
    index: number,
    context: string,
    device: string,
    scenario: any?
)
    local location = LayoutModel.Locate(layout, id)
    local spec = LayoutModel.Spec(context, device, destination)
    local entry = LayoutModel.Entry(id)
    if not location or not spec or not entry or not table.find(entry.Contexts, context) then
        return nil, "This container is unavailable."
    end
    local nextLayout = LayoutModel.Clone(layout)
    remove(nextLayout, location)
    local list = nextLayout.Containers[destination]
    table.insert(list, math.clamp(index, 1, #list + 1), id)
    local visibleList = list
    if scenario then
        visibleList = LayoutModel.Filter(nextLayout, context, scenario).Containers[destination]
    end
    if not LayoutModel.Pack(visibleList, spec) then
        return nil, spec.Label .. " is full. Move or hide a button first."
    end
    nextLayout.LastLocation[id] = nil
    return nextLayout
end

function LayoutModel.Hide(layout: Layout, id: string)
    local entry = LayoutModel.Entry(id)
    local location = LayoutModel.Locate(layout, id)
    if not entry or not location or location.Container == "Hidden" then
        return nil, "Choose a visible button."
    end
    local nextLayout = LayoutModel.Clone(layout)
    remove(nextLayout, location)
    nextLayout.LastLocation[id] = location
    table.insert(nextLayout.Hidden, id)
    return nextLayout
end

function LayoutModel.Restore(layout: Layout, id: string, context: string, device: string, scenario: any?)
    local previous = layout.LastLocation[id]
    local entry = LayoutModel.Entry(id)
    if not entry then
        return nil, "This button is unavailable."
    end
    local preferred = if previous then previous.Container else entry.Home[context]
    local choices = { preferred }
    for _, name in LayoutModel.ContainerOrder do
        if name ~= preferred then
            table.insert(choices, name)
        end
    end
    for _, name in choices do
        local index = if previous and name == preferred then previous.Index else #layout.Containers[name] + 1
        local restored = LayoutModel.Move(layout, id, name, index, context, device, scenario)
        if restored then
            return restored, name
        end
    end
    return nil, "The containers are full. Move or hide a button first."
end

function LayoutModel.HitContainer(point: Vector2, context: string, device: string)
    for _, spec in LayoutModel.ContainerSpecs(context, device) do
        local offset = point - spec.Position
        if offset.X >= 0 and offset.Y >= 0 and offset.X <= spec.Size.X and offset.Y <= spec.Size.Y then
            return spec
        end
    end
    return nil
end

-- Hit-test the pre-drag layout so live reflow cannot move its own insertion targets.
function LayoutModel.Drop(
    layout: Layout,
    id: string,
    spec: Container,
    point: Vector2,
    context: string,
    device: string,
    scenario: any?
)
    local source = LayoutModel.Locate(layout, id)
    local count = #layout.Containers[spec.Id] + 1
    if source and source.Container == spec.Id then
        count -= 1
    end
    local best, bestDistance, reason
    for index = 1, count do
        local candidate, message = LayoutModel.Move(layout, id, spec.Id, index, context, device, scenario)
        if candidate then
            local visible = if scenario then LayoutModel.Filter(candidate, context, scenario) else candidate
            local placement = LayoutModel.Pack(visible.Containers[spec.Id], spec)[id]
            local distance = (point - placement.SlotPosition - placement.SlotSize / 2).Magnitude
            if not bestDistance or distance < bestDistance then
                bestDistance = distance
                best = {
                    Layout = candidate,
                    Placement = placement,
                    Container = spec.Id,
                    Index = index
                }
            end
        else
            reason = message
        end
    end
    return best, reason
end

function LayoutModel.CopyShared(source: Layout, destination: Layout, context: string, device: string, scenario: any?)
    local copied = LayoutModel.Clone(destination)
    local shared = {}
    for _, entry in LayoutModel.Entries(context) do
        if LayoutModel.Locate(source, entry.Id) then
            shared[entry.Id] = true
            remove(copied, LayoutModel.Locate(copied, entry.Id))
        end
    end
    local count = 0
    for _, name in { "Left", "Right", "BottomLeft", "Hidden" } do
        local list = if name == "Hidden" then source.Hidden else source.Containers[name]
        for index, id in list do
            if shared[id] then
                local target = if name == "Hidden" then copied.Hidden else copied.Containers[name]
                if name ~= "Hidden" and not LayoutModel.Spec(context, device, name) then
                    return nil, 0, "The other mode has no " .. name .. " container."
                end
                table.insert(target, math.min(index, #target + 1), id)
                copied.LastLocation[id] = LayoutModel.Clone(source.LastLocation[id])
                count += 1
            end
        end
    end
    for _, spec in LayoutModel.ContainerSpecs(context, device) do
        if not LayoutModel.Pack(copied.Containers[spec.Id], spec) then
            return nil, 0, spec.Label .. " in the other mode is full. Nothing was copied."
        end
    end
    return copied, count
end

return LayoutModel
