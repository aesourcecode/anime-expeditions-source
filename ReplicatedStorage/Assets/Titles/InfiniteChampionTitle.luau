local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Info = {}

Info.DisplayName = "Tournament Conqueror"
Info.Description = "Title for players who dominated tournaments"

Info.Type = "Title"
Info.Rarity = "Mythic"

Info.Icon = "rbxassetid://127345120309392"

-- Info.TitleText = "Infinite #%s Conqueror"
Info.TitleText = "%sInfinite Champion%s%s"

Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 3)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 234, 0))
})

Info.Formatter = function(titleData: {}, isFullLength: boolean?)
    local Information = require(ReplicatedStorage.Shared.Information)
    local season = titleData.Season or 1
    local placement = titleData.Placement
    local mapName = Information.Maps:GetMapDisplayName(titleData.Map)

    local params = {
        `S{season} `,
        if placement then ` #{placement}` else "",
        if isFullLength and mapName then ` ({mapName})` else ""
    }
    return string.format(Info.TitleText, table.unpack(params))
end

Info.FillType = "Leaderboard"
Info.TextType = "Glow"

Info.BadgeImage = "rbxassetid://71169867671972"
Info.DecalImage = "rbxassetid://119410139813823"

-- Info.Flipbook = { Width = 100, Height = 100, Id = "", CellSize = Vector2.new(),
-- CellCount = 5, CellStart = 1, }

--

return Info
