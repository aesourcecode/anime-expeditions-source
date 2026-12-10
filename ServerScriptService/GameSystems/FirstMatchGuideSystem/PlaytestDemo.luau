-- Studio-only disposable demo. All profile changes target ProfileStore.Mock.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local EnemyHold = require(script.Parent.EnemyHold)
local Information = require(ReplicatedStorage.Shared.Information)
local Maid = require("@packages/Maid")
local Nodes = require(ReplicatedStorage.Nodes)
local OnboardingFunnel = require(game:GetService("ServerScriptService").SharedSystems.AnalyticSystem.OnboardingFunnel)
local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local Policy = require(script.Parent.Policy)
local remoteFolder = ReplicatedStorage:WaitForChild("FirstMatchGuidePlaytest")
local Access = require(remoteFolder.Access)
local Demo = { Current = nil, Events = {}, Prepared = {} }

local function checkStudio(player)
    assert(RunService:IsStudio() and workspace:GetAttribute("FirstMatchGuidePlaytest") == true, "Demo is Studio-only")
    assert(Access.IsAllowed(player), "The Studio demo is not enabled")
    assert(player:GetAttribute("FirstMatchGuideMockProfile") == true, "Mock profile mode is required")
    assert(#Players:GetPlayers() == 1, "Demo requires exactly one player")
end

function Demo.Prepare(player)
    checkStudio(player)
    local playerClass = assert(PlayerClasses[player], "Player data is still loading")
    if not Demo.Prepared[player] then
        local unitId = playerClass:AddUnit("Luffy", {
            Level = 1,
            EXP = 0,
            Trait = "",
            Ascension = 0,
            Equipment = {},
            StatRolls = { Damage = 0, Range = 0, SPA = 0 }
        })
        playerClass:EquipUnit(unitId, "1")
        Demo.Prepared[player] = unitId
    end
    playerClass:Set({ "FunnelEventLog", "Onboarding" }, { [OnboardingFunnel.Steps.JOINED_GAME] = true })
    playerClass:Set({ "NewPlayer" }, false)
    return playerClass
end

function Demo.ReleasePause()
    if Demo.PauseHold then
        Demo.PauseHold:Destroy()
    end
    Demo.PauseHold = nil
    remoteFolder:SetAttribute("Paused", false)
end

function Demo.Start(player)
    checkStudio(player)
    Demo.Prepare(player)
    Demo.ReleasePause()
    table.clear(Demo.Events)
    if Demo.Current and Demo.Current.Restart then
        Demo.Current:Restart()
    else
        local maps = Information.Maps
        local mapName = assert(maps:GetOrderedMaps("Story")[1], "No first Story map")
        local actName = assert(maps:GetOrderedActs("Story", mapName)[1], "No first act")
        Demo.Current = Nodes.START_TEST_GAME:InvokeSelf({
            Players = { player },
            Leader = player,
            QueueData = {
                Gamemode = "Story",
                MapName = mapName,
                ActName = actName,
                Difficulty = "Normal",
                HostUserId = player.UserId
            }
        })
        assert(Demo.Current, "Match did not start")
        Demo.Current.Maid:GiveTask(Demo.Current.Destroying:Connect(function()
            Demo.ReleasePause()
            Demo.Current = nil
        end))
    end
    remoteFolder:SetAttribute("Status", "Luffy • level 1 • first Story stage")
    return Demo.Current
end

function Demo.TogglePause(player)
    checkStudio(player)
    local match = Demo.Current
    if not match or not match:IsActive() then
        return
    end
    if Demo.PauseHold then
        Demo.ReleasePause()
    else
        -- Avoid acquiring the same boolean pause while the actual guide owns it.
        if match:IsWavesPaused() then
            remoteFolder:SetAttribute("Status", "Complete the guide before pausing")
            return
        end
        Demo.PauseHold = EnemyHold.new(match)
        Demo.PauseHold:Start()
        remoteFolder:SetAttribute("Paused", true)
    end
end

-- Explicit test control: move one existing enemy near the exit. No stat or Yen changes.
function Demo.SimulateLeak(player)
    checkStudio(player)
    local match = Demo.Current
    if not match or not match:IsActive() then
        remoteFolder:SetAttribute("Status", "Start the demo and accept the vote first")
        return
    end
    if match:IsPaused() then
        remoteFolder:SetAttribute("Status", "Finish the current hint before testing a leak")
        return
    end
    local Actions = require(script.Parent.Actions)
    local enemy = Actions.FindEnemy(match)
    if not enemy then
        remoteFolder:SetAttribute("Status", "Wait for an enemy to spawn, then test the leak")
        return
    end
    local path = match.MapClass:GetPath(enemy:GetPathIndex())
    local lengths = Policy.GetPathLengths(path)
    local _, total = Policy.RemainingDistance(lengths, 1, 0)
    local target, traveled = total * 0.75, 0
    for index, length in lengths do
        if length > 0 and traveled + length >= target then
            enemy.PathProgress = (target - traveled) / length
            enemy.Replica:Set({ "WaypointIndex" }, index)
            enemy.Replica:Set({ "PathProgress" }, enemy.PathProgress)
            break
        end
        traveled += length
    end
    remoteFolder:SetAttribute("Status", "Test enemy moved to the last quarter of the path")
end

function Demo.Init()
    assert(RunService:IsStudio())
    if Demo.Maid then
        return
    end
    Demo.Maid = Maid.new()
    -- Demo actions are server-only; do not bind them to client remotes.
    Demo.Maid:GiveTask(Nodes.LOG_CUSTOM_EVENT:Connect(function(player, name, value, fields)
        if not Access.IsAllowed(player) or name ~= "First Match Guide" then
            return
        end
        if #Demo.Events >= 128 then
            table.remove(Demo.Events, 1)
        end
        table.insert(Demo.Events, { Time = os.clock(), Fields = fields })
    end))
    Demo.Maid:GiveTask(Players.PlayerRemoving:Connect(function(player)
        Demo.Prepared[player] = nil
        if Access.IsAllowed(player) then
            Demo.ReleasePause()
            table.clear(Demo.Events)
        end
    end))
    remoteFolder:SetAttribute("Status", "One starter Luffy • temporary profile")
end

function Demo.Destroy()
    if not Demo.Maid then
        return
    end
    Demo.Maid:Destroy()
    Demo.Maid = nil
    Demo.ReleasePause()
    table.clear(Demo.Prepared)
    table.clear(Demo.Events)
end

return Demo
