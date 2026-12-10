-- Studio-only client probe for Scenarios.EventMenuLighting, which clones it into Ricky's
-- PlayerGui. Exposes a BindableFunction so MCP probes can read the client's lighting and
-- close menus.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes")) :: any

local function getState(): { [string]: any }
    local children = {}
    for _, child in Lighting:GetChildren() do
        table.insert(children, child.ClassName .. ":" .. child.Name)
    end
    table.sort(children)
    local clouds = {}
    for _, child in workspace.Terrain:GetChildren() do
        if child:IsA("Clouds") then
            table.insert(clouds, tostring(child.Color))
        end
    end
    local override = Nodes.GET_LIGHTING_OVERRIDE:TryInvokeSelf()
    local base = Nodes.GET_LIGHTING:TryInvokeSelf()
    return {
        Ambient = tostring(Lighting.Ambient),
        Brightness = Lighting.Brightness,
        ClockTime = Lighting.ClockTime,
        Exposure = Lighting.ExposureCompensation,
        Children = table.concat(children, ","),
        TerrainClouds = table.concat(clouds, ";"),
        Override = if override then override:GetFullName() else "none",
        Base = if base then base:GetFullName() else "none",
        ActiveMenu = Nodes.GET_ACTIVE_MENU:TryInvokeSelf() or "none"
    }
end

local probe = Instance.new("BindableFunction")
probe.Name = "Probe"
probe.OnInvoke = function(action: string, ...: any): any
    if action == "State" then
        return getState()
    elseif action == "Toggle" then
        Nodes.TOGGLE_MENU:FireSelf(...)
        return true
    end
    error(`unknown probe action {action}`)
end
probe.Parent = script
