return {
    Name = "SpawnEnemy",
    Aliases = { "SpawnEnemy" },
    Description = "Spawn an enemy type into your current game",
    Group = "Custom",
    Args = {
        {
            Type = "enemyType",
            Name = "Enemy Type"
        },
        {
            Type = "number",
            Name = "Enemy Health",
            Optional = true
        },
        {
            Type = "enemyMechanicType",
            Name = "Enemy Mechanic",
            Optional = true
        }
    }
}
