local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local attr = require("../mod/attributes")
local types = require("../types")
local utility = require("../mod/utility")
local emitters = require("../emitters")

local enabled_effects = {}

function enabled_effects.init(scope: types.scope, shared_part_cache: any, effects_service: any)
    local enabledScopes = {}
    local ancestryConnections: { [Instance]: RBXScriptConnection } = {}

    local function removeEnabledEffect(obj: Instance)
        local effectScope = enabledScopes[obj]

        if effectScope then
            utility.cleanupScope(effectScope)
        end

        enabledScopes[obj] = nil
    end

    local function removeEnabledEffectFull(obj: Instance)
        removeEnabledEffect(obj)

        local conn = ancestryConnections[obj]

        if conn then
            conn:Disconnect()
            ancestryConnections[obj] = nil
        end
    end

    local function addEnabledEffect(obj: Instance)
        -- Find which effect type this object is
        local effectConfig = nil

        for _, config in emitters.enabled_registry do
            if config.check(obj) then
                effectConfig = config
                break
            end
        end

        if not effectConfig then
            return
        end

        local tempScope = {} :: { any }
        local effectScope = {} :: { any }

        table.insert(effectScope, tempScope)

        enabledScopes[obj] = effectScope

        if not ancestryConnections[obj] then
            ancestryConnections[obj] = obj.AncestryChanged:Connect(function()
                if obj:IsDescendantOf(workspace) or (obj.Parent and obj.Parent:HasTag("AllowEmitting")) then
                    if not enabledScopes[obj] then
                        addEnabledEffect(obj)
                    end
                else
                    removeEnabledEffect(obj)
                end
            end)
        end

        local function onEnabled(enabled: boolean?)
            if enabled == nil then
                enabled = attr.get(obj, "Enabled", true)
            end

            local canEmit = utility.isForceEmitting(obj)
                or obj:IsDescendantOf(workspace)
                or (obj.Parent and obj.Parent:HasTag("AllowEmitting"))

            if enabled and not canEmit then
                return
            end

            if enabled then
                utility.cleanupScope(tempScope)

                local last = 0

                -- set by an emit that turned this on, so the emits spawned here follow
                -- its speed
                local emitClock = attr.getState(obj, "Clock", nil)
                local cancelToken = { _promises = {}, _scopes = {}, _clock = emitClock }

                -- seconds since the last emit, scaled by the emit's speed
                local lastTick = os.clock()
                local sinceLast = math.huge

                utility.setEnabledCancelToken(obj, cancelToken)

                table.insert(
                    tempScope,
                    RunService.RenderStepped:Connect(function()
                        if emitClock then
                            local now = os.clock()

                            sinceLast += (now - lastTick) * emitClock.speed
                            lastTick = now
                        end

                        local rate = attr.get(obj, "Rate", 5)
                        local speed = attr.getState(obj, "SpeedOverride", 1)

                        if speed == 0 then
                            return
                        end

                        if emitClock then
                            if sinceLast * speed <= 1 / rate then
                                return
                            end

                            sinceLast = 0
                        elseif os.clock() - last <= (1 / rate) / speed then
                            return
                        end

                        last = os.clock()

                        local emitScope = {}
                        emitScope.depth = 0
                        emitScope.effects = effects_service
                        emitScope._context = cancelToken

                        table.insert(cancelToken._scopes, emitScope)

                        effectConfig.emit(obj, emitScope, shared_part_cache)

                        local idx = table.find(cancelToken._scopes, emitScope)
                        if idx then
                            table.remove(cancelToken._scopes, idx)
                        end

                        utility.cleanupScope(emitScope)
                    end)
                )
            else
                utility.cleanupScope(tempScope)
            end
        end

        table.insert(effectScope, attr.hook(obj, "Enabled", onEnabled))

        onEnabled()
    end

    for _, obj in CollectionService:GetTagged(utility.ENABLED_VFX_TAG) do
        addEnabledEffect(obj)
    end

    CollectionService:GetInstanceAddedSignal(utility.ENABLED_VFX_TAG):Connect(addEnabledEffect)
    CollectionService:GetInstanceRemovedSignal(utility.ENABLED_VFX_TAG):Connect(removeEnabledEffectFull)

    table.insert(scope, function()
        for obj, effectScope in enabledScopes do
            utility.cleanupScope(effectScope)
        end

        for obj, conn in ancestryConnections do
            conn:Disconnect()
        end

        table.clear(ancestryConnections)
    end)
end

return enabled_effects
