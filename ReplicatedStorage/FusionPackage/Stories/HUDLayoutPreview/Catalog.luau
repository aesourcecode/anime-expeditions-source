-- Audited against the current HUD constructors on October 5, 2026. Availability is
-- supplied by the mounting controller; these are not unlocks.
export type Entry = {
    Id: string,
    Label: string,
    Menu: string?,
    Kind: string,
    Gradient: string,
    Width: number,
    Height: number,
    Contexts: { string },
    Home: { [string]: string },
    Gate: string?
}

local Catalog: { Entry } = {
    {
        Id = "Shop",
        Label = "Store",
        Kind = "Menu",
        Gradient = "Shop",
        Width = 192,
        Height = 64,
        Menu = "Shop",
        Contexts = { "Lobby" },
        Home = { Lobby = "Left" }
    },
    {
        Id = "UnitInventory",
        Label = "Units",
        Kind = "Menu",
        Gradient = "UnitInventory",
        Width = 90,
        Height = 90,
        Menu = "UnitInventory",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "Left", Match = "BottomLeft" },
        Gate = "UnitManagement"
    },
    {
        Id = "ItemInventory",
        Label = "Items",
        Kind = "Menu",
        Gradient = "ItemInventory",
        Width = 90,
        Height = 90,
        Menu = "ItemInventory",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "Left", Match = "BottomLeft" }
    },
    {
        Id = "Quests",
        Label = "Quests",
        Kind = "Menu",
        Gradient = "Quests",
        Width = 90,
        Height = 90,
        Menu = "Quests",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "Left", Match = "BottomLeft" }
    },
    {
        Id = "Summon",
        Label = "Summon",
        Kind = "Menu",
        Gradient = "Summon",
        Width = 90,
        Height = 90,
        Menu = "Summon",
        Contexts = { "Lobby" },
        Home = { Lobby = "Left" }
    },
    {
        Id = "Areas",
        Label = "Areas",
        Kind = "Menu",
        Gradient = "Areas",
        Width = 90,
        Height = 90,
        Menu = "Areas",
        Contexts = { "Lobby" },
        Home = { Lobby = "Left" }
    },
    {
        Id = "Play",
        Label = "Play",
        Kind = "Menu",
        Gradient = "Play",
        Width = 90,
        Height = 90,
        Menu = "Play",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "Left", Match = "BottomLeft" },
        Gate = "Party"
    },
    {
        Id = "Events",
        Label = "Events",
        Kind = "Menu",
        Gradient = "Events",
        Width = 192,
        Height = 64,
        Menu = "Events",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "Left", Match = "BottomLeft" },
        Gate = "Party"
    },
    {
        Id = "Battlepass",
        Label = "Battlepass",
        Kind = "Menu",
        Gradient = "Battlepass",
        Width = 90,
        Height = 90,
        Menu = "Battlepass",
        Contexts = { "Lobby" },
        Home = { Lobby = "Right" }
    },
    {
        Id = "Guild",
        Label = "Guild",
        Kind = "Menu",
        Gradient = "Guild",
        Width = 90,
        Height = 90,
        Menu = "Guild",
        Contexts = { "Lobby" },
        Home = { Lobby = "Right" }
    },
    {
        Id = "Profile",
        Label = "Profile",
        Kind = "Menu",
        Gradient = "Profile",
        Width = 90,
        Height = 90,
        Menu = "Profile",
        Contexts = { "Lobby" },
        Home = { Lobby = "Right" }
    },
    {
        Id = "Calendar",
        Label = "Calendar",
        Kind = "Menu",
        Gradient = "Calendar",
        Width = 90,
        Height = 90,
        Menu = "Calendar",
        Contexts = { "Lobby" },
        Home = { Lobby = "Right" }
    },
    {
        Id = "Fishing",
        Label = "Fishing",
        Kind = "Menu",
        Gradient = "Fishing",
        Width = 90,
        Height = 90,
        Menu = "Fishing",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "BottomLeft", Match = "BottomLeft" },
        Gate = "Fishing"
    },
    {
        Id = "FishingRod",
        Label = "Fishing Rod",
        Kind = "Menu",
        Gradient = "FishingRod",
        Width = 90,
        Height = 90,
        Menu = "FishingRod",
        Contexts = { "Lobby", "Match" },
        Home = { Lobby = "BottomLeft", Match = "BottomLeft" },
        Gate = "Fishing"
    },
    {
        Id = "UnitManager",
        Label = "Unit Manager",
        Kind = "Action",
        Gradient = "Blue",
        Width = 200,
        Height = 48,
        Contexts = { "Match" },
        Home = { Match = "Right" }
    },
    {
        Id = "StageInfo",
        Label = "Stage Info",
        Kind = "Action",
        Gradient = "Yellow",
        Width = 200,
        Height = 48,
        Contexts = { "Match" },
        Home = { Match = "Right" },
        Gate = "StageInfo"
    },
    {
        Id = "AutoPlay",
        Label = "Auto Play",
        Kind = "Action",
        Gradient = "BrightGreen",
        Width = 200,
        Height = 48,
        Contexts = { "Match" },
        Home = { Match = "Right" },
        Gate = "AutoPlay"
    },
    {
        Id = "SandboxControls",
        Label = "Sandbox Controls",
        Kind = "Action",
        Gradient = "Green",
        Width = 200,
        Height = 48,
        Contexts = { "Match" },
        Home = { Match = "Right" },
        Gate = "Sandbox"
    }
}

return Catalog
