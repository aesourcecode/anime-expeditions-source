local PhysicsService = game:GetService("PhysicsService")

local Groups = {
    "Summon",
    "Unit",
    "Enemy",
    "Player",
    "Spectator",
    "VFX",
    "NonCollideable"
}

for _, group in ipairs(Groups) do
    local success, result = pcall(function()
        return PhysicsService:RegisterCollisionGroup(group)
    end)

    if not success then
        warn(result)
    end
end

local NoCollide = {
    Unit = {
        "Unit",
        "Enemy",
        "Player",
        "VFX",
        "Summon"
    },

    Player = {
        "Player",
        "Enemy",
        "Unit",
        "VFX",
        "Summon",
        "Spectator"
    },

    Spectator = {
        "Player",
        "Enemy",
        "Unit",
        "VFX",
        "Summon",
        "Spectator"
    },

    Enemy = {
        "Enemy",
        "Player",
        "Unit",
        "VFX",
        "Summon"
    },

    Summon = {
        "Summon",
        "Player",
        "Enemy",
        "Unit",
        "VFX"
    },

    NonCollideable = "All"
}

for groupA, list in pairs(NoCollide) do
    if list == "All" then
        for _, groupB in ipairs(Groups) do
            PhysicsService:CollisionGroupSetCollidable(groupA, groupB, false)
        end
        PhysicsService:CollisionGroupSetCollidable(groupA, "Default", false)
    else
        for _, groupB in ipairs(list) do
            PhysicsService:CollisionGroupSetCollidable(groupA, groupB, false)
        end
    end
end
