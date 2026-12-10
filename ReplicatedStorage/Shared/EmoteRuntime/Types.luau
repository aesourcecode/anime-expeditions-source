-- One context owns one actor's emote. Destroying it cancels its work and restores
-- changes.
export type CleanupTask = Instance | RBXScriptConnection | thread | (() -> ())
export type Information = {
    MovementCancel: boolean?,
    Grounded: boolean?,
    IgnoreFollowers: boolean?,
    MultiplePlayersRequired: number?,
    MinimumPlayers: number?,
    WaitDuration: number?,
    StartAfterWait: boolean?,
    IndividualExit: boolean?,
    GhostCompanions: boolean?,
    RoleOffsets: { CFrame }?,
    Duration: number?,
    WaitIndex: number?
}
export type ExtraData = {
    OwnerStats: { TraitsRerolled: number? }?,
    OwnerUserId: number?,
    WaitEndsAt: number?,
    StartTime: number?,
    OriginCFrame: CFrame?,
    ConcertSession: boolean?
}
export type Actor = { Character: Model, UserId: number }
export type AnimationOptions = {
    Looped: boolean?,
    Priority: Enum.AnimationPriority?,
    LoadOnly: boolean?,
    HoldLastFrame: boolean?
}
export type Context = {
    Character: Model,
    Root: BasePart,
    Assets: Instance,
    Role: number,
    Seed: number,
    IsLocal: boolean,
    UserId: number,
    ExtraData: ExtraData,
    Information: Information,
    IsAlive: (self: Context) -> boolean,
    Asset: (self: Context, path: string) -> Instance,
    Animation: (self: Context, path: string) -> Animation,
    Model: (self: Context, path: string) -> Model,
    Sound: (self: Context, path: string) -> Sound,
    Add: (self: Context, resource: CleanupTask) -> (),
    Spawn: (self: Context, callback: () -> ()) -> (),
    Delay: (self: Context, seconds: number, callback: () -> ()) -> (),
    Connect: (
        self: Context,
        signal: RBXScriptSignal,
        callback: (...any) -> ()
    ) -> RBXScriptConnection,
    OnEnded: (self: Context, track: AnimationTrack, callback: () -> ()) -> (),
    PlayAnimation: (
        self: Context,
        model: Model,
        animation: Animation,
        options: AnimationOptions?
    ) -> AnimationTrack,
    PlayTogether: (self: Context, tracks: { AnimationTrack }) -> (),
    PlaySequence: (self: Context, phases: { { AnimationTrack } }) -> (),
    PlaySound: (self: Context, sound: Sound, looped: boolean?) -> Sound?,
    Clone: <T>(self: Context, source: T & Instance) -> T,
    CloneCharacter: (self: Context, character: Model) -> Model,
    Attach: (
        self: Context,
        model: Model,
        target: BasePart,
        offset: CFrame?,
        absoluteScale: boolean?
    ) -> Model,
    Weld: (self: Context, target: BasePart, part: BasePart, offset: CFrame?) -> Weld,
    Offset: (self: Context, offset: CFrame) -> CFrame,
    SetCFrame: (self: Context, cframe: CFrame) -> (),
    Face: (self: Context, target: Model, degrees: number?) -> (),
    Freeze: (self: Context) -> (),
    DisableMovement: (self: Context) -> (),
    MoveForward: (self: Context, speed: number) -> (),
    GetParticipant: (self: Context, role: number) -> Model?,
    GetNearbyActors: (self: Context) -> { Actor },
    GetTime: (self: Context) -> number,
    GuiParent: (self: Context) -> Instance,
    Billboard: (self: Context, gui: GuiObject, adornee: BasePart, offset: Vector3?) -> (),
    Emit: (self: Context, root: Instance) -> (),
    HideAvatar: (self: Context) -> (),
    ResumeIdle: (self: Context) -> (),
    Destroy: (self: Context) -> ()
}
export type Definition = { Information: Information, Play: (context: Context) -> () }
export type Options = {
    Character: Model,
    Assets: Instance,
    Role: number?,
    Seed: number?,
    IsLocal: boolean?,
    UserId: number?,
    Participants: { number }?,
    ExtraData: ExtraData?,
    -- Preview hosts supply owned actors and UI. Definitions never branch on this.
    Preview: boolean?,
    Actors: { Model }?,
    GuiRoot: Instance?,
    GuiScale: (() -> number)?,
    RegisterAnimationModel: ((Model) -> ())?,
    StartAnimations: ((() -> ()) -> ())?,
    OnReady: (() -> ())?,
    OnError: ((string) -> ())?
}
return {}
