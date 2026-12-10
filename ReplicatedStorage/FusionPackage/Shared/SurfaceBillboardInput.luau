-- Surface canvases with detached Adornees need their renderer's projection for pointer
-- hit testing. The tooltip controller stays independent of the renderer.
type Query = (viewportPosition: Vector2) -> { GuiObject }
type IsManaged = (guiObject: GuiObject) -> boolean
type Provider = {
    Query: Query,
    IsManaged: IsManaged?
}

local providers: { Provider } = {}
local empty: { GuiObject } = table.freeze({})

local SurfaceBillboardInput = {}

function SurfaceBillboardInput.Register(query: Query, isManaged: IsManaged?): () -> ()
    local provider: Provider = { Query = query, IsManaged = isManaged }
    table.insert(providers, provider)
    local registered = true

    return function()
        if not registered then
            return
        end
        registered = false
        local index = table.find(providers, provider)
        if index then
            table.remove(providers, index)
        end
    end
end

function SurfaceBillboardInput.IsManaged(guiObject: GuiObject): boolean
    for index = #providers, 1, -1 do
        local isManaged = providers[index].IsManaged
        if isManaged and isManaged(guiObject) then
            return true
        end
    end
    return false
end

-- Coordinates match Camera:WorldToViewportPoint and GetMouseLocation: raw viewport
-- pixels, without subtracting the top-bar inset. Each provider returns its enabled,
-- visible hits front-to-back. More recently mounted providers are considered first; the
-- usual single-provider path adds no copy.
function SurfaceBillboardInput.QueryAtViewportPosition(viewportPosition: Vector2): { GuiObject }
    local count = #providers
    if count == 0 then
        return empty
    elseif count == 1 then
        return providers[1].Query(viewportPosition)
    end

    local hits: { GuiObject } = {}
    local seen: { [GuiObject]: boolean } = {}
    for index = count, 1, -1 do
        for _, guiObject in providers[index].Query(viewportPosition) do
            if not seen[guiObject] then
                seen[guiObject] = true
                table.insert(hits, guiObject)
            end
        end
    end
    return hits
end

return SurfaceBillboardInput
