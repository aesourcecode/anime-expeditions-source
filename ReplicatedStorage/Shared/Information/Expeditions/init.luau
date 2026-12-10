local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Buildings = require(script.Buildings)
local GameUpgrades = require(script.GameUpgrades)
local StatAnvils = require(script.StatAnvils)

local Encounters = require(script.Encounters)
local Milestones = require(script.Milestones)
local Helpers = require(script.Helpers)
local Potions = require(script.Potions)
local Runs = require(script.Runs)

local Nodes = require(ReplicatedStorage.Nodes)
local Types = require(ReplicatedStorage.Shared.Types)
local Maps = require(ReplicatedStorage.Shared.Information.Maps)
local StageDrops = require(ReplicatedStorage.Shared.Information.StageDrops)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local Images = require(ReplicatedStorage.FusionPackage.Images)

local SPEED_LERP = 2

local Expeditions = {}
Expeditions.Buildings = Buildings.BuildingInfo
Expeditions.BuildingUpgrades = Buildings.Upgrades
Expeditions.Milestones = Milestones
Expeditions.Helpers = Helpers
Expeditions.Potions = Potions
Expeditions.Runs = Runs

export type HelperInfo = Helpers.HelperData

Expeditions.GameUpgrades = GameUpgrades
Expeditions.StatAnvils = StatAnvils

Expeditions.DefaultTotalPlacementCap = 8
Expeditions.DefaultPayloadSpeed = 2.5
Expeditions.QuickPayloadSpeed = 10
Expeditions.FastPayloadSpeed = 40

Expeditions.RandomModifierList = {
    "Stunner",
    "Commander",
    "Regen3",
    "Reinforced",
    "Armored",
    "Tank",
    "Sprinter"
}

Expeditions.ShopTraitCount = 3

Expeditions.MASTRR_BannedUnits = {
    "Sanji",
    "Frieren",
    "FrierenEVO"
}

Expeditions.DifficultyInfo = {
    [1] = {
        RewardMulti = 1.25,
        ResistanceRange = NumberRange.new(10, 20),
        AttackDamage = 5,
        AttackRate = 1
    },
    [2] = {
        RewardMulti = 1.50,
        ResistanceRange = NumberRange.new(20, 45),
        AttackDamage = 7,
        AttackRate = 1,

        EnemyModifierCount = 1
    },
    [3] = {
        RewardMulti = 1.75,
        ResistanceRange = NumberRange.new(30, 60),
        AttackDamage = 10,
        AttackRate = 1,

        EnemyModifierCount = 2
    }
}

