local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))
local TestGamemodeClass = require(script.TestGamemodeClass)
local Zone = require(ReplicatedStorage.Shared.Zone)

local function loadMap(map: Instance)
    local zonePart = map:WaitForChild("Zone")
    local testZone = Zone.SimpleZone.fromPart(zonePart)
    local testGame = TestGamemodeClass.new({})
    local enemyHealth = map:GetAttribute("Health") or 1e9

    testGame.MapClass:SetMap(map)
    testGame.MapClass:LoadPaths()
    testGame:Start()
    testZone:BindToHeartbeat()

    testZone:ListenTo("Player", "Entered", function(player: Player, metadata)
        local joinData = player:GetJoinData()
        local teleportData = joinData and joinData.TeleportData
        local isGameJoin = teleportData and teleportData.QueueData
        if isGameJoin then
            return
        end -- and this

        Nodes.HIDE_PLAYERS:FireClient(player)
        testGame.PlayerGroup:AddPlayer(player)

        testGame.PlayerGroup:GiveTask(
            player,
            task.spawn(function()
                -- zone will activate prior to the area being streamed in causing enemy
                -- units to float
                task.wait(0.5) -- usually about this long for server to realize it's trying to stream content to the user
                --
                local loadTimeout = 5
                local loadStartTime = os.clock()
                while loadTimeout < os.clock() - loadStartTime or player.GameplayPaused do
                    task.wait(0.1)
                end

                local spawnInterval = 0.5
                local enemyCount = 0
                local maxEnemyCount = 25

                while true do
                    if enemyCount >= maxEnemyCount then
                        task.wait()
                        continue
                    end

                    local gamePlayer = testGame:GetGamePlayer(player)
                    if not gamePlayer then
                        task.wait()
                        continue
                    end

                    local values = gamePlayer.Replica.Data
                    local health = values.Health or 1_000_000
                    local speed = values.Speed or 3
                    local shield = values.Shield or 0

                    local enemyInfo = {
                        GameClass = testGame,
                        Health = health,
                        Speed = speed,
                        Shield = shield,
                        -- Overhealth = 1_000, Modifiers = {"Veil"},

                        PathIndex = "Test",
                        Sandbox = true,
                        ModelName = "Toy"
                    }

                    local newEnemy = testGame:SpawnEnemy(enemyInfo, player)
                    if not newEnemy then
                        task.wait()
                        continue
                    end
                    enemyCount += 1
                    -- table.insert(testGame.Enemies, newEnemy) -- game class handles this
                    -- already, we don't need this. this is duplicating ids

                    testGame.PlayerGroup:GiveTask(
                        player,
                        newEnemy.Destroyed:Once(function()
                            enemyCount -= 1

                            -- local index = table.find(testGame.Enemies, newEnemy) --
                            -- same for this, gameclass handles table.insert() already if
                            -- index then table.remove(testGame.Enemies, index) end
                        end)
                    )

                    testGame.PlayerGroup:GiveTask(player, newEnemy)
                    task.wait(spawnInterval)
                end
            end)
        )
    end)

    testZone:ListenTo("Player", "Exited", function(player: Player, metadata)
        if not testGame.PlayerGroup:HasPlayer(player) then
            return
        end -- this
        Nodes.SHOW_PLAYERS:FireClient(player)
        testGame.PlayerGroup:RemovePlayer(player)
    end)
end

-- Maps can be tagged after the server starts, so zones load whenever their tag shows up.
-- Each loads in its own thread so one failing map doesn't stop the others
local loadedMaps = setmetatable({}, { __mode = "k" })

local function tryLoadMap(map: Instance)
    if not map:IsDescendantOf(workspace) or loadedMaps[map] then
        return
    end
    loadedMaps[map] = true

    task.spawn(loadMap, map)
end

task.wait(5)
CollectionService:GetInstanceAddedSignal("TestGameZone"):Connect(tryLoadMap)
for _, map: Instance in CollectionService:GetTagged("TestGameZone") do
    tryLoadMap(map)
end
