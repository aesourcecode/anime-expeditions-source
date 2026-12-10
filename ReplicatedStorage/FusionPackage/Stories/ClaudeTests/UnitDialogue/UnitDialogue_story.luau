local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(Package.Stories["ui-labs"])
local scoped = Fusion.scoped
local peek = Fusion.peek

local Components = {
    UnitDialogue = require(Package.Components.HUD.UnitDialogue)
}

type Line = {
    Unit: string,
    Text: string,
    Mode: "Timed" | "Action" | "Continue",
    Step: number?,
    StepCount: number?,
    Progress: number?,
    Gradient: ColorSequence?
}

const LINES: { Line } = {
    { Unit = "Goku", Mode = "Action", Text = "Pick me from your <b>hotbar</b>, then drop me near the path!" },
    {
        Unit = "Goku",
        Mode = "Timed",
        Step = 2,
        StepCount = 4,
        Progress = 0.6,
        Text = "Enemies that reach the end damage your base. Don't let them through!"
    },
    {
        Unit = "Ichiraku",
        Mode = "Continue",
        Gradient = Colors.Gradients.Legendary,
        Text = "I'm a farm unit! I earn extra yen every wave, so you can upgrade faster."
    }
}

return {
    fusion = Fusion,
    controls = {
        Line = UILabs.Slider(1, 1, #LINES, 1)
    },
    story = function(props)
        local scope = scoped(Fusion, State, Components)
        local index = scope:Value(peek(props.controls.Line))
        table.insert(
            scope,
            scope:Observer(props.controls.Line):onChange(function()
                index:set(peek(props.controls.Line))
            end)
        )
        local line = scope:Computed(function(use)
            return LINES[use(index)] or LINES[1]
        end)

        scope:UnitDialogue({
            Unit = scope:Computed(function(use)
                return use(line).Unit
            end),
            Text = scope:Computed(function(use)
                return use(line).Text
            end),
            Mode = scope:Computed(function(use)
                return use(line).Mode
            end),
            Step = scope:Computed(function(use)
                return use(line).Step
            end),
            StepCount = scope:Computed(function(use)
                return use(line).StepCount
            end),
            Progress = scope:Computed(function(use)
                return use(line).Progress
            end),
            Gradient = scope:Computed(function(use)
                return use(line).Gradient or Colors.Gradients.BrightBlue
            end),
            OnContinue = function()
                index:set(math.min(peek(index) + 1, #LINES))
            end
        }).Parent =
            props.target

        return function()
            scope:doCleanup()
        end
    end
}
