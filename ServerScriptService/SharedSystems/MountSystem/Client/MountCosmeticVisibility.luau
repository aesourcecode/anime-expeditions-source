local MountCosmeticVisibility = {}
local bindings = setmetatable({}, { __mode = "k" })
local ATTRIBUTE = "HideCosmeticWhileMounted"

local function cosmeticRoot(object: Instance, character: Model): Model?
    local current = object
    while current and current.Parent ~= character do
        current = current.Parent
    end
    return if current and current:IsA("Model") and current.Name == "COSMETIC_MODEL" then current else nil
end

local function isMarkedPart(part: BasePart, character: Model): boolean
    local current: Instance? = part
    local marked = false
    while current and current ~= character do
        marked = marked or current:GetAttribute(ATTRIBUTE) == true
        if current.Parent == character then
            return current.Name == "COSMETIC_MODEL" and marked
        end
        current = current.Parent
    end
    return false
end

function MountCosmeticVisibility.Bind(player: Player): () -> ()
    local state = bindings[player]
    if not state then
        state = { Count = 0, Closed = false }
        bindings[player] = state
        local watched = {}
        local roots = {}
        local hidden = {}
        local connections = {}
        local character: Model?

        local function restore(part)
            local entry = hidden[part]
            if not entry then
                return
            end
            hidden[part] = nil
            entry.Connection:Disconnect()
            -- A deferred property signal may not have observed an external write yet.
            local current = part.LocalTransparencyModifier
            part.LocalTransparencyModifier = if current == 1 then entry.Original else current
        end

        local function refresh()
            if state.Closed or not character then
                return
            end
            for object in watched do
                if not object:IsA("BasePart") then
                    continue
                end
                if isMarkedPart(object, character) then
                    if hidden[object] then
                        continue
                    end
                    local entry = { Original = object.LocalTransparencyModifier }
                    hidden[object] = entry
                    entry.Connection = object:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
                        if state.Closed or hidden[object] ~= entry then
                            return
                        end
                        local current = object.LocalTransparencyModifier
                        if current == 1 then
                            return
                        end
                        -- Preserve another controller's intended value beneath the
                        -- mounted mask.
                        entry.Original = current
                        object.LocalTransparencyModifier = 1
                    end)
                    object.LocalTransparencyModifier = 1
                else
                    restore(object)
                end
            end
        end

        local function unwatch(object)
            local observers = watched[object]
            if not observers then
                return
            end
            watched[object] = nil
            for _, connection in observers do
                connection:Disconnect()
            end
            restore(object)
        end

        local function watch(object)
            if not cosmeticRoot(object, character) then
                return
            end
            if watched[object] or not (object:IsA("Model") or object:IsA("BasePart")) then
                return
            end
            watched[object] = {
                object:GetAttributeChangedSignal(ATTRIBUTE):Connect(refresh),
                object.AncestryChanged:Connect(refresh)
            }
        end

        local function added(object)
            if state.Closed then
                return
            end
            watch(object)
            for _, descendant in object:GetDescendants() do
                watch(descendant)
            end
            refresh()
        end

        local function removing(object)
            unwatch(object)
            for _, descendant in object:GetDescendants() do
                unwatch(descendant)
            end
        end

        local function updateRoot(root)
            local entry = roots[root]
            if state.Closed or not entry then
                return
            end
            local enabled = root.Parent == character and root.Name == "COSMETIC_MODEL"
            if enabled == entry.Enabled then
                return
            end
            entry.Enabled = enabled
            if enabled then
                entry.Added = root.DescendantAdded:Connect(added)
                entry.Removing = root.DescendantRemoving:Connect(removing)
                added(root)
            else
                if entry.Added then
                    entry.Added:Disconnect()
                end
                if entry.Removing then
                    entry.Removing:Disconnect()
                end
                removing(root)
            end
        end

        local function addRoot(root)
            if state.Closed or roots[root] or not root:IsA("Model") then
                return
            end
            -- Cosmetics are parented before their COSMETIC_MODEL rename.
            roots[root] = {
                Enabled = false,
                Name = root:GetPropertyChangedSignal("Name"):Connect(function()
                    updateRoot(root)
                end)
            }
            updateRoot(root)
        end

        local function removeRoot(root)
            local entry = roots[root]
            if not entry then
                return
            end
            roots[root] = nil
            entry.Name:Disconnect()
            if entry.Added then
                entry.Added:Disconnect()
            end
            if entry.Removing then
                entry.Removing:Disconnect()
            end
            removing(root)
        end

        state.Cleanup = function()
            if state.Closed then
                return
            end
            state.Closed = true
            if bindings[player] == state then
                bindings[player] = nil
            end
            for _, connection in connections do
                connection:Disconnect()
            end
            for root in roots do
                removeRoot(root)
            end
            for object in watched do
                unwatch(object)
            end
            character = nil
        end

        local function attach(nextCharacter)
            if state.Closed or character then
                return
            end
            character = nextCharacter
            table.insert(connections, character.ChildAdded:Connect(addRoot))
            table.insert(connections, character.ChildRemoved:Connect(removeRoot))
            table.insert(connections, character.Destroying:Connect(state.Cleanup))
            for _, root in character:GetChildren() do
                addRoot(root)
            end
        end

        table.insert(
            connections,
            player.CharacterRemoving:Connect(function(oldCharacter)
                if oldCharacter == character then
                    state.Cleanup()
                end
            end)
        )
        if player.Character then
            attach(player.Character)
        else
            table.insert(connections, player.CharacterAdded:Connect(attach))
        end
    end

    state.Count += 1
    local released = false
    return function()
        if released then
            return
        end
        released = true
        state.Count -= 1
        if state.Count == 0 then
            state.Cleanup()
        end
    end
end

return MountCosmeticVisibility
