local Registry = {}
local services = {}
local inited = {}

local RunService = game:GetService("RunService")

-- Registers a service under a name
function Registry:Register(name: string, service)
    assert(typeof(name) == "string", "Service name must be a string")
    assert(typeof(service) == "table", "Service must be a table")
    assert(not services[name], `Service "{name}" already registered`)
    services[name] = service
end

-- Retrieves a service by name (must already be registered)
function Registry:Get(name: string)
    assert(typeof(name) == "string", "Service name must be a string")
    local service = services[name]
    if not service and RunService:IsClient() then
        -- Complete Network and require Promise only when a remote method is invoked.
        local clientMetatable = {
            __index = function(_, methodName)
                return function(_, ...)
                    script.Parent:WaitForChild("Bootstrap")
                    const Bootstrap = require("./Bootstrap")
                    const Network = Bootstrap.load(function()
                        return Registry
                    end)
                    const Promise = require("@packages/Promise")

                    local remote = Network.Comm:Get(name .. ":" .. methodName, "RemoteFunction")
                    local args = table.pack(...)

                    return Promise.new(function(resolve, reject)
                        task.spawn(function()
                            local ok, result = pcall(function()
                                return remote:InvokeServer(table.unpack(args, 1, args.n))
                            end)
                            if ok then
                                resolve(result) -- ✅ payload only
                            else
                                reject(result)
                            end
                        end)
                    end)
                end
            end
        }

        local proxy = setmetatable({
            Name = name,
            Client = setmetatable({}, clientMetatable)
        }, {
            __index = function(tbl, key)
                -- If accessing a method, forward to Client table
                if tbl.Client and tbl.Client[key] then
                    return tbl.Client[key]
                end
                return rawget(tbl, key)
            end
        })
        services[name] = proxy
        service = proxy
    end
    assert(service, `Service "{name}" not found in registry`)
    return service
end

-- Returns all registered services
function Registry:GetAll()
    return services
end

-- Marks a service as having completed Init
function Registry:MarkInited(name: string)
    inited[name] = true
end

-- Checks if a service has been initialized
function Registry:IsInited(name: string)
    return inited[name] == true
end

-- Injects dependencies into a service from a list Example: MyService.Dependencies = {
-- "WaveService", "AudioService" }
function Registry:Inject(service)
    assert(typeof(service) == "table", "Inject expects a service table")

    local deps = rawget(service, "Dependencies")
    if typeof(deps) ~= "table" then
        return
    end

    for _, depName in ipairs(deps) do
        assert(typeof(depName) == "string", "Dependency names must be strings")
        local dep = Registry:Get(depName)
        service[depName] = dep

        -- Client: If dependency is a proxy, forward .Client methods directly for
        -- convenience
        if RunService:IsClient() and typeof(dep) == "table" and typeof(dep.Client) == "table" then
            setmetatable(dep, {
                __index = function(tbl, methodName)
                    local clientFn = dep.Client[methodName]
                    if clientFn then
                        return clientFn
                    else
                        return rawget(tbl, methodName)
                    end
                end
            })
        end
    end
end

-- Expose client-facing stubs if running on the client
if RunService:IsClient() then
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local RemoteServices = ReplicatedStorage:FindFirstChild("RemoteServices")
    if RemoteServices then
        for _, module in pairs(RemoteServices:GetChildren()) do
            if module:IsA("ModuleScript") then
                local ok, service = pcall(require, module)
                if ok and typeof(service) == "table" and service.Name then
                    services[service.Name] = service
                end
            end
        end
    end
end

return Registry
