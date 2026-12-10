local ter = workspace.Terrain

local sizeCells = 1250
local half = math.floor(sizeCells / 2)
local centerCell = ter:WorldToCellPreferSolid(Vector3.zero)
local minCell = Vector3int16.new(centerCell.X - half, centerCell.Y - half, centerCell.Z - half)
local maxCell = Vector3int16.new(minCell.X + sizeCells, minCell.Y + sizeCells, minCell.Z + sizeCells)

local region = Region3int16.new(minCell, maxCell)
local tr = ter:CopyRegion(region)
tr.Name = "Region"
tr.Parent = workspace
