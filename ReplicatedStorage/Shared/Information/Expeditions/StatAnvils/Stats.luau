local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))

local Cards = {
    Damage = {
        Type = "Multiply",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    Range = {
        Type = "Multiply",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    SPA = {
        Type = "Multiply",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen,
        Minus = true,
        Cap = 50
    },
    CritChance = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    CritDamage = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    SummonHealth = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen,
        Cap = 200
    },
    SummonDamage = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    PayloadHealth = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen,
        Cap = 50,
        IsGameBuff = true
    },
    EXPMultiplier = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen,
        IsGameBuff = true
    },
    DoTDamage = {
        Type = "Multiply",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    FollowUpDamage = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    YenGeneration = {
        Type = "Multiply",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen,
        IsGameBuff = true
    },
    ArchetypeDamage = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    ElementDamage = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen
    },
    BonusMatchRewards = {
        Type = "Add",
        Icon = Images.ModifierIcons.Momentum,
        Gradient = Colors.Gradients.BrightGreen,
        Cap = 100,
        IsGameBuff = true
    }
}

return Cards
