local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Assets = ReplicatedStorage:WaitForChild("Assets")
local Colors = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Colors"))
local Images = require(ReplicatedStorage:WaitForChild("FusionPackage"):WaitForChild("Images"))
local Gamemodes =
    require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Information"):WaitForChild("Gamemodes"))
local LobbyTeleportParts = Assets:WaitForChild("LobbyTeleportParts")
local TeleportPoints = workspace:WaitForChild("TeleportPoints")
local InteractZones = workspace:WaitForChild("InteractZones")

local Areas = {}

Areas.Types = {
    Upgrade = {
        DisplayName = "Upgrade",
        Gradient = Colors.Gradients.BrightPurple,
        Icon = Images.Icons_26px.Upgrade,
        LayoutOrder = 1
    },
    Gamemode = {
        DisplayName = "Gamemode",
        Gradient = Colors.Gradients.BrightBlue,
        Icon = Images.Icons_26px.Sword,
        LayoutOrder = 2
    },
    Lobby = {
        DisplayName = "Lobby",
        Gradient = Colors.Gradients.Blue,
        Icon = Images.Icons_26px.Compass,
        LayoutOrder = 3
    },
    Shop = {
        DisplayName = "Shop",
        Gradient = Colors.Gradients.Yellow,
        Icon = Images.Icons_26px.Coins,
        LayoutOrder = 4
    },
    Expedition = {
        DisplayName = "Expedition",
        Gradient = Colors.Gradients.Cyan,
        Icon = Images.Icons_26px.Wagon,
        LayoutOrder = 5
    },

    Favorites = {
        DisplayName = "Favorites",
        Gradient = Colors.Gradients.BrightYellow,
        Icon = Images.Icons_26px.Star,
        LayoutOrder = -5
    }
}

export type AreaInfo = {
    DisplayName: string,
    Type: keyof<typeof(Areas.Types)>,
    Description: string?,
    Image: string?,

    CFrame: CFrame?,
    CameraZoom: number?,
    CameraOrientation: Vector3?,

    Hidden: boolean?,
    RequiredLevel: boolean?,
    TrustedOnly: boolean?,
    RequiredRole: string?
}

