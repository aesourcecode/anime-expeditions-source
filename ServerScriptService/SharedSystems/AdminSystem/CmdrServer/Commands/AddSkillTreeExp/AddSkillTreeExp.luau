--[[

AddSkillTreeExp

Debug command that adds (or with a negative amount, removes) unspent XP for one expedition
skill tree, for testing purchases before XP rewards exist.

--]]

return {
    Name = "AddSkillTreeExp",
    Aliases = { "AddSkillTreeXP" },
    Description = "Add XP to a player's expedition skill tree",
    Group = "Custom",
    Args = {
        {
            Type = "player",
            Name = "Player"
        },
        {
            Type = "skillTree",
            Name = "Tree"
        },
        {
            Type = "integer",
            Name = "Exp"
        }
    }
}
