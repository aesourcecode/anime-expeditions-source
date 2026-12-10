local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local Maid = require("@packages/Maid")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local classToken = ReplicaServer.Token("CounterData")

export type Parameters = {
    Value: number?,
    MaxValue: number,
    DisplayName: string?,
    Formatting: ("Format" | "Convert")?,
    Suffix: string?,
    Hidden: boolean?,
    Paused: boolean?,

    -- Styling
    FillColor: (keyof<typeof(Colors)> | Color3)?,
    FillGradient: (keyof<typeof(Colors.Gradients)> | ColorSequence)?,
    TooltipTitle: string?,
    TooltipDescription: string?
}
local defaultParameters = {
    Value = 0
}

local Counter = {}
Counter.__index = Counter

export type Class = typeof(setmetatable(
    {} :: {
        Replica: ReplicaServer.Replica,

        Changed: Signal.Signal<number>,
        Increased: Signal.Signal<number>,
        Decreased: Signal.Signal<number>,
        Maxed: Signal.Signal<>,
        Emptied: Signal.Signal<>,
        Maid: Maid.Class
    },
    Counter
))

function Counter.new(params: Parameters): Class
    local params = TableUtils.Merge(defaultParameters, params)
    local self = setmetatable({
        Replica = ReplicaServer.New({
            Milestones = params.Milestones or {},
            Token = classToken,
            Data = params
        }),

        Changed = Signal.new(),
        Increased = Signal.new(),
        Decreased = Signal.new(),

        Maxed = Signal.new(),
        Emptied = Signal.new(),
        Maid = Maid.new()
    }, Counter)

    self.Maid:GiveTask(self.Changed)
    self.Maid:GiveTask(self.Increased)
    self.Maid:GiveTask(self.Decreased)
    self.Maid:GiveTask(self.Maxed)
    self.Maid:GiveTask(self.Emptied)

    return self
end

-- Returns the Counter's current value
function Counter.GetValue(self: Class): number
    return self.Replica.Data.Value or 0
end

function Counter.IsMaxed(self: Class): boolean
    return self:GetValue() >= self:GetMaxValue()
end

-- Returns the Counter's maximum value
function Counter.GetMaxValue(self: Class): number
    return self.Replica.Data.MaxValue
end

-- Returns the Counter's fill progress [0, 1]
function Counter.GetProgress(self: Class): number
    return self:GetValue() / self:GetMaxValue()
end

-- Returns whether or not the Counter is visible to Players.
function Counter.IsVisible(self: Class): boolean
    return not self.Replica.Data.Hidden
end

function Counter.IsPaused(self: Class): boolean
    return self.Replica.Data.Paused ~= nil
end

-- Adds the specified amount to the Counter's current value, clamped to the Counter's
-- maximum value
function Counter.Add(self: Class, Value: number)
    if self:IsPaused() then
        return
    end

    local oldValue = self:GetValue()
    local maxValue = self:GetMaxValue()
    local newValue = math.clamp(oldValue + Value, 0, maxValue)

    self.Replica:Set({ "Value" }, newValue)

    if oldValue ~= newValue then
        self.Changed:Fire(newValue)

        local difference = newValue - oldValue
        if difference > 0 then
            self.Increased:Fire(difference)
        else
            self.Decreased:Fire(difference)
        end

        if newValue >= maxValue then
            self.Maxed:Fire()
        end
        if newValue == 0 then
            self.Emptied:Fire()
        end
    end
end

-- Removes the specified amount from the Counter's current value, clamped to 0
function Counter.Remove(self: Class, Value: number)
    return self:Add(-Value)
end

-- Sets the Counter's current value to 0
function Counter.Empty(self: Class, ignoreSignal: boolean?)
    self:Set(0)

    if ignoreSignal then
        return
    end
    self.Emptied:Fire()
end

function Counter.Fill(self: Class)
    self:Set(self:GetMaxValue())
end

-- Toggles the Counter's UI visibility.
function Counter.ToggleVisibility(self: Class, isVisible: boolean?)
    if isVisible == nil then
        isVisible = not self:IsVisible()
    end

    if isVisible then
        self:Hide()
    else
        self:Show()
    end
end

-- Enables the Counter's UI visibility.
function Counter.Show(self: Class)
    self.Replica:Set({ "Hidden" }, nil)
end

function Counter.Pause(self: Class)
    self.Replica:Set({ "Paused" }, true)
end

function Counter.Resume(self: Class)
    self.Replica:Set({ "Paused" }, nil)
end

-- Disables the Counter's UI visibility.
function Counter.Hide(self: Class)
    self.Replica:Set({ "Hidden" }, true)
end

-- Sets the Counter's current value, bypassing the Counter's maximum value.
function Counter.Set(self: Class, value: number)
    self.Replica:Set({ "Value" }, value)
end

-- Sets the Counter's maximum value. The counter cannot exceed this value when Adding or
-- Removing.
function Counter.SetMax(self: Class, maxValue: number)
    self.Replica:Set({ "MaxValue" }, maxValue)
end

-- Sets the Counter's display name, shown on the Counter UI.
function Counter.SetDisplayName(self: Class, name: number)
    self.Replica:Set({ "DisplayName" }, name)
end

-- Sets the Counter's value suffix.
function Counter.SetSuffix(self: Class, suffix: string)
    self.Replica:Set({ "Suffix" }, suffix)
end

-- Sets the Counter's value formatting type. Format: 1100 -> 1,100 Convert: 1100 -> 1.1k
function Counter.SetFormatting(self: Class, formatting: "Format" | "Convert")
    self.Replica:Set({ "Formatting" }, formatting)
end

-- Sets the Counter's fill color. If a string is provided, it will use FusionPackage's
-- respective color.
function Counter.SetFillColor(self: Class, color: string | Color3)
    self.Replica:Set({ "FillColor" }, color)
end

-- Sets the Counter's fill gradient. If a string is provided, it will use FusionPackage's
-- respective gradient.
function Counter.SetFillGradient(self: Class, gradient: string | ColorSequence)
    self.Replica:Set({ "FillGradient" }, gradient)
end

-- Sets the Counter's tooltip title, shown to users when they hover over the Counter UI.
function Counter.SetTooltipTitle(self: Class, text: string)
    self.Replica:Set({ "TooltipTitle" }, text)
end

-- Sets the Counter's tooltip description, shown to users when they hover over the Counter
-- UI.
function Counter.SetTooltipDescription(self: Class, text: string)
    self.Replica:Set({ "TooltipDescription" }, text)
end

function Counter.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
    table.freeze(self)
end

return Counter
