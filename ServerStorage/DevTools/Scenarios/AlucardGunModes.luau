-- Alucard's gun mode (UnitModes + GameModes AlucardGuns theme) on Ricky's player, driven
-- step by step: bridge:Invoke("Scenario", "AlucardGunModes", step, ...) Steps: Begin
-- (Sandbox match, places Alucard, installs DevTools.GameModesProbe), Status (server mode
-- and replica), End (removes the probe and restores the session snapshot). The probe's
-- Invoke only exists on the client, so select and switch from the Client datamodel:
-- PlayerGui.GameModesProbe.Invoke:Invoke("Select", unitId) / ("SetUnitMode", "GunMode",
-- option) / ("State", imageIds)
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local SANDBOX_MAP = "HuecoMundo"
local UNIT = "Alucard"
local MODE = "GunMode"
local PROBE_NAME = "GameModesProbe"

local state: { Session: boolean, Unit: any, UnitId: string? } = { Session = false, Unit = nil, UnitId = nil }

local function endActiveGame(H: any)
    local currentGame = H.GetGame()
    if currentGame and currentGame:IsActive() and currentGame:GetGamemode() ~= "Lobby" then
        H.DestroyGame()
    end
end

local function getPlacementCFrame(): CFrame
    local player = Players:GetPlayerByUserId(1148018991)
    local character = player and player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
    return if root then root.CFrame else CFrame.new()
end

-- Ricky's own Alucard if he has one, else a copy of one of his units as Alucard
local function getUnitData(H: any): any
    local fallback
    for _, unitData in H.GetData({ "UnitData" }) or {} do
        if unitData.Asset == UNIT then
            return table.clone(unitData)
        end
        fallback = fallback or unitData
    end
    assert(fallback, "Ricky has no units")
    local copy = table.clone(fallback)
    copy.Asset = UNIT
    copy.Trait = nil
    copy.Equipment = {}
    copy.EquipmentData = {}
    return copy
end

local function status(H: any): { [string]: any }
    local unit = state.Unit
    local mode = unit and unit:GetMode(MODE)
    local replicaModes = unit and unit.Replica and unit.Replica.Data.Modes
    return {
        UnitId = state.UnitId,
        ServerMode = mode and mode:Get(),
        ReplicaTheme = replicaModes and replicaModes[MODE] and replicaModes[MODE].Theme,
        ReplicaSelected = replicaModes and replicaModes[MODE] and replicaModes[MODE].Selected
    }
end

local steps = {}

function steps.Begin(H: any): { [string]: any }
    assert(not state.Session, "already begun; call End first")
    H.BeginSession()
    state.Session = true
    endActiveGame(H)
    local started, startErr = pcall(H.StartStage, "Sandbox", SANDBOX_MAP)
    local currentGame = H.GetGame()
    assert(currentGame and currentGame:GetGamemode() == "Sandbox", `Sandbox did not start: {tostring(startErr)}`)
    local voteDeadline = os.clock() + 15
    while os.clock() < voteDeadline and not currentGame:IsActive() do
        local votePrompt = currentGame.Maid.GameMaid and currentGame.Maid.GameMaid.VotePrompt
        if votePrompt and votePrompt.Request_Response then
            pcall(votePrompt.Request_Response, votePrompt, H.GetPlayer(), true)
        end
        task.wait(0.5)
    end
    task.wait(2)

    local gamePlayer = currentGame.GamePlayers[H.GetPlayer()]
    assert(gamePlayer, "no game player for Ricky")
    local unit, reason = gamePlayer:PlaceUnit(getUnitData(H), nil, getPlacementCFrame(), true)
    assert(unit, `placement failed: {tostring(reason)}`)
    state.Unit = unit
    for gameUnitId, gameUnit in gamePlayer.GameUnits do
        if gameUnit == unit then
            state.UnitId = gameUnitId
        end
    end

    local playerGui = H.GetPlayer():WaitForChild("PlayerGui")
    if not playerGui:FindFirstChild(PROBE_NAME) then
        ServerStorage.DevTools[PROBE_NAME]:Clone().Parent = playerGui
    end
    task.wait(2)
    return { Started = started, Active = currentGame:IsActive(), Status = status(H) }
end

function steps.Status(H: any): { [string]: any }
    return status(H)
end

function steps.End(H: any): { [string]: any }
    local player = H.GetPlayer()
    local probe = player:FindFirstChild("PlayerGui") and player.PlayerGui:FindFirstChild(PROBE_NAME)
    if probe then
        probe:Destroy()
    end
    state.Unit, state.UnitId = nil, nil
    if not state.Session then
        return { Ended = false }
    end
    state.Session = false
    local result = H.EndSession()
    return { Ended = true, Restored = result.Restored, Remaining = result.Remaining }
end

return function(H: any, step: string, ...: any): any
    local handler = steps[step]
    assert(handler, `unknown step {tostring(step)}`)
    return handler(H, ...)
end
