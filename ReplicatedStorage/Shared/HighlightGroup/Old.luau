local Maid = require("@packages/Maid")
local Signal = require("@packages/Signal")

local activeObjects = {}
local originalParents = {}
local groupStacks = {}

type Self = {
    Directory: Model,
    Highlight: Highlight?,
    Humanoid: Humanoid?,
    Instances: { [Instance]: true },
    TransparentInstances: { [Instance]: true },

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
    local self = setmetatable({
        Directory = nil,
        Highlight = nil,
        Enabled = true,
        Instances = {},
        TransparentInstances = {},
        Parameters = params or {},
        InstanceAdded = Signal.new(),
        InstanceRemoved = Signal.new(),

        _createCallbacks = {},
        Maid = Maid.new()
    }, HighlightGroup)

    local directory = Instance.new("Model")
    directory.Name = `HighlightGroup_{id}`
    directory.Parent = workspace

    directory:AddTag(`HighlightGroup_{id}`)
    directory:AddTag(`HighlightGroup`)

    self.Directory = directory
    -- Directory is manually deleted in HighlightGroup:Destroy() after all instances are
    -- safely removed from group

    activeObjects[id] = self

    return self
end

local function addToStack(instance: Instance, originalParent: Instance, group: Class)
    local groupStack = groupStacks[instance]
    if not groupStacks[instance] then
        groupStack = {}
        groupStacks[instance] = groupStack
        originalParents[instance] = originalParent
    end

    table.insert(groupStack, group)
end

local function removeFromStack(instance: Instance, group: Class)
    local groupStack = groupStacks[instance] or {}
    local stackIndex = table.find(groupStack, group)
    if stackIndex then
        table.remove(groupStack, stackIndex)

        if not next(groupStack) then
            local originalParent = originalParents[instance]
            if instance.Parent then
                instance.Parent = originalParent
            end
            groupStacks[instance] = nil
            originalParents[instance] = nil
        elseif instance.Parent == group.Directory then
            local nextGroup: Class = groupStack[#groupStack]
            instance.Parent = nextGroup.Directory
        end
    end
end

function HighlightGroup.SetOutlineColor(self: Class, color: Color3)
    self.Parameters.OutlineColor = color

    if self.Highlight then
        self.Highlight.OutlineColor = color
    end
end

function HighlightGroup.SetFillColor(self: Class, color: Color3)
    self.Parameters.FillColor = color

    if self.Highlight then
        self.Highlight.FillColor = color
    end
end

function HighlightGroup.SetColor(self: Class, color: Color3)
    self:SetOutlineColor(color)
    self:SetFillColor(color)
end

function HighlightGroup.CreateHighlight(self: Class)
    local maid = Maid.new()
    self.Maid.Highlight = maid

    local highlight = Instance.new("Highlight")
    maid:GiveTask(highlight)
    self.Highlight = highlight

    for property, value in self.Parameters do
        highlight[property] = value
    end

    highlight.Adornee = self.Directory
    highlight.Parent = workspace

    for _, callback in self._createCallbacks do
        task.spawn(callback, highlight, maid)
    end
end

function HighlightGroup.DestroyHighlight(self: Class)
    self.Maid.Highlight = nil
    self.Highlight = nil
end

function HighlightGroup.CreateHumanoid(self: Class)
    local humanoid = Instance.new("Humanoid")
    self.Maid.Highlight = humanoid
    self.Humanoid = humanoid

    humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
    humanoid.NameDisplayDistance = 0
    humanoid.Parent = self.Directory
end

function HighlightGroup.DestroyHumanoid(self: Class)
    self.Maid.Humanoid = nil
    self.Humanoid = nil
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

    if not self.Highlight then
        self:CreateHighlight()
    end
end

function HighlightGroup.Disable(self: Class)
    self.Enabled = false

    if self.Highlight then
        self:DestroyHighlight()
    end
end

function HighlightGroup.AddInstance(self: Class, instance: Instance)
    if self.Instances[instance] then
        return
    end

    local originalParent = instance.Parent

    instance.Parent = self.Directory
    self.Instances[instance] = true
    addToStack(instance, originalParent, self)
    self.InstanceAdded:Fire(instance)

    self.Maid[instance] = instance.Destroying:Once(function()
        self:RemoveInstance(instance, true)
    end)

    if self.Enabled and not self.Highlight then
        self:CreateHighlight()
    end
    if instance:IsA("BasePart") and instance.Transparency > 0 then
        self.TransparentInstances[instance] = true
    end
    if next(self.TransparentInstances) and not self.Humanoid then
        self:CreateHumanoid()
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
        self.TransparentInstances[instance] = nil
        self.Maid[instance] = nil
        removeFromStack(instance, self)
        self.InstanceRemoved:Fire(instance)
    end

    if not next(self.Instances) and self.Highlight then
        self:DestroyHighlight()
    end
    if not next(self.TransparentInstances) and self.Humanoid then
        self:DestroyHumanoid()
    end
end

function HighlightGroup.RemoveAllInstances(self: Class)
    for instance in self.Instances do
        self:RemoveInstance(instance)
    end
end

function HighlightGroup.Destroy(self: Class)
    self:RemoveAllInstances()
    self.Directory:Destroy()
    self.Maid:Destroy()
    activeObjects[self.Player] = nil

    setmetatable(self :: any, nil)
    table.clear(self :: any)
end

function HighlightGroup.Get(id: string, params: Parameters?): Class
    return activeObjects[id] or HighlightGroup.new(id, params)
end

return HighlightGroup
