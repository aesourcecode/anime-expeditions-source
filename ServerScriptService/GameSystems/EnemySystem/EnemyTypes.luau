export type HitboxParams = { Radius: number }

export type PossibleDebuffs = "Speed" | "Damage"

export type Debuff = {
    Name: string,
    Value: number,
    Duration: number?
}

export type EnemyInfo = {
    Name: string?,
    ModelName: string?,
    GameID: string?,
    MapID: string?,

    Untargetable: boolean?,
    SpawnEffect: string?,
    Health: number?,
    MaxHealth: number?,
    Shield: number?,
    Class: string?,
    Speed: number?,
    Type: string?,
    Modifiers: { string }?,

    Wave: number?,
    PathIndex: number?,
    PathProgress: number?,
    WaypointIndex: number?,
    ForcedCFrame: CFrame?,
    TimeManager: any,

    GameClass: any,
    MapClass: any
}

export type Class = {
    Replica: any,
    GameClass: any,
    MapClass: any,
    TimeManager: any,

    Alive: boolean,
    Wave: number,
    PathProgress: number,
    LastServerUpdate: number,
    LastClientUpdate: number,

    SpawnInfo: EnemyInfo?,
    Debuffs: { Debuff },
    TakenDamage: {},
    StatusEffects: {},
    Cooldowns: { [any]: true },
    DelayedTasks: {},
    PredictedDamage: {},

    Damaged: any,
    Finished: any,
    Died: any,
    Destroyed: any,
    ModifiersSuppressedChanged: any,
    Maid: any,

    -- Core
    GetGameID: (self: Class) -> string?,
    GetMapID: (self: Class) -> string?,
    GetSpawnInfo: (self: Class) -> EnemyInfo,
    GetType: (self: Class) -> string,
    GetName: (self: Class) -> string,
    GetId: (self: Class) -> string,
    IsBoss: (self: Class) -> boolean,

    -- Lifecycle
    Finish: (self: Class) -> (),
    Die: (self: Class, damageInfo: any?) -> (),
    Destroy: (self: Class) -> (),

    -- Combat
    TakeDamage: (self: Class, damage: number, damageInfo: any?) -> any,
    GetCalculatedDamage: (self: Class, rawDamage: number, damageInfo: any) -> number,

    -- Modifiers & Tags
    HasModifier: (self: Class, modifier: string, isAlive: boolean?) -> boolean,
    AddModifiers: (self: Class, modifiers: { string }) -> (),
    RemoveModifiers: (self: Class, modifiers: { string }) -> (),
    GetActiveModifiers: (self: Class, isDead: boolean?) -> { string },
    SuppressModifiers: (self: Class) -> () -> (),
    AreModifiersSuppressed: (self: Class) -> boolean,
    HasTag: (self: Class, tag: string) -> boolean,
    AddTags: (self: Class, tags: { string }) -> (),
    RemoveTags: (self: Class, tags: { string }) -> (),

    -- Status / Debuffs
    AddDebuff: (self: Class, debuffName: any, value: number, duration: number?) -> () -> nil,
    GetDebuffMultiplier: (self: Class, debuffName: any) -> number,
    AddStatusEffect: (self: Class, statusEffect: any) -> (),
    RemoveStatusEffect: (self: Class, statusEffect: any) -> (),
    HasStatusEffect: (self: Class, effectName: string) -> boolean,

    -- Movement
    StartMovement: (self: Class) -> (),
    UpdateSpeed: (self: Class) -> (),
    SetSpeed: (self: Class, speed: number) -> (),
    GetCalculatedSpeed: (self: Class) -> number,
    GetCFrame: (self: Class) -> CFrame,
    Unfreeze: (self: Class) -> (),

    -- Hooks
    HookCallbacks: (self: Class) -> (),
    HookTagFunctions: (self: Class) -> ()
}

export type Callback = (enemy: Class) -> ()
export type CallbackList = { Callback }

return {}
