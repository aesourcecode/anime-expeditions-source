-- Priority digit beside the forge Buy button. Same interaction as unit auto-upgrade:
-- cycle on click, pick on right-click.
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    DropdownWindowPrompt = require(Package.Components.Prompts.DropdownWindow),
    PrimaryButtonProcessor = require(Package.Components.Prompts.DropdownWindow.Actions.ButtonProcessor)
}

export type Properties = {
    RecipeId: Fusion.UsedAs<string?>,
    Priority: Fusion.UsedAs<number?>,
    MaxPriority: Fusion.UsedAs<number?>?
}

const DEFAULT_MAX_PRIORITY = 6

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local priority = props.Priority
    local isEnabled = scope:IsValid(priority, "number")
    local maxPriority = scope:Computed(function(use)
        return use(props.MaxPriority) or DEFAULT_MAX_PRIORITY
    end)
    local promptScope

    local function promptPriorityDropdown()
        local _currentPriority = peek(priority)
        local max = peek(maxPriority)
        promptScope = scope:DropdownWindowPrompt({
            Size = UDim2.new(),
            AutomaticSize = Enum.AutomaticSize.XY,
            Padding = UDim.new(0, 8),
            AnchorPoint = Vector2.new(0.5, 0),
            MouseOffset = Vector2.new(0, 12),

            Constructor = function(scope: typeof(scope))
                local scope = Fusion.innerScope(scope, Fusion, State, Components)
                local actions = {
                    {
                        Icon = Images.Icons_26px.Cancel,
                        Color = Colors.Red,
                        Selected = scope:IsEqual(priority, nil),
                        OnActivated = function()
                            local recipeId = peek(props.RecipeId)
                            if recipeId then
                                Actions.SoulFurnace_DisableAutoForgePriority(recipeId)
                            end
                            if promptScope then
                                promptScope:doCleanup()
                            end
                        end
                    }
                }

                for priorityIndex in table.create(max, true) do
                    table.insert(actions, {
                        Text = priorityIndex,
                        TextSize = 22,
                        Color = Colors.ShieldBlue,
                        Selected = scope:IsEqual(priority, priorityIndex),
                        OnActivated = function()
                            local recipeId = peek(props.RecipeId)
                            if recipeId then
                                Actions.SoulFurnace_SetAutoForgePriority(recipeId, priorityIndex)
                            end
                            if promptScope then
                                promptScope:doCleanup()
                            end
                        end
                    })
                end

                return {
                    Content = {
                        scope:New "UIPadding" {
                            PaddingLeft = UDim.new(0, 12),
                            PaddingRight = UDim.new(0, 12),
                            PaddingTop = UDim.new(0, 8),
                            PaddingBottom = UDim.new(0, 12)
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromOffset(360, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Auto Forge Priority",
                            TextSize = 20,
                            TextTransparency = 0.25,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                            LayoutOrder = 20
                        }),
                        scope:Block({
                            Size = UDim2.fromOffset(360, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 8),
                            Wraps = true,
                            LayoutOrder = 30,

                            [Children] = {
                                scope:PrimaryButtonProcessor({
                                    Size = UDim2.new(0.25, -6, 0, 52),
                                    Actions = actions,
                                    Constructor = Components.DarkGrayButton,
                                    DisableIntro = true
                                })
                            }
                        })
                    }
                }
            end
        })
    end

    return scope:DarkGrayButton({
        Size = UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,
        Text = scope:Switch(isEnabled)({
            [true] = priority,
            [false] = ""
        }),
        Icon = scope:Switch(isEnabled)({
            [false] = Images.Icons_26px.Change
        }),
        TextSize = 20,
        Gradient = scope:Switch(isEnabled)({
            [true] = Colors.Gradients.Cyan,
            [false] = Colors.Gradients.Grey
        }),
        Selected = true,
        LayoutOrder = 10,

        [Keys.TooltipPosition] = Vector2.new(0.5, 1),
        [Keys.Tooltip] = scope:Switch(isEnabled)({
            [false] = "Enable auto forge",
            [true] = "Change priority"
        }),

        [OnEvent("Activated")] = function()
            local recipeId = peek(props.RecipeId)
            if not recipeId then
                return
            end
            Actions.SoulFurnace_SetAutoForgePriority(recipeId)
        end,
        [OnEvent("MouseButton2Click")] = promptPriorityDropdown,

        [Children] = {
            scope:New "UIAspectRatioConstraint" {}
        }
    })
end
