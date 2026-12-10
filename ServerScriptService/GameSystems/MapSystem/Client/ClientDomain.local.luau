local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local VisualEffects = Assets:WaitForChild("VisualEffects")
local Domains = VisualEffects:WaitForChild("Domains")

local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local ReplicaClient = require("@game/ReplicatedStorage/Shared/ReplicaClientBindings")

local vfxClasses = {
    ParticleEmitter = true,
    Beam = true,
    Trail = true,
    PointLight = true,
    SpotLight = true
}

local function hideMap(map: Model, maid: Maid.Class)
    local holder = Instance.new("ViewportFrame")
    holder.Parent = map.Parent

    local paths = map:QueryDescendants(".Path")
    for _, obj in paths do
        obj.Parent = holder.Parent
    end

    map.Parent = holder
    map:SetAttribute("hidden", true)

    maid:Add(function()
        if map and map.Parent then
            map.Parent = game.Players.LocalPlayer.PlayerGui
            map.Parent = holder.Parent

            for _, obj in paths do
                obj.Parent = map
            end

            map:SetAttribute("hidden", nil)
        end

        holder:Destroy()
    end)
end

local function createDomain(replica: ReplicaClient.Replica, maid: Maid.Class)
    local replicaData = replica.Data

    local domainData = replicaData.DomainData
    local domainName = domainData.Name
    local domainPivot = domainData.CFrame
    local domainDuration = domainData.Duration

    local domainAsset = Domains:FindFirstChild(domainName)
    if not domainAsset then
        warn(`Unable to find asset for domain: {domainName}`)
        return
    end

    local baseMap = replicaData.Map
    if not baseMap or baseMap:HasTag("DomainDisabled") then
        return
    end
    hideMap(baseMap, maid)

    Nodes.MAP_LOAD_SETTINGS:InvokeSelf(domainAsset.Name, domainAsset, true)
    maid:Add(function()
        if not baseMap or not baseMap.Parent then
            return
        end
        local mapName = replica.Data.Parameters and replica.Data.Parameters.MapName
        Nodes.MAP_LOAD_SETTINGS:InvokeSelf(mapName, baseMap, true)
    end)

    local domain = domainAsset:Clone()
    domain.Parent = game.Workspace.CurrentCamera
    domain:PivotTo(domainPivot)
    maid:Add(domain)

    Nodes.DOMAIN_ADDED:FireSelf(domain)
    maid:Add(function()
        Nodes.DOMAIN_REMOVED:FireSelf(domain)
    end)

    if domainDuration then
        maid:Add(task.delay(domainDuration, function()
            maid:Destroy()
        end))
    end
end

ReplicaClient.OnNew("MapData", function(replica: ReplicaClient.Replica)
    local maid = Maid.new()
    replica.Maid:Add(maid)

    replica:OnSet({ "DomainData" }, function(newData)
        maid:Destroy()

        if not Nodes.GET_SETTING_VALUE:InvokeSelf("AbilityVFXEnabled") then
            return
        end

        if newData and next(newData) then
            createDomain(replica, maid)
        end
    end)

    replica.OnClientEvent:Connect(function(action)
        if action == "ResetDomain" and maid then
            maid:Destroy()
        end
    end)

    replica:OnSet({ "Map" }, function(newMap)
        maid:Destroy()
    end)
end)