Expeditions.NodeTypes = {
    Checkpoint = {
        Name = "Checkpoint",
        Description = "Safe area to strategize your next move!",
        Icon = Images.Icons_26px.Coins,
        Gradient = Colors.Gradients.Yellow,

        AllowShop = true,
        RenderDistanceAhead = 350,
        RenderDistanceBehind = 750,

        -- NotConsecutive = true, Weight = 30,
        NotRandom = true
    },

    Unknown = {
        Name = "Unknown",
        Description = "You don't know what type of encounter you'll get...",
        Icon = Images.Icons_26px.Question,
        Gradient = Colors.Gradients.Grey,

        Weight = 5,
        RewardBoost = 1.5,

        Candidates = {
            Encounter = 25,
            Assault = 25,
            Defense = 25,
            Elite = 25
            -- Boss = 25,
        }
    },

    Encounter = {
        Name = "Encounter",
        Description = "A mysterious figure appears, offering to Speak, Barter, or Engage!",
        Icon = Images.Icons_26px.Notification,
        NotConsecutive = true,
        Weight = 19.5
    },

    Assault = {
        Name = "Assault",
        Description = "Enemies constantly spawn around!",
        Icon = Images.Icons_26px.Sword,
        Gradient = Colors.Gradients.Orange,

        GuaranteedRewardDrops = {
            { Asset = "ExpeditionPayloadEXP", Amount = 75, DontScale = true },
            { Asset = "PlayerEXP", Amount = 40, DontScale = true }
        },
        RewardPool = {
            { Asset = "MapResource", Amount = { 3, 5 } },
            { Asset = "ExpeditionCoin", Amount = { 3, 5 } },
            { Asset = "EquipmentScrap", Amount = { 3, 5 } },
            { Asset = "ExpeditionFuel", Amount = { 3, 5 } }
        },

        Weight = 100
    },
    Defense = {
        Name = "Defense",
        Description = "Defend off enemies at a traditional lane!",
        Icon = Images.Icons_26px.Shield,
        Gradient = Colors.Gradients.BrightGreen,

        RenderDistanceAhead = 350,
        RenderDistanceBehind = 750,

        HasModifiers = true,
        HasResistances = true,

        GuaranteedRewardDrops = {
            { Asset = "ExpeditionPayloadEXP", Amount = 75, DontScale = true },
            { Asset = "PlayerEXP", Amount = 40, DontScale = true }
        },
        RewardPool = {
            { Asset = "MapResource", Amount = { 3, 5 } },
            { Asset = "ExpeditionCoin", Amount = { 3, 5 } },
            { Asset = "EquipmentScrap", Amount = { 3, 5 } },
            { Asset = "ExpeditionFuel", Amount = { 3, 5 } }
        },

        Weight = 65
    },
    Elite = {
        Name = "Elite",
        Description = "Defend off stronger enemies at a traditional lane!",
        Icon = Images.Icons_26px.DualSwords,
        Gradient = Colors.Gradients.BrightPurple,

        RenderDistanceAhead = 350,
        RenderDistanceBehind = 750,

        HasModifiers = true,
        HasResistances = true,

        GuaranteedRewardDrops = {
            { Asset = "ExpeditionPayloadEXP", Amount = 150, DontScale = true },
            -- { Asset = "ExpeditionStatAnvil", Amount = 1 },
            { Asset = "Yen", Amount = { 2500, 5000 } },
            { Asset = "PlayerEXP", Amount = 40, DontScale = true }
        },
        RewardPool = {
            { Asset = "MapResource", Amount = { 8, 11 } },
            { Asset = "ExpeditionCoin", Amount = { 8, 11 } },
            { Asset = "EquipmentScrap", Amount = { 8, 11 } },
            { Asset = "ExpeditionFuel", Amount = { 8, 11 } }
        },

        Weight = 15
    },
    Boss = {
        Name = "Boss",
        Description = "A dangerous area where a special boss appears!",
        Icon = Images.Icons_26px.Skull,
        Gradient = Colors.Gradients.BrightRed,

        GuaranteedRewardDrops = {
            { Asset = "ExpeditionPayloadEXP", Amount = 150, DontScale = true },
            -- { Asset = "ExpeditionStatAnvil", Amount = 5 },
            { Asset = "MapResource", Amount = { 5, 8 } },
            { Asset = "ExpeditionTome", Amount = 1, DontScale = true },
            { Asset = "Yen", Amount = { 5000, 10000 } },
            { Asset = "PlayerEXP", Amount = 40, DontScale = true }
        },
        RewardPool = {
            { Asset = "ExpeditionCoin", Amount = { 5, 8 } },
            { Asset = "EquipmentScrap", Amount = { 5, 8 } },
            { Asset = "ExpeditionFuel", Amount = { 5, 8 } },
            { Asset = "EquipmentReroll", Amount = { 1, 3 } },
            { Asset = "EquipmentLock", Amount = { 1, 3 } }
        },
        RewardDrawAmount = 5,

        NotRandom = true
    }
}

local DefaultGridParameters = {
    Width = 10,
    Height = 6,
    Paths = 3,
    StartingPoints = 1,
    FinalNodeType = "Boss",
    ForcedNodes = {}
}

export type GridParameters = {
    Width: number,
    Height: number,
    Paths: number,
    StartingPoints: number,
    ForcedNodes: { { X: number, Node: string } }
}

export type Node = {
    Node: string,
    X: number,
    Y: number,
    Targets: { Node },
    Rewards: { Types.RewardEntry },
    Modifiers: { string }?,
    Resistances: { [string]: number }?
}

export type Nodes = { Node }
export type Grid = {
    [number]: {
        [number]: Node
    }
}

local function nodeKey(x: number, y: number): string
    return `{x},{y}`
end

local function appendPathSegment(route: { number }, segment: { number })
    for i = 2, #segment do
        table.insert(route, segment[i])
    end
end

function Expeditions:IsNodeEqual(node: Node, compareTo: Node)
    return node.X == compareTo.X and node.Y == compareTo.Y
end

function Expeditions:GetRandomNodeType(previousTypes: { string }?): string
    local plan = LootPlan.newSingle()
    for name, info in Expeditions.NodeTypes do
        if info.NotRandom then
            continue
        end
        if info.NotConsecutive and previousTypes and table.find(previousTypes, name) then
            continue
        end
        plan:AddLoot(name, info.Weight or 50)
    end

    return plan:GetRandomLoot()
end

function Expeditions:GenerateNodeModifiers(nodeType: string, gameParams: {}?): { string }?
    if not gameParams or not gameParams.DifficultyLevel or not Expeditions.NodeTypes[nodeType].HasModifiers then
        return
    end

    local difficultyInfo = Expeditions.DifficultyInfo[gameParams.DifficultyLevel]
    local enemyModifiers = require(ReplicatedStorage.Shared.Information.EnemyModifiers)

    if difficultyInfo.EnemyModifierCount then
        return enemyModifiers:GetRandomFromPool(difficultyInfo.EnemyModifierCount, Expeditions.RandomModifierList)
    end
