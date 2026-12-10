local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")
local ServerModules = ServerStorage.Modules

local Information = require(ReplicatedStorage.Shared.Information)
local PlayerClasses = require(ServerModules.PlayerClasses)
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local TournamentParams = require(script.Parameters)

local Release = {}
Release.__index = Release

type Release = typeof(setmetatable({} :: {}, Release))
export type Class = Release & TournamentClass.Class

Release.DISABLED = true

function Release.new(): Class
    local self = setmetatable(TournamentClass.new(script.Name, TournamentParams) :: any, Release) :: Class
    setmetatable(Release, TournamentClass)

    self:Initialize()

    return self
end

function Release.GetTournamentInfo(self: Class)
    local base = TournamentClass.GetTournamentInfo(self)
    return TableUtils.Merge(base, {
        MapName = self:GetMap(),
        IsTraitless = false
    })
end

function Release.GetMap(self: Class, season: number)
    return self.Parameters.Map
end

function Release.VerifyAccess(self: Class, players: {}): boolean
    for _, player in players do
        local playerClass = PlayerClasses[player]
        if not playerClass then
            return false, `Could not find data for {player.Name}`
        end

        local hotbarUnits = playerClass:GetHotbarUnits()
        for _, unitName in hotbarUnits do
            local unitInfo = Information.Units[unitName]
            if not unitInfo then
                continue
            end

            if unitInfo.Update and unitInfo.Update > 0 then
                return false, `{player.Name} has a Unit past Update 0 equipped! Please only equip Update 0 units.`
            end
        end
    end
    return true
end

return Release
