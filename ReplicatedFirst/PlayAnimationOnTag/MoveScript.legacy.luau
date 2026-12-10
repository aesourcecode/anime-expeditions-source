-- This code works with any texture (Simply drag this script to your texture)

local MovingTexture = script.Parent
local OffsetU = 0
local OffsetV = 0
local SpeedU = 25 --How fast the texture moves (Up)(Higher = Slower)
local SpeedV = 25 --How fast the texture moves (Vertical)(Higher = Slower)

while wait() do
    -- Up
    if OffsetU == MovingTexture.StudsPerTileU * SpeedU then
        OffsetU = 0
    else
        script.Parent.OffsetStudsU = OffsetU / SpeedU
        OffsetU = OffsetU + 1
    end

    -- Vertical
    if OffsetV == MovingTexture.StudsPerTileV * SpeedV then
        OffsetV = 0
    else
        script.Parent.OffsetStudsV = OffsetV / SpeedV
        OffsetV = OffsetV + 1
    end
end

-- Code written by HeYSeNHeLlO_TR Texture from NeyDeyBee's Asset Pack
