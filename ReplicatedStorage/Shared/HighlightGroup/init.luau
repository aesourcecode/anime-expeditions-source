local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

type Self = {
    Instances: { [Instance]: true },
    Highlights: { [Highlight]: true },

    Enabled: boolean,
    Parameters: Parameters,
    Maid: Maid.Class,

    InstanceAdded: Signal.Signal<Instance?>,
    InstanceRemoved: Signal.Signal<Instance?>
}
type Parameters = {
    FillColor: Color3?,
    FillTransparency: number?,
    OutlineColor: Color3?,
    OutlineTransparency: number?,
    DepthMode: Enum.HighlightDepthMode?
}

local HighlightGroup = {}
HighlightGroup.__index = HighlightGroup
export type Class = typeof(setmetatable({} :: Self, HighlightGroup))

function HighlightGroup.new(id: string, params: Parameters?): Class
    local params: Parameters = params or {}
    local container = Instance.new("Folder")
    container.Name = `HighlightGroup_{id}`
    container:AddTag(`HighlightGroup_{id}`)
    container:AddTag("HighlightGroup")
    container.Parent = workspace

    local self = setmetatable({
        Enabled = true,
        Instances = {},
        Highlights = {},
        Parameters = params or {},
        InstanceAdded = Signal.new(),
        InstanceRemoved = Signal.new(),

        _createCallbacks = {},
        _pool = {},
        _highlightByInstance = {},
        _container = container,
        Maid = Maid.new()
    }, HighlightGroup)

    return self
end

function HighlightGroup.SetOutlineColor(self: Class, color: Color3)
    self.Parameters.OutlineColor = color

    for highlight in self.Highlights do
        highlight.OutlineColor = color
    end
end

function HighlightGroup.SetFillColor(self: Class, color: Color3)
    self.Parameters.FillColor = color

    for highlight in self.Highlights do
        highlight.FillColor = color
    end
end

function HighlightGroup.SetColor(self: Class, color: Color3)
    self:SetOutlineColor(color)
    self:SetFillColor(color)
end

function HighlightGroup.OnHighlightCreated(
    self: Class,
    callback: (highlight: Highlight, maid: Maid.Class) -> nil
): () -> nil
    table.insert(self._createCallbacks, callback)

    return function()
        local index = table.find(self._createCallbacks, callback)
        if index then
            table.remove(self._createCallbacks, index)
        end
    end
end

function HighlightGroup.Enable(self: Class)
    self.Enabled = true

    for highlight in self.Highlights do
        highlight.Enabled = true
    end
end

function HighlightGroup.Disable(self: Class)
    self.Enabled = false

    for highlight in self.Highlights do
        highlight.Enabled = false
    end
end

function HighlightGroup.AddInstance(self: Class, instance: Instance)
    if self.Instances[instance] then
        return
    end

    local maid = Maid.new()
    self.Maid[instance] = maid
    self.Instances[instance] = true

    local highlight = table.remove(self._pool)
    if not highlight then
        highlight = Instance.new("Highlight")
        highlight.Parent = self._container
    end

    self.Highlights[highlight] = true
    self._highlightByInstance[instance] = highlight

    maid:GiveTask(function()
        self.Highlights[highlight] = nil
        self._highlightByInstance[instance] = nil

        -- Disabled while pooled so parked highlights don't occupy slots of the engine's
        -- simultaneous-Highlight render budget.
        highlight.Enabled = false
        highlight.Adornee = nil
        table.insert(self._pool, highlight)
    end)

    -- Re-applying parameters on every acquire also resets properties mutated by
    -- OnHighlightCreated effects (e.g. looping transparency tweens).
    for property, value in self.Parameters do
        highlight[property] = value
    end

    highlight.Enabled = self.Enabled
    highlight.Adornee = instance

    for _, callback in self._createCallbacks do
        task.spawn(callback, highlight, maid)
    end

    return function()
        self:RemoveInstance(instance)
    end
end

function HighlightGroup.AddInstances(self: Class, instances: { Instance })
    for _, instance in instances do
        self:AddInstance(instance)
    end

    return function()
        for _, instance in instances do
            self:RemoveInstance(instance)
        end
    end
end

function HighlightGroup.SetInstance(self: Class, instance: Instance)
    self:AddInstance(instance)

    for otherInstance in self.Instances do
        if otherInstance ~= instance then
            self:RemoveInstance(otherInstance)
        end
    end

    return function()
        self:RemoveInstance(instance)
    end
end

function HighlightGroup.RemoveInstance(self: Class, instance: Instance)
    if self.Instances[instance] then
        self.Instances[instance] = nil
        self.Maid[instance] = nil
        self.InstanceRemoved:Fire(instance)
    end
end

function HighlightGroup.RemoveAllInstances(self: Class)
    for instance in self.Instances do
        self:RemoveInstance(instance)
    end
end

function HighlightGroup.Destroy(self: Class)
    self:RemoveAllInstances()
    self.Maid:Destroy()

    self._container:Destroy()
    table.clear(self._pool)

    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

return HighlightGroup
