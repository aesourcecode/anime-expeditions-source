const Maid = require("@packages/Maid")
local Types = require(script.Types)

-- // Types
export type VFX = {
    Object: Instance | { [any]: any },
    Maid: Maid.Class,
    Threads: { thread? },
    Manager: VFXManager?,

    Modify: (self: VFX, data: { [any]: any }) -> VFX,
    SetLifeTime: (self: VFX, lifetime: number) -> VFX,
    Emit: (self: VFX, data: Types.EmitParams) -> VFX,
    Toggle: (self: VFX, data: Types.ToggleParams) -> VFX,
    ParentTo: (self: VFX, parent: Instance) -> VFX,

    Destroy: (self: VFX) -> ()
}

export type VFXManager = {
    Maid: Maid.Class,
    VFXList: { VFX },
    new: () -> VFXManager,
    SpawnVFX: (self: VFXManager, obj: any) -> VFX,

    DisableAll: (self: VFXManager) -> (),
    ClearAll: (self: VFXManager) -> (),
    Destroy: (self: VFXManager) -> ()
}

-- // Main tables
local VFXManager: VFXManager = {} :: any
VFXManager.__index = VFXManager

local VFX: VFX = {} :: any
VFX.__index = VFX

-- // Utils
local function deepCopy(tbl: { [any]: any }, seen: { [any]: any }?): { [any]: any }
    seen = seen or {}
    if seen[tbl] then
        return seen[tbl]
    end

    local copy: { [any]: any } = {}
    seen[tbl] = copy

    for k: any, v: any in pairs(tbl) do
        if typeof(v) == "table" then
            copy[k] = deepCopy(v, seen)
        else
            copy[k] = v
        end
    end

    return copy
end

local function clone(obj: any): any
    if typeof(obj) == "Instance" then
        return obj:Clone()
    elseif typeof(obj) == "table" then
        return deepCopy(obj)
    else
        return obj
    end
end

local function emit(obj, data)
    if obj:IsA("ParticleEmitter") then
        local delayTime: number = data.EmitDelay or (obj:GetAttribute("EmitDelay")) or 0
        local emitCount: number = data.EmitCount or (obj:GetAttribute("EmitCount")) or 1
        task.delay(delayTime, function()
            obj:Emit(emitCount)
        end)
    end
end

local function toggle(obj: Instance, data: Types.ToggleParams)
    if obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
        obj.Enabled = data.State or false
    elseif data and data.TogglePart and (obj:IsA("BasePart") or obj:IsA("Decal")) then
        local state = data.State or false
        local transparencyValue = nil

        if typeof(state) == "boolean" then
            transparencyValue = state and 0 or 1
        elseif typeof(state) == "number" then
            transparencyValue = state
        else
            transparencyValue = 1
        end

        obj.Transparency = transparencyValue
    end
end

local function destroy(obj: any)
    if typeof(obj) == "Instance" then
        obj:Destroy()
    else
        obj = nil
    end
end

-- // Manager
function VFXManager.new(): VFXManager
    local self: VFXManager = setmetatable({
        Maid = Maid.new(),
        VFXList = {}
    }, VFXManager)
    return self
end

function VFXManager:SpawnVFX(obj: any): VFX
    local manager = self
    local newVFX: VFX = setmetatable({
        Object = clone(obj),

        Maid = Maid.new(),
        Threads = {},

        Manager = manager
    }, VFX)

    table.insert(newVFX.Manager.VFXList, newVFX)
    return newVFX
end

function VFXManager:DisableAll()
    for _, vfx in self.VFXList do
        vfx:Disable()
    end
end

function VFXManager:ClearAll()
    for _, vfx in self.VFXList do
        vfx:Destroy()
    end
    table.clear(self.VFXList)
end

function VFXManager:Destroy()
    self:ClearAll()
    self.Maid:Destroy()
    table.clear(self.VFXList)
    setmetatable(self, nil)
end

-- // VFX behaviour
function VFX:GetObject(data: {})
    if self.Destroyed then
        return
    end
    data = data or {}
    local object = data.Object or self.Object
    if object ~= self.Object and not object:IsDescendantOf(self.Object) then
        warn(`Object {object} is not descendant of {self.Object}`)
        return
    end

    data.Object = nil
    return object
end

function VFX:Modify(data: { [any]: any }): VFX
    if self.Destroyed then
        return
    end
    local object = self:GetObject(data)
    if typeof(data) == "table" then
        for k, v in data do
            object[k] = v
        end
    end

    return self
end

function VFX:SetLifeTime(lifetime: number)
    if self.Destroyed then
        return
    end
    task.spawn(function()
        task.wait(lifetime)
        if self and next(self) then
            self:Destroy()
        end
    end)

    return self
end

function VFX:Emit(data: Types.EmitParams)
    if self.Destroyed then
        return
    end
    local object = self:GetObject(data)
    emit(object, data)
    for _, anyDescendant: Instance in object:GetDescendants() do
        emit(anyDescendant, data)
    end

    return self
end

function VFX:Toggle(data: Types.ToggleParams)
    if self.Destroyed then
        return
    end
    local object = self:GetObject(data)
    toggle(object, data)
    for _, anyDescendant: Instance in object:GetDescendants() do
        toggle(anyDescendant, data)
    end

    return self
end

function VFX:ParentTo(parent: Instance): VFX
    if self.Destroyed then
        return
    end
    if typeof(parent) == "Instance" then
        self.Object.Parent = parent
    end

    return self
end

function VFX:Disable()
    self:Toggle({ State = false, TogglePart = true })
    self.Destroyed = true
end

function VFX:Destroy()
    if self.Manager then
        local index = table.find(self.Manager.VFXList, self)
        if index then
            table.remove(self.Manager.VFXList, index)
        end
    end

    self.Maid:Destroy()
    self.Destroyed = true
    destroy(self.Object)
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return VFXManager
