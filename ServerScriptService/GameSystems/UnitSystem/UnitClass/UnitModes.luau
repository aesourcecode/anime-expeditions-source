-- Options a unit's owner picks between from the unit view (e.g. Alucard's guns). Each
-- mode lives in the unit replica's Modes table, which the unit view draws as buttons
-- above the panel. The picked option is kept on the unit, so a passive re-adding its mode
-- (passives disabled then enabled) keeps the choice

local Signal = require("@packages/Signal")

local UnitModes = {}
UnitModes.__index = UnitModes

export type Option = {
    Name: string,
    DisplayName: string,
    Description: string?, -- tooltip text
    Image: string?, -- button icon, shown next to the DisplayName
    Gradient: string? -- Colors.Gradients name for the button and tooltip
}

export type Parameters = {
    Options: { Option },
    Default: string,
    Cooldown: number?, -- seconds between switches
    Subtitle: string?, -- tooltip subtitle
    Theme: string? -- GameUnitView.GameModes.Themes module that draws the options (Default when unset)
}

export type Class = typeof(setmetatable(
    {} :: {
        Unit: any,
        Name: string,
        Parameters: Parameters,
        LastSwitchTime: number,
        Changed: Signal.Signal<string, string>
    },
    UnitModes
))

-- [unit] = { [modeName]: optionName }
local selectionsByUnit = setmetatable({}, { __mode = "k" })

local function findOption(params: Parameters, optionName: string): Option?
    for _, option in params.Options do
        if option.Name == optionName then
            return option
        end
    end
    return nil
end

function UnitModes.new(unit, modeName: string, params: Parameters): Class
    local selections = selectionsByUnit[unit]
    if not selections then
        selections = {}
        selectionsByUnit[unit] = selections
    end

    local selected = selections[modeName]
    if not selected or not findOption(params, selected) then
        selected = params.Default
        selections[modeName] = selected
    end

    local self = setmetatable({
        Unit = unit,
        Name = modeName,
        Parameters = params,
        LastSwitchTime = -math.huge,
        Changed = Signal.new()
    }, UnitModes)

    local options = {}
    for index, option in params.Options do
        options[index] = table.clone(option)
    end
    unit.Replica:Set({ "Modes", modeName }, {
        Selected = selected,
        Options = options,
        Subtitle = params.Subtitle or "Unit Mechanic",
        Theme = params.Theme
    })

    return self
end

function UnitModes.Get(self: Class): string
    return selectionsByUnit[self.Unit][self.Name]
end

function UnitModes.GetCooldownLeft(self: Class): number
    local cooldown = self.Parameters.Cooldown or 0
    return math.max(self.LastSwitchTime + cooldown - self.Unit.MatchTimeManager.Time, 0)
end

-- Returns whether the mode changed, and why not
function UnitModes.Set(self: Class, optionName: string, ignoreCooldown: boolean?): (boolean, string?)
    if not findOption(self.Parameters, optionName) then
        return false, "Invalid option"
    end

    local previous = self:Get()
    if previous == optionName then
        return false
    end
    if not ignoreCooldown and self:GetCooldownLeft() > 0 then
        return false, "Switching too fast!"
    end

    self.LastSwitchTime = self.Unit.MatchTimeManager.Time
    selectionsByUnit[self.Unit][self.Name] = optionName
    self.Unit.Replica:Set({ "Modes", self.Name, "Selected" }, optionName)
    self.Changed:Fire(optionName, previous)
    return true
end

function UnitModes.Destroy(self: Class)
    local unit = self.Unit
    if next(unit) and not unit.IsDestroying and unit.Modes[self.Name] == self then
        unit.Modes[self.Name] = nil
        unit.Replica:Set({ "Modes", self.Name }, nil)
    end

    self.Changed:Destroy()
    table.clear(self :: any)
    setmetatable(self :: any, nil)
end

return UnitModes
