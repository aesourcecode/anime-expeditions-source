-- Content-owned unlock definitions shared by UI and item handlers.
export type Location = {
    ActName: string,
    Gamemode: string,
    MapName: string
}
export type Definition = Location & { Source: Location? }
export type Unlocks = { [string]: { [string]: { [string]: boolean } } }

const Items: { [string]: Definition } = {
    -- CrumblingFragment = { Gamemode = "Raid", MapName = "SpiritCity", ActName = "Act 4",
    -- Source = { Gamemode = "Story", MapName = "HuecoMundo", ActName = "Act 2" }, },
}
const ActUnlocks = { Items = Items }

function ActUnlocks.Find(gamemode: string?, mapName: string?, actName: string?): (string?, Definition?)
    for item, definition in ActUnlocks.Items do
        if definition.Gamemode == gamemode and definition.MapName == mapName and definition.ActName == actName then
            return item, definition
        end
    end
    return nil
end

function ActUnlocks.IsUnlocked(unlockedActs: Unlocks?, definition: Definition?): boolean
    if not definition then
        return false
    end
    local modes = unlockedActs and unlockedActs[definition.Gamemode]
    local maps = modes and modes[definition.MapName]
    return not not (maps and maps[definition.ActName])
end

function ActUnlocks.GetLabel(information, definition: Location): string
    local maps = information.Maps
    local mapInfo = maps:GetMapData(definition.Gamemode, definition.MapName) or {}
    local preview = mapInfo.PreviewInfo or maps.PreviewInfo[definition.MapName] or {}
    local name = preview.DisplayName or definition.MapName
    return `{name} - {definition.ActName}`
end

return ActUnlocks
