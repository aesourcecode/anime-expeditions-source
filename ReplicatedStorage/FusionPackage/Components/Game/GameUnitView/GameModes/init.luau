-- Buttons for each of the unit's modes (UnitClass/UnitModes), e.g. Alucard's guns. The
-- picked option is lit up; only the owner can switch. Each mode draws with the theme
-- named by its Theme (see Themes)
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local GameUnitProcessor = require(Package.Components.Processors.GameUnit)
local Themes = Utils.getComponents(script.Themes)
local Components = {
    Block = require(Package.Components.Base.Block),
    BaseTooltip = require(Package.Components.Tooltips.Base)
}

type Properties = Block.Properties & {
    UnitStates: GameUnitProcessor.State
}
local DefaultProperties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    Padding = UDim.new(0, 8),
    LayoutOrder = 0
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local unitStates = props.UnitStates
    local modes = scope:KeyOf(unitStates.GameData, "Modes")
    local hasModes = scope:IsFilled(modes)

    return scope:Computed(function(use, scope: typeof(scope))
        if not use(hasModes) then
            return
        end

        return scope:Block({
            Size = props.Size,
            AutomaticSize = props.AutomaticSize,
            FillDirection = props.FillDirection,
            HorizontalAlignment = props.HorizontalAlignment,
            VerticalAlignment = props.VerticalAlignment,
            Padding = props.Padding,
            LayoutOrder = props.LayoutOrder,

            [Children] = scope:ForPairs(scope:StableKeys(modes), function(use, scope: typeof(scope), modeName: string)
                local modeData = scope:KeyOf(modes, modeName)
                local selected = scope:KeyOf(modeData, "Selected")
                local subtitle = scope:KeyOf(modeData, "Subtitle")
                -- GameData counts as changed on every replica update, so passing Options
                -- as state would rebuild each option button (and flash its tooltip) every
                -- time. A mode's options are set once when it's added, so themes get them
                -- as a plain table
                local options = peek(scope:KeyOf(modeData, "Options")) or {}

                local theme = scope:TKeyOf(modeData, { "Theme" }, "Default")
                local themeConstructor = scope:Switch(theme)(Themes, Themes.Default)

                -- Functions
                local function onSelect(optionName: string)
                    if not peek(unitStates.IsOwner) or peek(selected) == optionName then
                        return
                    end
                    Actions.SetUnitMode(modeName, optionName)
                end

                local function getOptionTooltip(option, isSelected: Fusion.UsedAs<boolean>)
                    local gradient = Colors.Gradients[option.Gradient or ""] or Colors.Gradients.Grey

                    return function(scope: Fusion.Scope)
                        local scope = innerScope(scope, Fusion, State, Components)
                        return scope:BaseTooltip({
                            Title = option.DisplayName,
                            Subtitle = subtitle,
                            SubtitleGradient = gradient,
                            Gradient = gradient,
                            Description = option.Description,
                            Labels = {
                                [1] = {
                                    Text = scope:Switch(isSelected)({
                                        [true] = "Active"
                                    })
                                }
                            }
                        })
                    end
                end

                -- Themes only draw the options; selecting and the tooltip stay here
                return modeName,
                    scope:Construct(themeConstructor, {
                        ModeName = modeName,
                        Selected = selected,
                        Options = options,
                        UnitStates = unitStates,
                        OnSelect = onSelect,
                        GetOptionTooltip = getOptionTooltip
                    })
            end)
        })
    end)
end
