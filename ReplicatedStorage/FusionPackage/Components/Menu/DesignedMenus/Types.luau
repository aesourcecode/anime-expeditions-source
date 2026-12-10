local Fusion = require("@packages/Fusion")

export type Reward = { Asset: string, Amount: number?, Data: { [string]: any }? }
export type StatRow = { [number]: string | Color3 }
export type Action = (action: string, payload: { [string]: any }) -> ()
export type Properties<T> = {
    Data: Fusion.UsedAs<T>,
    OnAction: Action?,
    Busy: Fusion.UsedAs<boolean>?,
    OnClose: (() -> ())?,
    Parent: Instance?,
    Visible: Fusion.UsedAs<boolean>?,
    DeviceScale: Fusion.UsedAs<number>?,
    Position: Fusion.UsedAs<UDim2>?,
    AnchorPoint: Fusion.UsedAs<Vector2>?
}
export type Quest = {
    Id: string,
    Category: string,
    Title: string,
    Description: string,
    Progress: number,
    Goal: number,
    Rewards: { Reward },
    Claimed: boolean?,
    Pinned: boolean?
}
export type InventoryEntry = {
    Id: string,
    Asset: string,
    Category: string,
    Amount: number?,
    Data: { [string]: any }?,
    Stats: { StatRow }?,
    Passive: string?,
    PassiveDescription: string?,
    Equipped: boolean?
}
export type Recipe = {
    Id: string,
    Asset: string,
    Category: string,
    Requirements: { { Asset: string, Owned: number, Amount: number } },
    Stats: { StatRow }?,
    Passive: string?,
    PassiveDescription: string?
}
export type Target = {
    Id: string,
    Asset: string,
    DisplayName: string?,
    Level: number,
    Goal: number,
    Obtained: boolean,
    Evolved: boolean?,
    Locked: boolean?,
    Claimed: boolean?,
    Rewards: { Reward }
}
export type RelicSet = {
    Id: string,
    Name: string,
    Map: string,
    Relics: { { Asset: string, Owned: boolean } },
    Bonuses: { { Count: number, Description: string } },
    Origin: string
}
export type MasteryNode = {
    Id: string,
    Name: string,
    Tier: number,
    Stat: string,
    Current: string,
    Next: string,
    Description: string,
    Cost: number,
    RequiredLevel: number,
    Unlocked: boolean?
}
return {}
