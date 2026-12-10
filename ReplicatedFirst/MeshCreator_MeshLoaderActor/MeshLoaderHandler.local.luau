local RunService = game:GetService("RunService")
local MeshLoader = require("./MeshLoader")
const tracked: {
    [MeshPart]: {
        Connections: { RBXScriptConnection },
        Loader: MeshLoader.Class?
    }
} =
    {}

const function untrack(part: MeshPart)
    const state = tracked[part]
    if not state then
        return
    end
    tracked[part] = nil
    if state.Loader then
        state.Loader:Destroy()
    end
    for _, connection in state.Connections do
        connection:Disconnect()
    end
end

const function reload(part: MeshPart)
    const state = tracked[part]
    if not state then
        return
    end
    if state.Loader then
        state.Loader:Destroy()
        state.Loader = nil
    end
    local loader: MeshLoader.Class?
    const success, failure = pcall(function()
        loader = MeshLoader.new(part, MeshLoader.LoadMeshSaveFile(part))
        state.Loader = loader
        if loader then
            loader:CreateEditableMesh()
        end
    end)
    if not success then
        if loader then
            loader:Destroy()
        end
        if state.Loader == loader then
            state.Loader = nil
        end
        warn(`Unable to load saved mesh "{part.Name}". {tostring(failure)}`)
    end
end

const function onMeshAdded(child: Instance)
    if not child:IsA("MeshPart") or not child:IsDescendantOf(workspace) or tracked[child] then
        return
    end
    const part = child :: MeshPart
    const state = { Connections = {} :: { RBXScriptConnection }, Loader = nil :: MeshLoader.Class? }
    tracked[part] = state
    table.insert(
        state.Connections,
        part.ChildAdded:Connect(function(saveFile)
            if saveFile.Name == "MeshSaveFile" then
                reload(part)
            end
        end)
    )
    table.insert(
        state.Connections,
        part.ChildRemoved:Connect(function(saveFile)
            if saveFile.Name == "MeshSaveFile" then
                reload(part)
            end
        end)
    )
    table.insert(
        state.Connections,
        part.AncestryChanged:Connect(function()
            if not part:IsDescendantOf(workspace) then
                untrack(part)
            end
        end)
    )
    table.insert(
        state.Connections,
        part.Destroying:Connect(function()
            untrack(part)
        end)
    )
    reload(part)
end

if (RunService:IsRunning() and not plugin) or (RunService:IsEdit() and plugin) then
    const added = workspace.DescendantAdded:Connect(onMeshAdded)
    script.Destroying:Connect(function()
        added:Disconnect()
        for part in tracked do
            untrack(part)
        end
    end)
    for _, child in workspace:GetDescendants() do
        onMeshAdded(child)
    end
end
