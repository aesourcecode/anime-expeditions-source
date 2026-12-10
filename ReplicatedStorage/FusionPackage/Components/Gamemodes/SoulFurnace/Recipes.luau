-- Heat bar colours for the Soul Furnace HUD. Forge names, icons and rarity come from the
-- forge shop and asset data.
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)

local Display = {}

-- Bar colours for the heat bar; each filled bar sweeps a new colour over the last.
Display.HeatPalette = {
    Colors.Gradients.Red,
    Colors.Gradients.Blue,
    Colors.Gradients.Purple,
    Colors.Gradients.Yellow,
    Colors.Gradients.Green,
    Colors.Gradients.Pink,
    Colors.Gradients.Cyan,
    Colors.Gradients.Orange,
    Colors.Gradients.BrightPurple,
    Colors.Gradients.Gold
}

function Display.GetHeatGradient(bar: number): ColorSequence
    return Display.HeatPalette[(bar - 1) % #Display.HeatPalette + 1]
end

return Display
