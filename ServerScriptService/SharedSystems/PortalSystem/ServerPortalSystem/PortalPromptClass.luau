local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Portals = require(ReplicatedStorage.Shared.Information.Portals)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)

local PlayerClasses = require(ServerStorage.Modules.PlayerClasses)
local ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local VotePromptClass = require(ServerStorage.Modules.VotePromptClass)
local promptReplicaToken = ReplicaService.Token("PortalSelectionPrompt")

export type Parameters = VotePromptClass.Parameters & {
    Portals: { Portals.PortalData },
    VoteTime: number?
}
local DefaultParameters: Parameters = {
    Portals = {},
    VoteTime = 10,

    ReplicaToken = promptReplicaToken,
    AutoDestroy = false
}

local PortalPrompt = {}
PortalPrompt.__index = PortalPrompt
setmetatable(PortalPrompt, VotePromptClass)

export type Class = VotePromptClass.Class & typeof(setmetatable({} :: {}, PortalPrompt))

function PortalPrompt.new(params: Parameters?): Class
    local params: Parameters = TableUtils.Merge(DefaultParameters, params or {})
    if params.VoteTime then
        params.EndTime = os.time() + params.VoteTime
    end

    local self = setmetatable(VotePromptClass.new(params) :: any, PortalPrompt) :: Class

    return self
end

-- Override VotePromptClass.GetParameters return type
function PortalPrompt.GetParameters(self: Class): Parameters
    return VotePromptClass.GetParameters(self)
end

local function getPortalScore(portalData: Portals.PortalData, portalSettings: Portals.PortalSettings, cache: {}): number
    if cache[portalData] then
        return cache[portalData]
    end

    local score = 0

    local queueData = Portals:GetQueueData(nil, portalData)
    local elements = portalSettings.AutoSelectionElements or {}
    local archetypes = portalSettings.AutoSelectionArchetypes or {}
    local priorityResistances = TableUtils.MergeValues(elements, archetypes)

    for resistance, value in queueData.Resistances do
        if table.find(priorityResistances, resistance) then
            score += 1
        end
    end

    local modifiers = portalSettings.AutoSelectionModifiers or {}
    for modifier in queueData.Modifiers do
        if table.find(modifiers, modifier) then
            score += 1
        end
    end

    cache[portalData] = score
    return score
end

local function getBestPortalCandidate(playerClass: PlayerClasses.Class, portals: { Portals.PortalData }): number
    local portalSettings = playerClass:Get({ "Settings", "PortalSettings", portals[1].Asset }) or {}
    if not next(portalSettings) then
        return 1
    end

    local output = table.clone(portals)
    local cache = {}

    table.sort(output, function(a, b)
        local tierA, tierB = a.Tier, b.Tier
        if tierA ~= tierB then
            return tierA > tierB
        end

        local scoreA = getPortalScore(a, portalSettings, cache)
        local scoreB = getPortalScore(b, portalSettings, cache)
        if scoreA ~= scoreB then
            return scoreA > scoreB
        end
        return table.find(portals, a) < table.find(portals, b)
    end)
    return table.find(portals, output[1]) or 1
end

function PortalPrompt.GetDefaultResponse(self: Class): { number }
    local player = self:GetPlayers()[1]
    local parameters: Parameters = self:GetParameters()
    local playerClass = player and PlayerClasses[player]
    if not playerClass or #parameters.Portals == 0 then
        return { 1 }
    end

    local bestIndex = getBestPortalCandidate(playerClass, parameters.Portals)
    return { bestIndex }
end

-- Return first portal chosen
function PortalPrompt.DetermineResult(self: Class): any?
    local parameters: Parameters = self:GetParameters()
    local responses = self:GetResponses()

    for _, selections in responses do
        for _, selectedIndex in selections do
            local result = { selectedIndex }
            self:SetResult(result)
            return result
        end
    end
end

-- Delay replica destruction for client UI animation
function PortalPrompt.SetResult(self: Class, ...)
    VotePromptClass.SetResult(self, ...)

    task.delay(1, function()
        if self.Destroy then
            self:Destroy()
        end
    end)
end

function PortalPrompt.Request_Response(self: Class, player: Player, response: {}?)
    if not self:HasPlayer(player) then
        warn(`Player {player} responded to a vote prompt they don't belong to`)
        return
    end

    local parameters = self:GetParameters()
    local selectionAmount = parameters.SelectionAmount or 1
    if response ~= nil then
        assert(typeof(response) == "table", `expected table response, got {typeof(response)}`)
        assert(#response == selectionAmount, `player sent too many selections ({#response} > {selectionAmount})`)
    end

    self.Replica:Set({ "Responses", player }, response)

    return self:DetermineResult()
end

return PortalPrompt
