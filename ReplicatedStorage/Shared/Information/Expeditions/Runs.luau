--[[
    Expedition runs (DEV-9 / DEV-165)
    An expedition is a chosen path through a layered map of stage nodes. Each node links to
    the nearest nodes of the next row, the player picks one node per row, and each picked node
    is played as its own gamemode in order.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Types = require(ReplicatedStorage.Shared.Types)
local LootPlan = require(ReplicatedStorage.Shared.LootPlan)
local Maps = require(ReplicatedStorage.Shared.Information.Maps)
local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local Images = require(ReplicatedStorage.FusionPackage.Images)

export type StageType = "Story" | "Raid" | "Rift" | "BossRush" | "Portal"
export type NodeLink = { X: number, Y: number }
export type RunNode = {
    Node: StageType,
    X: number, -- Row (stage index)
    Y: number, -- Column within the row
    Targets: { NodeLink },
    Stage: Types.QueueData & { PortalAsset: string? }
}
export type RunMap = { Rows: { { RunNode } } }
export type Run = {
    Map: RunMap,
    Status: "Selecting" | "Active",
    Path: { number }?, -- Column picked per row
    Stage: number?, -- Current row being played
    StageStarted: boolean?, -- The host entered the current stage and hasn't finished it
    CreatedAt: number
}

local Runs = {}

-- // Config: map shape, party size, portal art, rewards and stage weights are all tuned
-- here.

-- Columns per row, top to bottom. Matches the DEV-165 sketch.
Runs.RowWidths = { 3, 3, 4, 3, 3 }
Runs.LinksPerNode = 2

-- Host plus the players who join the stage portal.
Runs.MaxPlayers = 4

-- Placeholder rift model until the expedition portal has its own art. Must be a static
-- rift (KaijuEventRift only holds together while its fly-in animation runs).
Runs.PortalAsset = "StarrkRift"
Runs.PortalOffset = CFrame.new(0, 0, -8)

Runs.CompletionRewards = {
    { Asset = "ExpeditionCoin", Amount = 25 }
}

Runs.StageTypes = {
    Story = {
        Name = "Story",
        Description = "Clear a story act.",
        Icon = Images.Icons_26px.Quests,
        Gradient = Colors.Gradients.Story,
        Weight = 35,

        Gamemode = "Story",
        HardFromRow = 4
    },
    Raid = {
        Name = "Raid",
        Description = "Clear a raid act.",
        Icon = Images.Icons_26px.DualSwords,
        Gradient = Colors.Gradients.Raid,
        Weight = 20,

        Gamemode = "Raid",
        Difficulty = "Hard"
    },
    Rift = {
        Name = "Rift",
        Description = "Survive a rift.",
        Icon = Images.Icons_26px.Eclipse,
        Gradient = Colors.Gradients.Veil,
        Weight = 15,

        Gamemode = "Rift",
        Difficulty = "Hard"
    },
    BossRush = {
        Name = "Boss Rush",
        Description = "Defeat a boss rush.",
        Icon = Images.Icons_26px.Skull,
        Gradient = Colors.Gradients.BossRush,
        Weight = 10,

        Gamemode = "BossRush",
        ActName = "Act 1",
        Difficulty = "Hard"
    },
    Portal = {
        Name = "Portal",
        Description = "Clear a portal.",
        Icon = Images.Icons_26px.Portal,
        Gradient = Colors.Gradients.Portal,
        Weight = 20,

        Gamemode = "Portal"
    }
}

local function getRowPosition(column: number, width: number): number
    return if width > 1 then (column - 1) / (width - 1) else 0.5
end

local function getPortalAssets(): { string }
    local portals = require(ReplicatedStorage.Shared.Information.Portals)
    local assets = {}
    for portalName in portals.List or {} do
        table.insert(assets, portalName)
    end
    table.sort(assets)
    return assets
end

function Runs:GetStageInfo(stageType: string): {}?
    return Runs.StageTypes[stageType]
end

function Runs:GetRowCount(): number
    return #Runs.RowWidths
end

function Runs:RollStageType(): StageType
    local plan = LootPlan.newSingle()
    for stageType, info in Runs.StageTypes do
        if stageType == "Portal" and #getPortalAssets() == 0 then
            continue
        end
        plan:AddLoot(stageType, info.Weight or 1)
    end
    return plan:GetRandomLoot()
end

-- Picks the map, act and difficulty a node plays. Later rows play later acts.
function Runs:BuildStage(stageType: StageType, row: number, random: Random): {}
    local info = Runs.StageTypes[stageType]
    local gamemode = info.Gamemode

    if gamemode == "Portal" then
        local portalAssets = getPortalAssets()
        return {
            Gamemode = gamemode,
            PortalAsset = portalAssets[random:NextInteger(1, #portalAssets)]
        }
    end

    local maps = info.Maps or Maps:GetOrderedMaps(gamemode)
    local mapName = maps[random:NextInteger(1, #maps)]
    local acts = Maps:GetOrderedActs(gamemode, mapName) or {}
    local actName = info.ActName
    if #acts > 0 then
        local actIndex = math.clamp(math.ceil(row / Runs:GetRowCount() * #acts), 1, #acts)
        actName = acts[actIndex]
    end

    local difficulty = info.Difficulty
    if not difficulty then
        difficulty = if info.HardFromRow and row >= info.HardFromRow then "Hard" else "Normal"
    end

    return {
        Gamemode = gamemode,
        MapName = mapName,
        ActName = actName,
        Difficulty = difficulty
    }
end

-- Returns the columns of the next row closest to this node's position.
function Runs:GetLinkedColumns(column: number, width: number, nextWidth: number): { number }
    local position = getRowPosition(column, width)
    local columns = {}
    for nextColumn = 1, nextWidth do
        table.insert(columns, nextColumn)
    end

    table.sort(columns, function(a, b)
        local distanceA = math.abs(getRowPosition(a, nextWidth) - position)
        local distanceB = math.abs(getRowPosition(b, nextWidth) - position)
        if math.abs(distanceA - distanceB) > 1e-6 then
            return distanceA < distanceB
        end
        return a < b
    end)

    local linked = table.move(columns, 1, math.min(Runs.LinksPerNode, nextWidth), 1, {})
    table.sort(linked)
    return linked
end

function Runs:GenerateMap(random: Random?): RunMap
    local random = random or Random.new()
    local rows = {}

    for row, width in Runs.RowWidths do
        local nodes = {}
        for column = 1, width do
            local stageType = Runs:RollStageType()
            nodes[column] = {
                Node = stageType,
                X = row,
                Y = column,
                Targets = {},
                Stage = Runs:BuildStage(stageType, row, random)
            }
        end
        rows[row] = nodes
    end

    for row = 1, #rows - 1 do
        local nodes, nextNodes = rows[row], rows[row + 1]
        local reached = {}

        for _, node in nodes do
            for _, column in Runs:GetLinkedColumns(node.Y, #nodes, #nextNodes) do
                table.insert(node.Targets, { X = row + 1, Y = column })
                reached[column] = true
            end
        end

        -- Every node must be reachable: link orphans from the closest node above.
        for column = 1, #nextNodes do
            if reached[column] then
                continue
            end
            local parentColumn = Runs:GetLinkedColumns(column, #nextNodes, #nodes)[1]
            table.insert(nodes[parentColumn].Targets, { X = row + 1, Y = column })
        end
    end

    return { Rows = rows }
end

function Runs:GetNode(map: RunMap, row: number, column: number): RunNode?
    local nodes = map and map.Rows and map.Rows[row]
    return nodes and nodes[column]
end

function Runs:IsLinked(node: RunNode?, column: number): boolean
    if not node then
        return false
    end
    for _, target in node.Targets do
        if target.Y == column then
            return true
        end
    end
    return false
end

-- Whether a node can be picked, given the columns already picked for earlier rows.
function Runs:IsSelectable(map: RunMap, path: { number }, row: number, column: number): boolean
    if not Runs:GetNode(map, row, column) then
        return false
    end
    if row == 1 then
        return true
    end

    local previousColumn = path[row - 1]
    return previousColumn ~= nil and Runs:IsLinked(Runs:GetNode(map, row - 1, previousColumn), column)
end

function Runs:IsValidPath(map: RunMap, path: { number }): boolean
    if typeof(path) ~= "table" or #path ~= #map.Rows then
        return false
    end
    for row, column in path do
        if not Runs:IsSelectable(map, path, row, column) then
            return false
        end
    end
    return true
end

function Runs:GetStageNode(run: Run, stageIndex: number?): RunNode?
    local stageIndex = stageIndex or run.Stage
    local column = run.Path and stageIndex and run.Path[stageIndex]
    return column and Runs:GetNode(run.Map, stageIndex, column)
end

-- Whether a finished game is the node's stage, so a "Next" act or another game can't
-- advance the run.
function Runs:IsStageGame(node: RunNode, parameters: {}): boolean
    local stage = node.Stage
    if parameters.Gamemode ~= stage.Gamemode then
        return false
    end
    if stage.Gamemode == "Portal" then
        return true
    end
    return parameters.MapName == stage.MapName and parameters.ActName == stage.ActName
end

function Runs:GetStageDisplayName(node: RunNode): string
    local info = Runs.StageTypes[node.Node] or {}
    local stage = node.Stage or {}
    if stage.PortalAsset then
        return `{info.Name}: {stage.PortalAsset}`
    end
    if not stage.MapName then
        return info.Name or node.Node
    end

    local mapDisplayName = Maps:GetMapDisplayName(stage.MapName)
    return `{info.Name}: {mapDisplayName} {stage.ActName or ""}`
end

return Runs
