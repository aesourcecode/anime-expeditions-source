local Info = {}

Info.DisplayName = "Tournament Conqueror"
Info.Description = "Title for players who dominated tournaments"

Info.Type = "Title"
Info.Rarity = "Mythic"

Info.Icon = "rbxassetid://127345120309392"

Info.TitleText = "Global Tournament %s Conqueror (Duo)"
Info.Gradient = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 3)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 234, 0))
})

Info.Formatter = function(titleData: {}) -- bro this is chopped
    local Information = require(game.ReplicatedStorage.Shared.Information)
    local season = titleData.Season or 1
    local seasonDisplay = Information.Tournaments:GetSeasonDisplayName({ Identifier = "Duo" }, season)
    local display = typeof(seasonDisplay) == "number" and `S{tostring(seasonDisplay)}` or seasonDisplay

    return string.format(Info.TitleText, display)
end

Info.FillType = "Leaderboard"
Info.TextType = "Glow"

Info.BadgeImage = "rbxassetid://71169867671972"
Info.DecalImage = "rbxassetid://119410139813823"

-- Info.Flipbook = { Width = 100, Height = 100, Id = "", CellSize = Vector2.new(),
-- CellCount = 5, CellStart = 1, }

--

return Info
