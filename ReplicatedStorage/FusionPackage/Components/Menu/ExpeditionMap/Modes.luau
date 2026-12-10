-- Expedition map stage modes (icon, name, gradient) and route rules. Route shape: Rows of
-- stages, Path of chosen indices per row.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Images = require(Package.Images)

export type Stage = {
    Gamemode: string,
    MapName: string,
    Targets: { number }?
}
export type Route = {
    Rows: { { Stage } },
    Path: { number }
}
export type Mode = {
    DisplayName: string,
    Icon: string,
    Gradient: ColorSequence
}

local Modes = {}

Modes.ByGamemode = {
    Story = {
        DisplayName = "Story",
        Icon = Images.Icons_26px.Quests,
        Gradient = Constants.GamemodeGradients.Story
    },
    Raid = {
        DisplayName = "Raid",
        Icon = Images.Icons_26px.DualSwords,
        Gradient = Constants.GamemodeGradients.Raid
    },
    Rift = {
        DisplayName = "Rift",
        Icon = Images.Icons_26px.Dark,
        Gradient = Colors.Gradients.Purple
    },
    BossRush = {
        DisplayName = "Boss Rush",
        Icon = Images.Icons_26px.BossWaves,
        Gradient = Constants.GamemodeGradients.BossRush
    },
    Portal = {
        DisplayName = "Portal",
        Icon = Images.Icons_26px.Portal,
        Gradient = Constants.GamemodeGradients.Portal
    }
} :: { [string]: Mode }

function Modes.GetMode(gamemode: string?): Mode
    return Modes.ByGamemode[gamemode or ""] or Modes.ByGamemode.Story
end

function Modes.IsAvailable(rows: { { Stage } }, path: { number }, row: number, index: number): boolean
    if row ~= #path + 1 then
        return false
    end
    if row == 1 then
        return true
    end

    local previous = rows[row - 1][path[row - 1]]
    return previous ~= nil and table.find(previous.Targets or {}, index) ~= nil
end

return Modes
