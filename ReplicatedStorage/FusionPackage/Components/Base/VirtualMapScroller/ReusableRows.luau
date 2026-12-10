--!optimize 2

-- Private to VirtualMapScroller. A visible slot owns its disposable host; this manager
-- owns the longer-lived view scopes independently of those slots.
local Package = script:FindFirstAncestor("FusionPackage")
local Fusion = require("@packages/Fusion")
local RenderContext = require(Package.Utils.RenderContext)
local peek = Fusion.peek

local ReusableRows = {}
ReusableRows.__index = ReusableRows

local function capacityOf(definition)
    local capacity = definition.MaxIdleViews
    if capacity == nil then
        return 1
    end
    assert(
        type(capacity) == "number" and capacity >= 0 and capacity % 1 == 0,
        "VirtualMapScroller.MaxIdleViews must be a non-negative integer"
    )
    return capacity
end

local function disconnectLease(lease)
    if not lease then
        return
    end
    for _, connection in lease.connections do
        connection:Disconnect()
    end
    table.clear(lease.connections)
end

local function detachView(entry)
    local view = entry.view
    if view and view.Parent ~= nil then
        view.Parent = nil
    end
end

local function disposeEntry(entry)
    if not entry.alive then
        return
    end
    entry.alive = false
    entry.pool.entries[entry] = nil
    disconnectLease(entry.lease)
    entry.lease = nil
    if entry.localActive then
        entry.localActive:set(false)
    end
    detachView(entry)
    Fusion.doCleanup(entry.scope)
    entry.view = nil
end

local function trim(pool)
    while #pool.idle > pool.capacity do
        disposeEntry(table.remove(pool.idle, 1))
    end
end

local function disposePool(pool)
    if not pool.alive then
        return
    end
    pool.alive = false
    for entry in pool.entries do
        disposeEntry(entry)
    end
    table.clear(pool.idle)
end

function ReusableRows.new(ownerScope)
    local self = setmetatable({
        ownerScope = ownerScope,
        parentContext = RenderContext.get(ownerScope),
        alive = true,
        disabled = false,
        pools = {}
    }, ReusableRows)
    -- Fallback for an error while constructing the scroller. VMS also registers this
    -- idempotent manager after its ScrollingFrame so normal reverse cleanup detaches the
    -- views before destroying any ancestor Instances.
    table.insert(ownerScope, self)
    return self
end

function ReusableRows:clear()
    for definition, pool in self.pools do
        self.pools[definition] = nil
        disposePool(pool)
    end
end

function ReusableRows:destroy()
    if not self.alive then
        return
    end
    self.alive = false
    self:clear()
end

function ReusableRows:setDisabled(disabled)
    if not self.alive then
        return
    end
    self.disabled = disabled
    if disabled then
        self:clear()
    end
end

-- Map keys can change while a definition remains valid. Pool by the exact definition and
-- constructor identities, not by a row type/name or map key. This also catches an
-- in-place constructor edit followed by ItemMap:set(...).
function ReusableRows:reconcile(itemMap)
    if not self.alive then
        return
    end
    if next(self.pools) == nil then
        return
    end
    local present = {}
    for _, definition in itemMap do
        if type(definition) == "table" and type(definition.RenderReusable) == "function" then
            present[definition] = definition.RenderReusable
        end
    end
    for definition, pool in self.pools do
        if present[definition] ~= pool.constructor then
            self.pools[definition] = nil
            disposePool(pool)
        else
            pool.capacity = capacityOf(definition)
            trim(pool)
        end
    end
end

function ReusableRows:checkout(callerScope, definition, constructor, itemIndex)
    assert(self.alive and not self.disabled, "Cannot acquire a disabled reusable row")
    assert(type(constructor) == "function", "RenderReusable must be a function")
    local pool = self.pools[definition]
    if pool and pool.constructor ~= constructor then
        self.pools[definition] = nil
        disposePool(pool)
        pool = nil
    end
    if not pool then
        pool = {
            constructor = constructor,
            capacity = capacityOf(definition),
            alive = true,
            entries = {},
            idle = {}
        }
        self.pools[definition] = pool
    else
        pool.capacity = capacityOf(definition)
        trim(pool)
    end

    local entry = table.remove(pool.idle)
    local isNew = entry == nil
    if isNew then
        -- Do not insert this scope into callerScope. Only this manager owns it.
        entry = {
            scope = Fusion.deriveScope(self.ownerScope),
            pool = pool,
            alive = true,
            lease = nil
        }
        pool.entries[entry] = true
    end

    local host
    local release
    local ok, err = pcall(function()
        if isNew then
            local viewScope = entry.scope
            entry.index = viewScope:Value(itemIndex)
            entry.localActive = viewScope:Value(false)
            local active = entry.localActive
            local parentContext = self.parentContext
            if parentContext then
                active = viewScope:Computed(function(use)
                    return use(entry.localActive) and use(parentContext.Active)
                end)
            end
            entry.context = {
                Active = active,
                Generation = viewScope:Value(1)
            }
            RenderContext.attach(viewScope, entry.context)
            local view = constructor(viewScope, entry.index, entry.context)
            assert(
                typeof(view) == "Instance" and view:IsA("GuiObject"),
                "RenderReusable must return a GuiObject owned by its supplied scope"
            )
            entry.view = view
        else
            -- Rebinding happens while inactive. Invalidate work from the previous
            -- assignment before any data-driven changes can start new work.
            entry.localActive:set(false)
            entry.context.Generation:set(peek(entry.context.Generation) + 1)
            entry.index:set(itemIndex)
        end

        local view = entry.view
        -- A full-parent-sized host preserves the original coordinate space for the view's
        -- scale/offset Size and AnchorPoint. Only Position is owned by VMS, just as it is
        -- for non-reusable rows.
        host = callerScope:New "Frame" {
            Name = "ReusableRowHost",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = false,
            Active = false,
            Selectable = false,
            ZIndex = view.ZIndex
        }
        local lease = { host = host, connections = {}, released = false }
        entry.lease = lease

        release = function()
            if lease.released then
                return
            end
            lease.released = true
            disconnectLease(lease)
            -- Old caller scopes can finish cleanup after map invalidation or owner
            -- teardown. They must never touch a newly leased/destroyed view.
            if not entry.alive or entry.lease ~= lease then
                return
            end
            entry.lease = nil
            entry.localActive:set(false)
            detachView(entry)
            if self.alive and pool.alive and not self.disabled then
                table.insert(pool.idle, entry)
                trim(pool)
            else
                disposeEntry(entry)
            end
        end
        -- Covers a later checkout error. VMS MUST register release once more AFTER
        -- Hydrate(host), which adds another host destruction task.
        table.insert(callerScope, release)

        local function currentLease()
            return self.alive and pool.alive and entry.alive and not lease.released and entry.lease == lease
        end
        local function updateActive()
            if currentLease() then
                entry.localActive:set(not self.disabled and host.Parent ~= nil and view.Parent == host)
            end
        end
        table.insert(lease.connections, host:GetPropertyChangedSignal("Parent"):Connect(updateActive))
        table.insert(
            lease.connections,
            view:GetPropertyChangedSignal("ZIndex"):Connect(function()
                if currentLease() then
                    host.ZIndex = view.ZIndex
                end
            end)
        )
        -- Manual parenting is intentional: Fusion.Children must track only the host,
        -- never the reusable view, whose lifetime belongs to this manager.
        view.Position = UDim2.new()
        view.Parent = host
        updateActive()
    end)
    if not ok then
        disposeEntry(entry)
        if host then
            host:Destroy()
        end
        error(err, 0)
    end
    return host, release
end

return ReusableRows
