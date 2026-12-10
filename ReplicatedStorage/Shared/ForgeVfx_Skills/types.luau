local Promise = require("./pkg/Promise")
local ObjectCache = require("./obj/ObjectCache")
local clock = require("./mod/clock")

export type scope = { any } & {
    depth: number,
    effects: EffectsService,
    _context: { _promises: { any }, _clock: clock.Clock? }?,
    _onCancel: { () -> () }?
}

export type EmitEnv = {
    Finished: typeof(Promise.resolve()),
    Clear: (self: EmitEnv) -> (),
    -- live playback speed for every effect in the emit; 0 freezes, default 1
    SetSpeed: (self: EmitEnv, speed: number) -> (),
    GetSpeed: (self: EmitEnv) -> number
}

export type ApiCaches = {
    shared_part: ObjectCache.ObjectCache
}

export type EffectsService = {
    init: (api: Api) -> (),
    deinit: () -> (),

    emit: (depth: number, ...Instance) -> EmitEnv,
    emitNested: (part: Instance, depth: number, parentScope: scope?) -> EmitEnv,
    emitFromFolder: (folder: Folder?, targetParent: Instance, depth: number, parentScope: scope?) -> EmitEnv,
    emitOnFinish: (emitOnFinish: Folder?, targetParent: Instance, depth: number, parentScope: scope?) -> EmitEnv,

    prepareEmitFolder: (obj: Instance, folderName: string, scope: scope) -> Folder?,
    prepareEmitOnFinish: (obj: Instance, scope: scope) -> Folder?
}

export type Api = {
    setup: boolean,

    scope: { unknown },
    caches: ApiCaches,

    init: () -> (),

    emit: (...Instance) -> EmitEnv,
    adopt: (obj: Instance) -> (),
    retime: (factor: number, ...Instance) -> ()
}

return {}