end

function Expeditions:GenerateNodeResistances(nodeType: string, gameParams: {}?): { [string]: number }?
    if not gameParams or not gameParams.DifficultyLevel or not Expeditions.NodeTypes[nodeType].HasResistances then
        return
    end

    local difficultyInfo = Expeditions.DifficultyInfo[gameParams.DifficultyLevel]
    local elements = require(ReplicatedStorage.Shared.Information.Elements)
    local resistantElements = elements:GetRandomUniqueElements(2, nil, { "Farm" })
    return elements:GiveElementResistance(resistantElements, difficultyInfo.ResistanceRange)
end

function Expeditions:GenerateNodeRewards(nodeType: string, gameParams: {}?): { Types.RewardEntry }
    local info = Expeditions.NodeTypes[nodeType]
    local maps = require(ReplicatedStorage.Shared.Information.Maps)
    if not info then
        return {}
    end

    local random = Random.new()
    local rewards = {}

    -- Get difficulty scaling
    local rewardScaling = 1
    if gameParams and gameParams.DifficultyLevel then
        local difficultyInfo = Expeditions.DifficultyInfo[gameParams.DifficultyLevel]
        rewardScaling = difficultyInfo and difficultyInfo.RewardMulti or 1
    end

    -- Guaranteed Drops
    for _, entry in info.GuaranteedRewardDrops or {} do
        local amount = entry.Amount
        if typeof(amount) == "table" then
            local min = math.min(amount[1], amount[2])
            local max = math.max(amount[1], amount[2])
            local range = math.abs(max - min)
            amount = math.floor(min + range * random:NextNumber())
        end

        if not entry.DontScale then
            amount = math.floor(amount * rewardScaling)
        end

        local assetName = entry.Asset
        if entry.Asset == "MapResource" then
            local mapData = gameParams and maps:GetMapData(gameParams.Gamemode, gameParams.MapName)
            if not mapData or not mapData.ResourceDrop then
                continue
            end
            assetName = mapData.ResourceDrop
        end

        table.insert(rewards, TableUtils.Merge(entry, { Amount = amount, Asset = assetName }))
    end

    -- Reward Pool
    local drawAmount = info.RewardDrawAmount or 1
    local rewardPool = table.clone(info.RewardPool or {})

    if #rewardPool > 0 then
        -- Change "MapResource" into the actual asset name.
        for index, dropEntry in rewardPool do
            if dropEntry.Asset ~= "MapResource" then
                continue
            end
            local mapData = gameParams and maps:GetMapData(gameParams.Gamemode, gameParams.MapName)
            if not mapData or not mapData.ResourceDrop then
                continue
            end

            rewardPool[index] = TableUtils.Merge(dropEntry, { Asset = mapData.ResourceDrop })
        end

        local plan = LootPlan.newSingle()
        for _, entry in rewardPool do
            plan:AddLoot(entry, entry.Chance or 1)
        end
        for _ = 1, drawAmount do
            local entry = plan:GetRandomLoot()
            if not entry then
                continue
            end

            local amount = entry.Amount
            if typeof(amount) == "table" then
                local min = math.min(amount[1], amount[2])
                local max = math.max(amount[1], amount[2])
                local range = math.abs(max - min)
                amount = math.floor(min + range * random:NextNumber())
            end

            if not entry.DontScale then
                amount = math.floor(amount * rewardScaling)
            end

            table.insert(rewards, TableUtils.Merge(entry, { Amount = amount }))
        end
    end

    return rewards
end

