local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local TournamentParams = require(script.Parameters)

local Duo = {}
Duo.__index = Duo

type Duo = typeof(setmetatable({} :: {}, Duo))
export type Class = Duo & TournamentClass.Class

function Duo.new(): Class
    local self = setmetatable(TournamentClass.new(script.Name, TournamentParams) :: any, Duo) :: Class
    setmetatable(Duo, TournamentClass)

    self:Initialize()

    return self
end

function Duo.GetTournamentInfo(self: Class)
    local base = TournamentClass.GetTournamentInfo(self)
    local season = base.Season
    return TableUtils.Merge(base, {
        MapName = self:GetMap(),
        IsTraitless = season % 2 == 0
    })
end

return Duo
