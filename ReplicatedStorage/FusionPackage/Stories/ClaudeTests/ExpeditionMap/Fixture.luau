-- Sample expedition run for the ExpeditionMap story, in the PlayerData.ExpeditionRun
-- shape (Information.Expeditions.Runs).
local Fixture = {}

type Stage = {
    ActName: string?,
    Difficulty: string?,
    Gamemode: string,
    MapName: string?,
    PortalAsset: string?
}
type RunNode = {
    Node: string,
    X: number,
    Y: number,
    Targets: { { X: number, Y: number } },
    Stage: Stage
}
type RunMap = { Rows: { { RunNode } } }
type Run = {
    CreatedAt: number,
    Map: RunMap,
    Path: { number }?,
    Stage: number?,
    Status: string
}
local function stage(nodeType: string, mapName: string?, portalAsset: string?): Stage
    if portalAsset then
        return { Gamemode = "Portal", PortalAsset = portalAsset }
    end
    return { Gamemode = nodeType, MapName = mapName, ActName = "Act 1", Difficulty = "Normal" }
end

-- Columns per row and links follow Vaayu's sketch on DEV-165 (3, 3, 4, 3, 3)
local Layout: { { { string | Stage | { number } } } } = {
    {
        { "Story", stage("Story", "SchoolGrounds"), { 1 } },
        { "Raid", stage("Raid", "SpiritCity"), { 1, 2 } },
        { "Rift", stage("Rift", "StarrkRift"), { 2, 3 } }
    },
    {
        { "Rift", stage("Rift", "StarrkRift"), { 1, 2 } },
        { "Portal", stage("Portal", nil, "SkypieaPortal"), { 2, 3 } },
        { "Story", stage("Story", "FlowerForest"), { 3, 4 } }
    },
    {
        { "BossRush", stage("BossRush", "BeniBossRush"), { 1 } },
        { "Raid", stage("Raid", "HillOfSwords"), { 1, 2 } },
        { "Rift", stage("Rift", "StarrkRift"), { 2, 3 } },
        { "Portal", stage("Portal", nil, "SummerPortal"), { 3 } }
    },
    {
        { "Portal", stage("Portal", nil, "SkypieaPortal"), { 1, 2 } },
        { "Story", stage("Story", "Dressrosa"), { 1, 2, 3 } },
        { "Raid", stage("Raid", "SpiritCity"), { 2, 3 } }
    },
    {
        { "Raid", stage("Raid", "HillOfSwords"), {} },
        { "Rift", stage("Rift", "StarrkRift"), {} },
        { "BossRush", stage("BossRush", "BeniBossRush"), {} }
    }
}

function Fixture.Map(): RunMap
    local rows: { { RunNode } } = {}
    for row, columns in Layout do
        rows[row] = {}
        for column, entry in columns do
            local targets: { { X: number, Y: number } } = {}
            for _, targetColumn in entry[3] :: { number } do
                table.insert(targets, { X = row + 1, Y = targetColumn })
            end
            rows[row][column] = {
                Node = entry[1] :: string,
                X = row,
                Y = column,
                Targets = targets,
                Stage = entry[2] :: Stage
            }
        end
    end
    return { Rows = rows }
end

local Runs: { [string]: () -> Run } = {
    Selecting = function(): Run
        return { Map = Fixture.Map(), Status = "Selecting", CreatedAt = 0 }
    end,
    Active = function(): Run
        return { Map = Fixture.Map(), Status = "Active", Path = { 2, 2, 3, 2, 2 }, Stage = 3, CreatedAt = 0 }
    end
}
Fixture.Runs = Runs

return Fixture