function Expeditions:GenerateGrid(params: GridParameters?, gameParams: {}?): { Grid: { { Node? } }, Nodes: Nodes }
    local params = TableUtils.Merge(DefaultGridParameters, params)
    local width, height = params.Width, params.Height
    local startingPoints, paths = params.StartingPoints, params.Paths
    local forcedNodes, finalNodeType = params.ForcedNodes, params.FinalNodeType

    -- Build [x][y] grids and edges.
    local grid: { { Node? } } = {}
    local edges: { { { fromY: number, toY: number } } } = {}
    for x = 1, width do
        grid[x] = {}
        edges[x] = {}
    end

    -- Always put final node at the center y.
    local finalY = math.round(height / 2)
    grid[width][finalY] = {
        Node = finalNodeType,
        X = width,
        Y = finalY,
        Targets = {},
        Rewards = Expeditions:GenerateNodeRewards(finalNodeType, gameParams),
        Modifiers = Expeditions:GenerateNodeModifiers(finalNodeType, gameParams),
        Resistances = Expeditions:GenerateNodeResistances(finalNodeType, gameParams)
    }

    -- Draw each node through grid left to right.
    local usedStartY: { number } = {}

    for pathIndex = 1, paths do
        local startY: number

        if pathIndex <= startingPoints then
            local attempts = 0
            repeat
                startY = math.random(1, height)
                attempts += 1
            until attempts > 20 or not (pathIndex <= 2 and table.find(usedStartY, startY))
            table.insert(usedStartY, startY)
        else
            startY = usedStartY[math.random(1, #usedStartY)]
        end

        Expeditions:AddNode(grid, 1, startY)
        local currentY = startY

        for x = 1, width - 2 do
            local candidates = {}
            for delta = -1, 1 do
                local nextY = currentY + delta
                if nextY < 1 or nextY > height then
                    continue
                end

                local crosses = false
                for _, e in edges[x] do
                    if Expeditions:EdgesCross(currentY, nextY, e.fromY, e.toY) then
                        crosses = true
                        break
                    end
                end

                if not crosses then
                    table.insert(candidates, nextY)
                end
            end

            local nextY = #candidates > 0 and candidates[math.random(1, #candidates)] or currentY
            Expeditions:AddNode(grid, x + 1, nextY)
            Expeditions:AddEdge(edges, x, currentY, nextY)
            currentY = nextY
        end

        -- Connect to final node.
        Expeditions:AddNode(grid, width - 1, currentY)
        Expeditions:AddEdge(edges, width - 1, currentY, finalY)
    end

    -- Wire targets from edges list into Nodes.
    for x = 1, width - 1 do
        for _, e in edges[x] do
            local fromNode = grid[x][e.fromY]
            local toNode = grid[x + 1][e.toY]
            if not fromNode or not toNode then
                continue
            end

            local linked = false
            for _, t in fromNode.Targets do
                if t == toNode then
                    linked = true
                    break
                end
            end
            if not linked then
                table.insert(fromNode.Targets, toNode)
            end
        end
    end

    -- Build forced node lookup: forcedLookup[x] = nodeType
    local forcedLookup = {}
    for _, forcedNode in forcedNodes do
        forcedLookup[forcedNode.X] = forcedNode.Node
    end

    -- Assign nodes left to right.
    for x = 1, width do
        for y = 1, height do
            local node = grid[x][y]
            if not node then
                continue
            end
            if x == width then
                continue
            end

            if forcedLookup[x] then
                local nodeType = forcedLookup[x]
                node.Node = nodeType
                node.Rewards = Expeditions:GenerateNodeRewards(nodeType, gameParams)
                node.Modifiers = Expeditions:GenerateNodeModifiers(nodeType, gameParams)
                node.Resistances = Expeditions:GenerateNodeResistances(nodeType, gameParams)
                continue
            end

            local previousTypes: { string } = {}

            if x > 1 then
                for _, e in edges[x - 1] do
                    if e.toY == y and grid[x - 1][e.fromY] then
                        table.insert(previousTypes, grid[x - 1][e.fromY].Node)
                    end
                end
            end

            -- local prevType: string? = nil if x > 1 then for _, e in edges[x-1] do if
            -- e.toY == y and grid[x-1][e.fromY] then prevType = grid[x-1][e.fromY].Node
            -- break end end end

            local nodeType = Expeditions:GetRandomNodeType(previousTypes)
            node.Node = nodeType
            node.Rewards = Expeditions:GenerateNodeRewards(nodeType, gameParams)
            node.Modifiers = Expeditions:GenerateNodeModifiers(nodeType, gameParams)
            node.Resistances = Expeditions:GenerateNodeResistances(nodeType, gameParams)
        end
    end

    -- Format Grid.
    local result: Nodes = {}
    for x = 1, width do
        for y = 1, height do
            if grid[x][y] then
                table.insert(result, grid[x][y])
            end
        end
    end

    return {
        Nodes = result,
        Grid = grid
    }
end

function Expeditions:EdgesCross(y1: number, y2: number, y3: number, y4: number): boolean
    return (y1 < y3 and y2 > y4) or (y1 > y3 and y2 < y4)
end

function Expeditions:AddNode(grid: Nodes, x: number, y: number): Node
    if not grid[x][y] then
        grid[x][y] = { Node = "", X = x, Y = y, Targets = {}, Rewards = {} }
    end
    return grid[x][y]
end

function Expeditions:AddEdge(edges: {}, x: number, fromY: number, toY: number)
    for _, e in edges[x] do
        if e.fromY == fromY and e.toY == toY then
            return
        end
    end
    table.insert(edges[x], { fromY = fromY, toY = toY })
end

function Expeditions:BuildNodeLookup(nodes: Nodes): { [string]: number }
    local lookup: { [string]: number } = {}
    for index, node in nodes do
        lookup[nodeKey(node.X, node.Y)] = index
    end
    return lookup
end

function Expeditions:GetNodeIndex(lookup: { [string]: number }, node: Node): number?
    return lookup[nodeKey(node.X, node.Y)]
end

function Expeditions:IsNodeConnected(node: Node, connectedTo: Node, visiting: { [Node]: boolean }?): boolean
    if Expeditions:IsNodeEqual(node, connectedTo) then
        return true
    end

    visiting = visiting or {}
    if visiting[node] then
        return false
    end
    visiting[node] = true

    for _, targetNode in node.Targets do
        if Expeditions:IsNodeConnected(targetNode, connectedTo, visiting) then
            return true
        end
    end
    return false
end

function Expeditions:IsNodeNext(node: Node, currentNode: Node): boolean
    for _, targetNode in currentNode.Targets do
        if Expeditions:IsNodeEqual(node, targetNode) then
            return true
        end
    end
    return false
end

function Expeditions:IsEdgeInPath(path: { number }, fromIndex: number, toIndex: number): boolean
    local fromPos = table.find(path, fromIndex)
    local toPos = table.find(path, toIndex)
    return fromPos ~= nil and toPos ~= nil and math.abs(fromPos - toPos) == 1
end

function Expeditions:FindShortestPath(
    nodes: Nodes,
    lookup: { [string]: number },
    fromIndex: number,
    toIndex: number,
    blocked: { [number]: boolean }?
): { number }?
    if fromIndex == toIndex then
        return { fromIndex }
    end

    blocked = blocked or {}
    local visited: { [number]: boolean } = table.clone(blocked)
    visited[fromIndex] = true

    local queue: { { number } } = { { fromIndex } }
    local head = 1

    while head <= #queue do
        local path = queue[head]
        head += 1
        local node = nodes[path[#path]]
        if not node then
            continue
        end

        for _, target in node.Targets do
            local targetIndex = Expeditions:GetNodeIndex(lookup, target)
            if not targetIndex then
                continue
            end

            if targetIndex == toIndex then
                local result = table.clone(path)
                table.insert(result, targetIndex)
                return result
            end

            if not visited[targetIndex] then
                visited[targetIndex] = true
                local nextPath = table.clone(path)
                table.insert(nextPath, targetIndex)
                table.insert(queue, nextPath)
            end
        end
    end

    return nil
end

function Expeditions:GetPathToNode(
    nodes: Nodes,
    lookup: { [string]: number },
    nodePath: { number },
    currentIndex: number,
    endIndex: number
): { number }
    if #nodePath == 0 then
        return Expeditions:FindShortestPath(nodes, lookup, currentIndex, endIndex, {}) or {}
    end

    for trailEnd = #nodePath, 1, -1 do
        local trail = table.create(trailEnd)
        for i = 1, trailEnd do
            trail[i] = nodePath[i]
        end

        local route: { number } = {}
        local currentInTrail = table.find(trail, currentIndex)

        if currentInTrail then
            for i = 1, currentInTrail do
                route[i] = trail[i]
            end
        else
            local toStart = Expeditions:FindShortestPath(nodes, lookup, currentIndex, trail[1], {})
            if not toStart then
                continue
            end
            appendPathSegment(route, toStart)
        end

        local valid = true
        local startAt = if currentInTrail then currentInTrail + 1 else 2

        for i = startAt, #trail do
            if route[#route] == trail[i] then
                continue
            end

            local segment = Expeditions:FindShortestPath(nodes, lookup, route[#route], trail[i], {})
            if not segment then
                valid = false
                break
            end
            appendPathSegment(route, segment)
        end

        if not valid then
            continue
        end

        if route[#route] == endIndex then
            return route
        end

        local extension = Expeditions:FindShortestPath(nodes, lookup, route[#route], endIndex, {})
        if extension then
            appendPathSegment(route, extension)
            return route
        end
    end

    return {}
end

function Expeditions:ResolveUnknownNodeType(): string
    local candidates = Expeditions.NodeTypes.Unknown.Candidates
    local plan = LootPlan.newSingle()

    for name, weight in candidates do
        plan:AddLoot(name, weight)
    end

    return plan:GetRandomLoot()
end

Expeditions.EncounterBranchOrder = { "Speak", "Barter", "Engage" }

function Expeditions:GetEncounterData(Unit: string): Encounters.EncounterData
    return Encounters[Unit]
end

function Expeditions:RollWeighted(items: { { Weight: number } }): number
    local plan = LootPlan.newSingle()
    for i, item in items do
        plan:AddLoot(i, item.Weight)
    end
    return plan:GetRandomLoot()
end

function Expeditions:RollEncounterUnit(mapName: string): string
    local plan = LootPlan.newSingle()

    for unitKey, data in Encounters do
        local spawnMaps = data.SpawnMaps -- if no data.SpawnMaps it means it could be in any map
        if spawnMaps and not table.find(spawnMaps, mapName) then
            continue
        end

        plan:AddLoot(unitKey, data.Weight or 1)
    end

    return plan:GetRandomLoot()
end

function Expeditions:FormatText(text: string, data: {}, resolveToken: ((string) -> string?)?): string
    for key, value in data do
        text = string.gsub(text, "%$" .. key, tostring(value))
    end

    if resolveToken then
        text = string.gsub(text, "%$(%a[%w]*)", function(token)
            return resolveToken(token) or ("$" .. token)
        end)
    end

    return text
end

function Expeditions:FormatTable(data: {}, context: {}?, resolveToken: ((string) -> string?)?): {}
    local context = context or data
    local result = {}

    for key, value in data do
        if typeof(value) == "string" then
            result[key] = self:FormatText(value, context, resolveToken)
        elseif typeof(value) == "table" then
            result[key] = self:FormatTable(value, context, resolveToken)
        else
            result[key] = value
        end
    end

    return result
end

function Expeditions:RollCheck(dc: number, bonus: number?): (number, boolean)
    bonus = bonus or 0

    local roll = Random.new():NextInteger(1, 20)
    local total = roll + bonus

    return roll, total >= dc
end

-- If a node has paths, register the node paths here. TODO: make this automatic so that it
-- just scans the paths, and if it has .2 then it inserts it into the according path group
-- Expeditions.PathGroups = { Defense = { { "Defense1", "Defense1.2" }, { "Defense2" }, {
-- "Defense3" }, }, }

function Expeditions:ComputeTraveledDistance(speedRecord: {}, currentTime: number): number
    local total = 0
    for i, entry in speedRecord do
        local nextEntry = speedRecord[i + 1]
        local segEnd = nextEntry and nextEntry.Time or currentTime
        local segDuration = math.max(segEnd - entry.Time, 0)

        local prevSpeed = i > 1 and speedRecord[i - 1].Speed or 0
        local targetSpeed = entry.Speed

        if segDuration <= 0 then
            continue
        end

        if prevSpeed == targetSpeed then
            total += targetSpeed * segDuration
        else
            local lerpEnd = math.min(SPEED_LERP, segDuration)
            local rampIntegral = lerpEnd - (lerpEnd * lerpEnd) / (2 * SPEED_LERP)
            total += targetSpeed * segDuration + (prevSpeed - targetSpeed) * rampIntegral
        end
    end
    return total
end

function Expeditions:GetPathName(name: string): (string?, string?)
    local base = string.match(name, "^([^.]+)")
    if not base then
        return nil, nil
    end
    local prefix = string.match(base, "^(%a+)%d+$")
    if not prefix then
        return nil, nil
    end
    return prefix, base
end

function Expeditions:BuildPathGroups(pathNames: { string | number }): { [string]: { { string } } }
    local groupsByOption: { [string]: { [string]: { string } } } = {}

    for _, rawName in pathNames do
        local name = tostring(rawName)
        local groupName, optionKey = Expeditions:GetPathName(name)
        if not groupName then
            continue
        end

        groupsByOption[groupName] = groupsByOption[groupName] or {}
        groupsByOption[groupName][optionKey] = groupsByOption[groupName][optionKey] or {}
        table.insert(groupsByOption[groupName][optionKey], name)
    end

    local result = {}
    for groupName, options in groupsByOption do
        result[groupName] = TableUtils.Values(options)
    end
    return result
end

function Expeditions:GetPathGroup(pathGroups: {}, groupName: string): { string }
    return pathGroups[groupName] or {}
end

function Expeditions:GetAllPathsInGroup(pathGroups: {}, groupName: string): { string }
    local output = {}
    for _, option in Expeditions:GetPathGroup(pathGroups, groupName) do
        for _, pathIndex in option do
            table.insert(output, pathIndex)
        end
    end
    return output
end

function Expeditions:GetGroupFromPath(pathGroups: {}, pathIndex: number | string): string?
    local pathIndexStr = tostring(pathIndex)
    for groupName, groupOptions in pathGroups do
        for _, option in groupOptions do
            if table.find(option, pathIndexStr) then
                return groupName
            end
        end
    end
    return nil
end

function Expeditions:IsPathGroup(pathGroups: {}, pathIndex: string | number): boolean
    return Expeditions:GetGroupFromPath(pathGroups, pathIndex) ~= nil
end

function Expeditions:GetRandomPathsFromGroup(pathGroups: {}, groupName: string): { string? }
    local group = Expeditions:GetPathGroup(pathGroups, groupName)
    if not group or #group == 0 then
        return {}
    end
    return group[math.random(1, #group)]
end

function Expeditions:GetNodeInfo(section: string): {}
    return Expeditions.NodeTypes[section] or Runs:GetStageInfo(section)
end

-- Payload

-- Total traveled time - not counting when speed is 0
function Expeditions:GetPayloadTravelTime(record: {})
    if not record or #record == 0 then
        return 0
    end

    local now = workspace:GetServerTimeNow()
    local total = 0
    for i, entry in record do
        if entry.Speed > 0 then
            local intervalEnd = record[i + 1] and record[i + 1].Time or now
            total += intervalEnd - entry.Time
        end
    end
    return total
end

-- Return's count of this section that you have passed
function Expeditions:GetPassedNodeCount(nodeHistory: { Node }, nodeType: string): number
    local count = 0
    for _, visitedNode in nodeHistory do
        if visitedNode.Node == nodeType then
            count += 1
        end
    end
    return count
end

-- Cost of repairing payload health to max.
function Expeditions:GetPayloadRepairCost(checkpointCount: number): number
    local baseCost = 20_000
    return math.floor(baseCost + (checkpointCount * baseCost))
end

-- Return's maximum exp for the payload's level

function Expeditions:GetPayloadMaxExp(level: number?): number
    local level = level or 1
    return 35 * math.pow(level, 1.5)
end

-- Buildings
function Expeditions:GetBuildingInfo(buildingName: string)
    return Expeditions.Buildings[buildingName]
end

function Expeditions:GetBuildingUpgrades(buildingName: string)
    return Expeditions.BuildingUpgrades[buildingName] or {}
end

function Expeditions:GetBuildingUpgrade(buildingName: string, upgrade: number)
    local upgrades = Expeditions:GetBuildingUpgrades(buildingName)
    return upgrades[upgrade]
end

function Expeditions:CanConstructBuilding(buildingName: string, expeditionData: {}): (boolean, string)
    local buildingInfo = Expeditions:GetBuildingInfo(buildingName)
    local upgradeInfo = Expeditions:GetBuildingUpgrade(buildingName, 1)

    for requiredBuildingName, requiredUpgrade in upgradeInfo.RequiredBuildings or {} do
        local buildingData = expeditionData.Buildings and expeditionData.Buildings[requiredBuildingName]
        if not buildingData or not buildingData.Upgrade or buildingData.Upgrade < requiredUpgrade then
            local name = Expeditions.Buildings[requiredBuildingName].Name
            return false, `You need {name}, upgrade {requiredUpgrade}, to construct this building!`
        end
    end

    return true
end

-- Return research lab skill tree upgrades depending on building upgrade
function Expeditions:GetResearchLabTreeUpgrades(expedtionData: {}): {}
    local building = expedtionData.ResearchLab
    if not building then
        return {}
    end

    local buildingInfo = Expeditions:GetBuildingInfo("ResearchLab")
    local currentUpgrade = building.Upgrade or 1
    local upgrades = {}
    for upgrade = 1, currentUpgrade do
        local upgradeInfo = Expeditions:GetBuildingUpgrade("ResearchLab", upgrade) or {}
        for _, upgradeName in upgradeInfo.TreeUpgrades or {} do
            upgrades[upgradeName] = buildingInfo.Tree.UpgradeInfo[upgradeName]
        end
    end
    return upgrades
end

-- // Milestones
function Expeditions:GetQuestMaxExp(milestone: number): number
    return Expeditions.Milestones.MilestoneMaxExp
end

function Expeditions:GetMilestoneRewards(milestone: number): { Types.RewardEntry }?
    return Expeditions.Milestones.Rewards[milestone]
end

type RewardMultipliers = {
    ExpeditionCurrencyBonus: number?,
    UnitExpBonus: number?,
    BonusMatchRewards: number?
}

function Expeditions:GetRewards(
    parameters: {},
    totalNodes: number?,
    rewardMultipliers: RewardMultipliers?,
    nodeHistory: { Node },
    isExtraction: boolean
)
    local rewardMultipliers: RewardMultipliers = rewardMultipliers or {}
    local totalNodes = totalNodes or 1

    -- Do not obtain any rewards if haven't completed 1 real node.
    if totalNodes <= 1 then
        return {}
    end

    -- Gather all checkpoint rewards collected
    local gamemode, mapName, actName, difficulty =
        parameters.Gamemode, parameters.MapName, parameters.ActName, parameters.Difficulty
    local stageRewards = StageDrops:GetDrops(parameters)

    -- TODO: This isnt used at all yet, but if so consider isExtraction
    for i = 1, totalNodes do
        local params = TableUtils.Merge(parameters, { ActName = `Node {i}` })
        local rewards = StageDrops:GetDrops(params)

        for _, entry in rewards or {} do
            table.insert(stageRewards, entry)
        end
    end

    -- for _, node in nodeHistory do local rewards = node.Rewards or {} for _, entry in
    -- rewards do table.insert(stageRewards, entry) end end

    stageRewards = Nodes.MERGE_REWARD_ENTRIES:InvokeSelf(stageRewards)

    -- Reward Expedition Coins
    local rewardMultiplier = rewardMultipliers.BonusMatchRewards or 0
    local baseCoins = 10
    local finalCoins = 0

    for i = 1, totalNodes do
        local coinScale = 1 + 0.2 * ((i - 1) ^ 0.9)
        local accumCoins = baseCoins * coinScale
        finalCoins += accumCoins
    end
    finalCoins = math.floor(finalCoins * (1 + rewardMultiplier / 100))

    if not isExtraction then
        finalCoins = math.round(finalCoins / 2)
    end
    table.insert(stageRewards, { Asset = "ExpeditionCoin", Amount = finalCoins })

    -- Resource Drops local mapData = Maps:GetMapData(gamemode, mapName) if
    -- mapData.ResourceDrop then local baseChance = 5 local finalAmount = 0 for i = 1,
    -- totalNodes do local scale = 1 + 0.2 * ((i-1)^0.9) local accum = baseChance * scale
    -- finalAmount += accum end finalAmount = math.floor(finalAmount * (1 +
    -- rewardMultiplier / 100)) table.insert(stageRewards, { Asset = mapData.ResourceDrop,
    -- Amount = finalAmount }) end

    -- Bonus Expedition Scaling
    local difficultyLevel = parameters.DifficultyLevel
    local difficultyInfo = Expeditions.DifficultyInfo[difficultyLevel]
    local rewardScaling = difficultyInfo and difficultyInfo.RewardMulti or 1
    local expeditionCurrencyBonus = rewardMultipliers.ExpeditionCurrencyBonus or 0
    local unitExpBonus = rewardMultipliers.UnitExpBonus or 0

    for _, rewardEntry in stageRewards do
        if rewardEntry.Asset == "ExpeditionCoin" then
            rewardEntry.Amount = math.floor(rewardEntry.Amount * (1 + (expeditionCurrencyBonus / 100)))
        elseif rewardEntry.Asset == "UnitEXP" then
            rewardEntry.Amount = math.floor(rewardEntry.Amount * (1 + (unitExpBonus / 100)))
        end

        rewardEntry.Amount =
            math.clamp(math.floor(rewardEntry.Amount * rewardScaling), 0, rewardEntry.WaveDropRewardCap or math.huge)
    end

    return stageRewards
end

function Expeditions:GetRewardPreview(mapName: string, difficultyLevel: number?, nodeTypes: { [string]: boolean }?)
    local mapInfo = Maps:GetMapData("Expedition", mapName) or {}
    local output, rewardDict = {}, {}

    local difficultyInfo = Expeditions.DifficultyInfo[difficultyLevel]
    local rewardScaling = difficultyInfo and difficultyInfo.RewardMulti or 1

    local resourceDrop = mapInfo.ResourceDrop
    if resourceDrop then
        rewardDict[resourceDrop] = true
        table.insert(output, { Asset = resourceDrop })
    end

    local function addRewardEntries(rewardEntries)
        for _, rewardEntry in rewardEntries do
            local assetName = rewardEntry.Asset
            if rewardDict[assetName] then
                continue
            end

            if assetName == "MapResource" then
                assetName = resourceDrop
            end

            rewardDict[assetName] = true

            local amount = rewardEntry.Amount

            if typeof(amount) == "table" then
                amount = amount[2]
            end

            if amount and not rewardEntry.DontScale then
                amount = math.floor(amount * rewardScaling)
            end

            table.insert(output, { Asset = assetName, Amount = amount })
        end
    end

    for nodeType, nodeInfo in Expeditions.NodeTypes do
        if nodeTypes and not nodeTypes[nodeType] then
            continue
        end
        -- addRewardEntries(nodeInfo.GuaranteedRewardDrops or {})
        addRewardEntries(nodeInfo.RewardPool or {})
    end

    return output
end

return Expeditions
