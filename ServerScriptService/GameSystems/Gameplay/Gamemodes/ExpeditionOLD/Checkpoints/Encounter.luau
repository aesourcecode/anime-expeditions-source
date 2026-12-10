local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local ExpeditionsInfo = require(ReplicatedStorage.Shared.Information.Expeditions)
local BaseNode = require(script.Parent.BaseNode)
local NPCClass = require(ServerScriptService.SharedSystems.NPCSystem.NPCClass)
local Information = require(ReplicatedStorage.Shared.Information)

local Encounter = setmetatable({}, { __index = BaseNode })
Encounter.__index = Encounter

-- Consts

const MAX_ENCOUNTER_WAIT = 120
const NPC_SPAWN_DELAY = 3.5
const REBOARD_DELAY = 4
const _REBOARD_RADIUS = 40

-- Types

export type PlayerState = {
    Resolved: boolean?,
    PendingBranchKey: string?,
    PendingResult: {}?,
    PendingPrice: number?,
    PendingTargetNodeTypes: { string }?,
    PendingResultText: string?
}

export type Class =
    typeof(setmetatable(
        {} :: {
            PlayerStates: { [Player]: PlayerState },
            ActiveNPC: NPCClass.Class?,
            ActiveUnitKey: string?,
            Completed: boolean
        },
        Encounter
    ))
    & BaseNode.Class

-- Main

function Encounter.new(gameClass: BaseNode.Game, nodeType: string?): Class
    return setmetatable(BaseNode.new(gameClass, nodeType or script.Name) :: any, Encounter) :: Class
end

function Encounter.OnNodeArrived(self: Class, sectionCF: CFrame)
    local gameClass = self.GameClass
    gameClass.NodeArrived:Fire(script.Name)
    gameClass:SetPayloadSpeed(0)
    gameClass:SetStatus(script.Name)
end

function Encounter.OnPayloadStopped(self: Class, sectionCF: CFrame)
    self.GameClass.NodeState = "AwaitingSelection"
end

function Encounter.GetPlayerState(self: Class, player: Player)
    local state = self.PlayerStates[player]
    if not state then
        state = {}
        self.PlayerStates[player] = state
    end
    return state
end

function Encounter.AllPlayersResolved(self: Class)
    for player, gamePlayer in self.GameClass.GamePlayers do
        local state = self.PlayerStates[player]
        if not state or not state.Resolved then
            return false
        end
    end
    return true
end

function Encounter.TryComplete(self: Class)
    if self.Completed or not self:AllPlayersResolved() then
        return
    end
    self.Completed = true

    self:UnloadNPCs()

    self.Maid.ReboardComplete = self:Delay(REBOARD_DELAY, function()
        -- if active node doesn't match, return
        if self.GameClass.ActiveNodeHandler ~= self then
            return
        end
        if self.GameClass.NodeState ~= "AwaitingSelection" then
            if not self:WaitForSignal(self.GameClass.PayloadStopped) then
                return
            end
            -- PayloadStopped may belong to the *next* node after node continue
            if self.GameClass.ActiveNodeHandler ~= self then
                return
            end
        end
        self.GameClass:SendNodeCompleted()
    end)
end
local function resolveAssetDisplay(token: string): string?
    if not Information:GetAsset(token) then
        return nil
    end
    return Information:GetAssetDisplayName(token)
end

function Encounter.UnloadNPCs(self: Class)
    if self.ActiveNPC and next(self.ActiveNPC) and self.ActiveNPC.Destroy then
        self.ActiveNPC:Destroy()
    end
end

function Encounter.WaitForNodeCompleted(self: Class)
    local gameClass = self.GameClass
    if not self:WaitForSignal(gameClass.NodeCompleted) then
        return
    end
    self.Maid.ReboardComplete = nil
    self:UnloadNPCs()
end

function Encounter.OnNodeReached(self: Class)
    local gameClass = self.GameClass

    gameClass:SetPayloadSpeed(ExpeditionsInfo.FastPayloadSpeed)
    gameClass:SetPaused(true)

    gameClass.MapClass:SetPendingSection("Checkpoint")

    self.PlayerStates = {}
    self.Completed = false

    -- self.Maid.MaxWaitTimeout = self:Delay(MAX_ENCOUNTER_WAIT, function() if
    -- self.Completed then return end warn("Encounter node stuck waiting on player
    -- resolution, forcing completion") self.Completed = true

    --  if self.ActiveNPC then self.ActiveNPC:Destroy() end

    --  self.GameClass:SendNodeCompleted() end)

    self.Maid.NPCSpawnDelay = self:Delay(NPC_SPAWN_DELAY, function()
        local mapName = gameClass:GetParameters().MapName

        local unitKey: string = gameClass.ForcedNextEncounter or ExpeditionsInfo:RollEncounterUnit(mapName)
        gameClass.ForcedNextEncounter = nil
        local data = ExpeditionsInfo:GetEncounterData(unitKey)

        local choices = {}

        for _, branchKey in ExpeditionsInfo.EncounterBranchOrder do
            local branch = data[branchKey]
            if not branch then
                continue
            end

            table.insert(choices, {
                Choice = branch.Label or branchKey,
                Dialogue = branch.Description
                    and ExpeditionsInfo:FormatText(branch.Description, branch, resolveAssetDisplay),

                RequestNode = "ENCOUNTER_CHOICE",
                RequestArgs = { unitKey, branchKey },
                AwaitNode = branchKey == "Engage" and "ENCOUNTER_DICE_ROLL_FINISHED" or nil,
                NoLeaveOption = true,

                Choices = {
                    {
                        Choice = "Yes",
                        RequestNode = "ENCOUNTER_CONFIRM",
                        RequestArgs = { unitKey, branchKey }
                    },

                    branchKey ~= "Engage" and {
                        Choice = "No",
                        RequestNode = "ENCOUNTER_LEAVE",
                        RequestArgs = { unitKey, branchKey }
                    } or nil
                }
            })
        end

        local npc = NPCClass.new(`Encounter_{self.GameClass.GameID}`, {
            Unit = data.Unit,
            Name = Information:GetAssetDisplayName(data.Unit),
            CFrame = CFrame.new(),

            ExtraData = {
                Source = "Expeditions",
                SectionName = "Checkpoint",
                PartName = "UnitHire1"
            }
        })

        npc:AddSubText({ Text = "Encounter", Icon = ExpeditionsInfo.NodeTypes.Encounter.Icon })
        npc:SetDialogue({ Dialogue = data.Dialogue, Choices = choices })

        if data.Gradient then
            npc:SetGradient(data.Gradient)
        end

        npc:Initialize()

        self.Maid:GiveTask(npc)

        self.ActiveNPC = npc
        self.ActiveUnitKey = unitKey

        for player, gamePlayer in gameClass.GamePlayers do
            gamePlayer.PlayerClass:IncrementQuestObjective("ExpeditionEncounter", 1, {
                Encounter = unitKey
            })
        end
    end)

    self:WaitForNodeCompleted()
end

return Encounter