Areas.List = {
    -- Lobby
    Spawn = {
        DisplayName = "Spawn",
        Type = "Lobby",
        Description = "The starting point of your adventure.",
        Image = "rbxassetid://92496968278838"
    },
    LevelMilestones = {
        DisplayName = "Level Milestones",
        Type = "Lobby",
        Description = "Claim rewards for reaching new level milestones.",
        Image = "rbxassetid://72059645994899"
    },
    Showcase = {
        DisplayName = "Showcase",
        Type = "Lobby",
        Description = "Try out your units.",
        Image = "rbxassetid://135835818717536"
    },
    Leaderboards = {
        DisplayName = "Leaderboards",
        Type = "Lobby",
        Description = "See the strongest players and top rankings.",
        Image = "rbxassetid://73812786577482"
    },
    AFKChamber = {
        DisplayName = "AFK Chamber",
        Type = "Lobby",
        Description = "Earn rewards while away from the game.",
        Image = "rbxassetid://90936774248618"
    },
    Index = {
        DisplayName = "Index",
        Type = "Lobby",
        Description = "Track every unit, enemy and equipment discovered.",
        Image = "rbxassetid://76774840870966"
    },
    Guild = {
        DisplayName = "Guilds",
        Description = "Join forces with other players and grow stronger together.",
        Type = "Lobby",
        Image = "rbxassetid://85022616378523"
    },

    -- Summon
    Summon = {
        DisplayName = "Summon",
        Type = "Lobby",
        Description = "Summon powerful new units to your team.",
        Image = "rbxassetid://99219552851718"
    },
    SummonArea = {
        DisplayName = "Summon",
        Type = "Lobby",
        Description = "Summon powerful new units to your team.",
        Hidden = true
    },

    -- Upgrades
    Upgrades = {
        DisplayName = "Upgrades",
        Type = "Upgrade",
        Description = "Enhance your units to increase their power.",
        Image = "rbxassetid://125919558020923"
    },
    Evolve = {
        DisplayName = "Evolve",
        Type = "Upgrade",
        Description = "Evolve units to unlock stronger forms and abilities.",
        Image = "rbxassetid://71822950593676"
    },
    Crafting = {
        DisplayName = "Crafting",
        Type = "Upgrade",
        Description = "Craft valuable items to improve their potential.",
        Image = "rbxassetid://91230265589042"
    },
    TraitReroll = {
        DisplayName = "Traits",
        Type = "Upgrade",
        Description = "Reroll unit traits to improve their potential.",
        Image = "rbxassetid://132822920068471"
    },
    StatReroll = {
        DisplayName = "Stat Potential",
        Type = "Upgrade",
        Description = "Reroll or Transfer unit stats to improve their potential.",
        Image = "rbxassetid://71090082087247"
    },
    ShinyTransfer = {
        DisplayName = "Shiny Converter",
        Type = "Upgrade",
        Description = "Transfer or Restore shiny status between units.",
        Image = "rbxassetid://87196301041810"
    },
    UnitAscension = {
        DisplayName = "Unit Ascension",
        Type = "Upgrade",
        Description = "Ascend units beyond their current limits.",
        Image = "rbxassetid://140180583917969"
    },

    -- Gamemodes
    Story = {
        DisplayName = "Story",
        Description = "Travel and defeat different worlds and campaigns.",
        Type = "Gamemode",
        Image = "rbxassetid://94128186743338"
    },
    Raid = {
        DisplayName = "Raid",
        Description = "Test your limits and take on stronger enemies.",
        Type = "Gamemode",
        Image = "rbxassetid://140178805247940"
    },
    Tournament = {
        DisplayName = "Tournament",
        Description = "Compete against others to earn exclusive prizes.",
        Type = "Gamemode",
        Image = "rbxassetid://81731450189417"
    },
    Tower = {
        DisplayName = "Tower",
        Description = "Compete against others to earn exclusive prizes.",
        Type = "Gamemode",
        Image = "rbxassetid://129488821849279"
    },
    BossRush = {
        DisplayName = "Boss Rush",
        Description = "Survive against waves of bosses and face against the ultimate boss.",
        Type = "Gamemode",
        Image = "rbxassetid://114963720512008"
    },

    -- Shops
    GoldShop = {
        DisplayName = "Gold Shop",
        Description = "Spend Gold on useful items.",
        Type = "Shop",
        Image = "rbxassetid://137216571167665"
    },
    RaidShop = {
        DisplayName = "Raid Shop",
        Description = "Spend Raid Tokens on useful items.",
        Type = "Shop",
        Image = "rbxassetid://89279808802224"
    },
    RiftShop = {
        DisplayName = "Rift Shop",
        Description = "Spend rift currency on useful items.",
        Type = "Shop",
        Image = "rbxassetid://130560836298086"
    },

    -- Expedition
    Expedition = {
        DisplayName = "Expedition Hub",
        Type = "Expedition",
        Description = "Play and Manage all Expedition resources and buildings.",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Image = "rbxassetid://73494037225392"
    },
    ResourceDrill = {
        DisplayName = "Resource Drill",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    TrainingGrounds = {
        DisplayName = "Training Grounds",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    GoldMine = {
        DisplayName = "Gold Mine",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    ExpeditionCenter = {
        DisplayName = "Expedition Center",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    ExpeditionShop = {
        DisplayName = "Expedition Shop",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    ResearchLab = {
        DisplayName = "Research Lab",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    Armory = {
        DisplayName = "Armory",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    },
    QuestBoard = {
        DisplayName = "Quest Board",
        Type = "Expedition",
        RequiredLevel = Gamemodes.Expedition.RequiredLevel,
        Hidden = true
    }
}

local function addTeleportArea(teleportInput: BasePart | Attachment)
    local areaInfo = Areas.List[teleportInput.Name]
    if not areaInfo then
        if RunService:IsRunning() then
            -- warn(teleportInput.Name)
        end
        return
    end
    if areaInfo.CFrame then
        return
    end

    areaInfo.CFrame = teleportInput.CFrame

    if teleportInput.Parent == InteractZones then
        areaInfo.CFrame *= CFrame.new(0, 0, -4) * CFrame.fromOrientation(0, math.pi, 0)
    end

    local trackedAttributes = { "CameraZoom", "CameraOrientation" }
    for _, attribute in trackedAttributes do
        local attributeValue = teleportInput:GetAttribute(attribute)
        if attributeValue then
            areaInfo[attribute] = attributeValue
        end
    end
end

for _, child in InteractZones:GetChildren() do
    addTeleportArea(child)
end
InteractZones.ChildAdded:Connect(addTeleportArea)

for _, child in LobbyTeleportParts:GetChildren() do
    addTeleportArea(child)
end
LobbyTeleportParts.ChildAdded:Connect(addTeleportArea)

for _, child in TeleportPoints:GetChildren() do
    addTeleportArea(child)
end
TeleportPoints.ChildAdded:Connect(addTeleportArea)

return Areas
