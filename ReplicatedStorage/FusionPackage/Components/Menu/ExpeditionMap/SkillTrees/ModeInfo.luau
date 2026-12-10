-- A tree's look comes from its gamemode's stage type, so it matches the route map
const Colors = require("@game/ReplicatedStorage/FusionPackage/Colors")
const Dependencies = require("@game/ReplicatedStorage/FusionPackage/Dependencies")
const Images = require("@game/ReplicatedStorage/FusionPackage/Images")
const Rules = require("@game/ReplicatedStorage/Shared/Information/SkillTrees/Rules")

export type ModeInfo = {
    Name: string,
    Icon: string,
    Gradient: ColorSequence
}

return function(tree: Rules.Tree): ModeInfo
    const stageType = Dependencies.Information.Expeditions.Runs.StageTypes[tree.Gamemode] or {}
    return {
        Name = tree.Name,
        Icon = stageType.Icon or Images.Icons_26px.Star,
        Gradient = stageType.Gradient or Colors.Gradients.Grey
    }
end
