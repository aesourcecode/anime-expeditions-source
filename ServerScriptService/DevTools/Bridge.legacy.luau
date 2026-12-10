-- Studio-only bridge to ServerStorage.DevTools. Code run from the Studio MCP has its own
-- module cache, so it invokes this BindableFunction to run the harness in the game's
-- context. Does nothing unless this is a Studio playtest of Anime Expeditions Testing
-- with Ricky in it.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local TESTING_PLACE_ID = 130969270913495
local OWNER_USER_ID = 1148018991

if not RunService:IsStudio() or game.PlaceId ~= TESTING_PLACE_ID then
    return
end

local devTools = ServerStorage:WaitForChild("DevTools")

local function start()
    if devTools:FindFirstChild("Bridge") then
        return
    end
    local TestHarness = require(devTools:WaitForChild("TestHarness")) :: any

    local bridge = Instance.new("BindableFunction")
    bridge.Name = "Bridge"
    bridge.OnInvoke = function(action: string, name: string, ...: any): ...any
        if action == "Scenario" then
            local scenarios = devTools:FindFirstChild("Scenarios")
            local scenario = scenarios and scenarios:FindFirstChild(name)
            assert(scenario and scenario:IsA("ModuleScript"), `[DevTools] unknown scenario {name}`)
            return (require(scenario) :: any)(TestHarness, ...)
        elseif action == "Call" then
            local callback = TestHarness[name]
            assert(type(callback) == "function", `[DevTools] unknown harness function {name}`)
            return callback(...)
        end
        error(`[DevTools] unknown action {action}`)
    end
    bridge.Parent = devTools
end

local function onPlayerAdded(player: Player)
    if player.UserId == OWNER_USER_ID then
        start()
    end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
    onPlayerAdded(player)
end
