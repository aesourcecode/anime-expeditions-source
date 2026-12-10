local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Images = require(FusionPackage:WaitForChild("Images"))

local Sets = {
    Economy = {
        Name = "Economy",
        Icon = "rbxassetid://87034628222399"
    },
    DOT = {
        Name = "DoT",
        Icon = "rbxassetid://116778963715748"
    },
    Summon = {
        Name = "Summon",
        Icon = Images.ModifierIcons.Summoner
    },
    Buff = {
        Name = "Buff",
        Icon = Images.ModifierIcons.Soldier
    },
    FollowUp = {
        Name = "Follow-Up",
        Icon = Images.ModifierIcons.Speedy
    },
    Payload = {
        Name = "Payload",
        Icon = "rbxassetid://105326442328296"
    },
    Elemental = {
        Name = "Elementalism",
        Icon = "rbxassetid://130583054634537"
    },

    -- Eclipse
    Redemption = {
        Name = "Redemption",
        Icon = "rbxassetid://87034628222399"
    },
    Sacrifice = {
        Name = "Sacrifice",
        Icon = "rbxassetid://87034628222399"
    },
    Neutral = {
        Name = "Neutral",
        Icon = "rbxassetid://87034628222399"
    }
}

for _, element in { "Neutral", "Dark", "Storm", "Light", "Terra", "Gale", "Hydro", "Flame" } do
    for _, prefix in { "Expedition", "EclipseEvent" } do
        Sets[prefix .. element] = {
            Name = element,
            Icon = Images.ElementIcons[element]
        }
    end
end

return Sets
