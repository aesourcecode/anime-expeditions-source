local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local IS_SERVER = RunService:IsServer()
local RemoteFolder

-- Only create the folder on the server
if IS_SERVER then
    RemoteFolder = ReplicatedStorage:FindFirstChild("RemoteObjects") or Instance.new("Folder")
    RemoteFolder.Name = "RemoteObjects"
    RemoteFolder.Parent = ReplicatedStorage
else
    RemoteFolder = ReplicatedStorage:WaitForChild("RemoteObjects", 10)
    if not RemoteFolder then
        error("[Comm] RemoteObjects folder not found in ReplicatedStorage after 10s")
    end
end

const Promise = require("@packages/Promise")

local VALID_TYPES = {
    RemoteEvent = true,
    RemoteFunction = true,
    BindableEvent = true,
    BindableFunction = true
}

local Comm = {}
local Cache = {}
local Connections = {} -- [remoteKey] = { RBXScriptConnection, ... }

local function getCacheKey(name, remoteType)
    return tostring(name) .. "|" .. tostring(remoteType)
end

local function wrapRemote(remote, remoteType, remoteKey)
    if remoteType == "RemoteEvent" then
        local wrapper = {}

        if IS_SERVER then
            function wrapper:FireAllClients(...)
                remote:FireAllClients(...)
            end

            function wrapper:FireClient(player, ...)
                remote:FireClient(player, ...)
            end

            function wrapper:Connect(callback)
                local conn = remote.OnServerEvent:Connect(callback)
                Connections[remoteKey] = Connections[remoteKey] or {}
                table.insert(Connections[remoteKey], conn)
                return conn
            end
        else
            function wrapper:FireServer(...)
                remote:FireServer(...)
            end

            function wrapper:Connect(callback)
                local conn = remote.OnClientEvent:Connect(callback)
                Connections[remoteKey] = Connections[remoteKey] or {}
                table.insert(Connections[remoteKey], conn)
                return conn
            end
        end

        return wrapper
    elseif remoteType == "RemoteFunction" then
        local wrapper = {}

        if IS_SERVER then
            function wrapper:SetCallback(callback)
                remote.OnServerInvoke = callback
            end

            function wrapper:InvokeClient(player, ...)
                local args = { ... }
                return Promise.new(function(resolve, reject)
                    local success, result = pcall(function()
                        return remote:InvokeClient(player, table.unpack(args))
                    end)
                    if success then
                        resolve(result)
                    else
                        reject(result)
                    end
                end)
            end
        else
            function wrapper:SetCallback(callback)
                remote.OnClientInvoke = callback
            end

            function wrapper:InvokeServer(...)
                local args = { ... }
                return Promise.new(function(resolve, reject)
                    local success, result = pcall(function()
                        return remote:InvokeServer(table.unpack(args))
                    end)
                    if success then
                        resolve(result)
                    else
                        reject(result)
                    end
                end)
            end
        end

        return wrapper
    elseif remoteType == "BindableEvent" then
        local wrapper = {}

        function wrapper:Fire(...)
            remote:Fire(...)
        end

        function wrapper:Connect(callback)
            local conn = remote.Event:Connect(callback)
            Connections[remoteKey] = Connections[remoteKey] or {}
            table.insert(Connections[remoteKey], conn)
            return conn
        end

        return wrapper
    elseif remoteType == "BindableFunction" then
        local wrapper = {}

        function wrapper:SetCallback(callback)
            remote.OnInvoke = callback
        end

        function wrapper:Invoke(...)
            return remote:Invoke(...)
        end

        return wrapper
    end

    error(`[Comm] Unsupported remote type for wrapping: {remoteType}`)
end

function Comm:Get(name: string, remoteType: string)
    assert(typeof(name) == "string", "Remote name must be a string")
    assert(VALID_TYPES[remoteType], `[Comm] Invalid remote type: {remoteType}`)

    local remoteKey = getCacheKey(name, remoteType)

    -- Clean cache if the remote is missing from folder (deleted at runtime)
    local cached = Cache[remoteKey]
    if cached then
        local remoteObj = RemoteFolder:FindFirstChild(name)
        if not remoteObj or remoteObj.ClassName ~= remoteType then
            Cache[remoteKey] = nil
            cached = nil
        end
    end

    if cached then
        return cached
    end

    local remote = RemoteFolder:FindFirstChild(name)

    if not remote then
        if IS_SERVER then
            remote = Instance.new(remoteType)
            remote.Name = name
            remote.Parent = RemoteFolder
        else
            remote = RemoteFolder:WaitForChild(name, 10)
            if not remote then
                warn(`[Comm] Remote '{name}' (type: {remoteType}) was not found in RemoteObjects after 10 seconds.`)
                return nil
            end
        end
    end

    -- Double-check type for safety
    if remote.ClassName ~= remoteType then
        error(`[Comm] Remote '{name}' exists but is of type {remote.ClassName}, expected {remoteType}`)
    end

    local wrapped = wrapRemote(remote, remoteType, remoteKey)
    Cache[remoteKey] = wrapped
    return wrapped
end

function Comm:Disconnect(name: string, remoteType: string)
    local remoteKey = getCacheKey(name, remoteType)
    local conns = Connections[remoteKey]
    if conns then
        for _, conn in ipairs(conns) do
            if typeof(conn) == "RBXScriptConnection" and conn.Connected then
                conn:Disconnect()
            end
        end
        Connections[remoteKey] = nil
    end
end

return Comm
