export type HiddenEntry = {
    Instance: Instance,
    Value: any
}

export type ActiveDoorSequence = {
    Player: Player,
    DoorModel: Model,
    Character: Model,
    Animations: Folder,
    IsLocalPlayer: boolean,
    Root: BasePart?,
    WasAnchored: boolean,
    StandHold: { Instance }?,
    HasCleanedUp: boolean,
    HiddenEntries: { HiddenEntry },
    InvisibleTouchConnection: RBXScriptConnection?,
    HasDuckedMusic: boolean,
    KnockingTrack: AnimationTrack?,
    KnockingSound: Sound?,
    OpeningDoorTrack: AnimationTrack?,
    OpeningDoorHoldThread: thread?,
    IsClosingDoor: boolean,
    OpeningDoorHeld: boolean,
    OpenStartedAt: number,
    HasStartedTrickSuck: boolean,
    RestoreMovement: () -> ()
}

return {}
