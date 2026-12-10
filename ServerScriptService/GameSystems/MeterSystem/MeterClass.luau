local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Colors = require(ReplicatedStorage.FusionPackage.Colors)
local Maid = require("@packages/Maid")
local ReplicaServer = require("@game/ServerStorage/Modules/ReplicaServerBindings")
local Signal = require("@packages/Signal")
local TableUtils = require(ReplicatedStorage.Shared.Utils.Table)
local classToken = ReplicaServer.Token("MeterData")

export type Parameters = {
    Value: number?,
    MaxValue: number,
    MinValue: number?,
    DisplayName: string?,
    Formatting: ("Format" | "Convert")?,
    Suffix: string?,
    Hidden: boolean?,

    -- Styling
    FillColor: (keyof<typeof(Colors)> | Color3)?,
    FillGradient: (keyof<typeof(Colors.Gradients)> | ColorSequence)?,
    NegativeFillGradient: (keyof<typeof(Colors.Gradients)> | ColorSequence)?,
    Theme: string?,
    TooltipTitle: string?,
    TooltipDescription: string?
}
local DefaultParameters = {
    Value = 0
}

local Meter = {}
Meter.__index = Meter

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
    Meter
))

function Meter.new(params: Parameters): Class
    local params = TableUtils.Merge(DefaultParameters, params)
    local self = setmetatable({
        Replica = ReplicaServer.New({
            Token = classToken,
            Data = params
        }),

        Changed = Signal.new(),
        Increased = Signal.new(),
        Decreased = Signal.new(),
        Maxed = Signal.new(),
        Emptied = Signal.new(),
        Maid = Maid.new()
    }, Meter)

    self.Maid:GiveTask(self.Changed)
    self.Maid:GiveTask(self.Increased)
    self.Maid:GiveTask(self.Decreased)
    self.Maid:GiveTask(self.Maxed)
    self.Maid:GiveTask(self.Emptied)

    return self
end

-- Returns the Meter's current value
function Meter.GetValue(self: Class): number
    return self.Replica.Data.Value or 0
end

-- Returns the Meter's maximum value
function Meter.GetMaxValue(self: Class): number
    return self.Replica.Data.MaxValue
end

-- Returns the Meter's fill progress [0, 1]
function Meter.GetProgress(self: Class): number
    return self:GetValue() / self:GetMaxValue()
end

-- Returns whether or not the Meter is visible to Players.
function Meter.IsVisible(self: Class): boolean
    return not self.Replica.Data.Hidden
end

function Meter.IsMaxed(self: Class): boolean
    return self:GetValue() >= self:GetMaxValue()
end

-- Adds the specified amount to the Meter's current value, clamped to the Meter's maximum
-- value
function Meter.Add(self: Class, Value: number)
    local oldValue = self:GetValue()
    local maxValue = self:GetMaxValue()
    local newValue = math.clamp(oldValue + Value, self.Replica.Data.MinValue or 0, maxValue)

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

        if newValue <= 0 then
            self.Emptied:Fire()
        end
    end
end

-- Removes the specified amount from the Meter's current value, clamped to 0
function Meter.Remove(self: Class, Value: number)
    return self:Add(-Value)
end

-- Sets the Meter's current value to 0
function Meter.Empty(self: Class, ignoreSignal: boolean?)
    self:Set(0)

    if ignoreSignal then
        return
    end
    self.Emptied:Fire()
end

-- Toggles the Meter's UI visibility.
function Meter.ToggleVisibility(self: Class, isVisible: boolean?)
    if isVisible == nil then
        isVisible = not self:IsVisible()
    end

    if isVisible then
        self:Hide()
    else
        self:Show()
    end
end

-- Enables the Meter's UI visibility.
function Meter.Show(self: Class)
    self.Replica:Set({ "Hidden" }, nil)
end

-- Disables the Meter's UI visibility.
function Meter.Hide(self: Class)
    self.Replica:Set({ "Hidden" }, true)
end

-- Sets the Meter's current value, bypassing the Meter's maximum value.
function Meter.Set(self: Class, value: number)
    self.Replica:Set({ "Value" }, value)
end

-- Sets the Meter's maximum value. The meter cannot exceed this value when Adding or
-- Removing.
function Meter.SetMax(self: Class, maxValue: number)
    self.Replica:Set({ "MaxValue" }, maxValue)
end

-- Sets the Meter's display name, shown on the Meter UI.
function Meter.SetDisplayName(self: Class, name: number)
    self.Replica:Set({ "DisplayName" }, name)
end

-- Sets the Meter's value suffix.
function Meter.SetSuffix(self: Class, suffix: string)
    self.Replica:Set({ "Suffix" }, suffix)
end

-- Sets the Meter's value formatting type. Format: 1100 -> 1,100 Convert: 1100 -> 1.1k
function Meter.SetFormatting(self: Class, formatting: "Format" | "Convert")
    self.Replica:Set({ "Formatting" }, formatting)
end

-- Sets the Meter's fill color. If a string is provided, it will use FusionPackage's
-- respective color.
function Meter.SetFillColor(self: Class, color: string | Color3)
    self.Replica:Set({ "FillColor" }, color)
end

-- Sets the Meter's fill gradient. If a string is provided, it will use FusionPackage's
-- respective gradient.
function Meter.SetFillGradient(self: Class, gradient: string | ColorSequence)
    self.Replica:Set({ "FillGradient" }, gradient)
end

-- Sets the Meter's tooltip title, shown to users when they hover over the Meter UI.
function Meter.SetTooltipTitle(self: Class, text: string)
    self.Replica:Set({ "TooltipTitle" }, text)
end

-- Sets the Meter's tooltip description, shown to users when they hover over the Meter UI.
function Meter.SetTooltipDescription(self: Class, text: string)
    self.Replica:Set({ "TooltipDescription" }, text)
end

function Meter.Destroy(self: Class)
    self.Maid:Destroy()
    self.Replica:Destroy()
    setmetatable(self :: any, nil)
    table.clear(self :: any)
    table.freeze(self)
end

return Meter
