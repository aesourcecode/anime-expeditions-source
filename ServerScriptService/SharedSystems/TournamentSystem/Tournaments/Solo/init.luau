local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local TournamentClass = require(ServerScriptService.SharedSystems.TournamentSystem.TournamentClass)

local TournamentParams = require(script.Parameters)

local Solo = {}
Solo.__index = Solo

type Solo = typeof(setmetatable({} :: {}, Solo))
export type Class = Solo & TournamentClass.Class

function Solo.new(): Class
    local self = setmetatable(TournamentClass.new(script.Name, TournamentParams) :: any, Solo) :: Class
    setmetatable(Solo, TournamentClass)

    self:Initialize()

    return self
end

function Solo.GetTournamentInfo(self: Class)
    local base = TournamentClass.GetTournamentInfo(self)
    local season = base.Season
    return TableUtils.Merge(base, {
        MapName = self:GetMap(),
        IsTraitless = season % 2 ~= 0,
        BracketSeed = true
    })
end

return Solo
