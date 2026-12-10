local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local peek = Fusion.peek

local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local GameUnitStatsProcessor = require(Package.Components.Processors.GameUnit.GameUnitStats)

local Components = {
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions)
}

return function(outerScope: Fusion.Scope, unitStates: GameUnitProcessor.State & GameUnitStatsProcessor.State)
    local scope = outerScope.deriveScope(outerScope, Fusion, State, Components)

    local isVFXDisabled = scope:KeyOf(Dependencies.PlayerData, "Settings", "DisabledVFX", unitStates.Asset)
    local options = scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        -- Toggle VFX
        if use(isVFXDisabled) then
            table.insert(output, "EnableVFX")
        else
            table.insert(output, "DisableVFX")
        end
        return output
    end)
    local actions = scope:ForPairs(scope:StableKeys(options), function(use, scope: typeof(scope), index: number)
        local option = scope:KeyOf(options, index)

        return index,
            {
                Text = scope:Switch(option)({
                    DisableVFX = "VFX Enabled",
                    EnableVFX = "VFX Disabled",
                    Default = option
                }),
                Gradient = scope:Switch(option)({
                    DisableVFX = Colors.Gradients.Green,
                    EnableVFX = Colors.Gradients.Red,
                    Default = Colors.Gradients.White
                }),
                Selected = scope:Switch(option)({
                    EnableVFX = true,
                    Default = false
                }),
                TextSize = 22,
                FontFace = Font.fromName("FredokaOne"),
                OnActivated = function()
                    local option = peek(option)
                    Actions[`UnitView_{option}`]()
                end
            }
    end)

    return outerScope:DropdownActionsPrompt({
        AnchorPoint = Vector2.new(0.5, 0),
        Constructor = Components.DarkGrayButton,
        Actions = actions,
        OnCleanup = function()
            scope:doCleanup()
        end,
        StackOrder = 10
    })
end
