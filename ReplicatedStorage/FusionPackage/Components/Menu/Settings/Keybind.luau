local GamepadService = game:GetService("GamepadService")
local UserInputService = game:GetService("UserInputService")

local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local InputBindingProcessor = require(Package.Components.Processors.InputBinding)
local Components = {
    InputBindingProcessor = require(Package.Components.Processors.InputBinding),
    SettingsLabel = require(Package.Components.Menu.Settings.Label),
    KeyLabel = require(Package.Components.Labels.Key)
}

type Properties = {
    InputStates: InputBindingProcessor.State?,
    Input: Fusion.UsedAs<string>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    local inputStates = props.InputStates or scope:InputBindingProcessor(props.Input)
    local preferredInput = scope:PreferredInput()

    local editingKeybind = scope:GetState("EditingKeybind")
    local isEditing = scope:And(scope:IsValid(editingKeybind), scope:IsEqual(editingKeybind, inputStates.Input))

    local button = scope:Value()
    local disabled, restoreGamepadCursor = false, false
    local controlCleanup

    scope
        :Observer(scope:Computed(function(use, scope: typeof(scope))
            if not use(isEditing) then
                return
            end

            if controlCleanup then
                controlCleanup()
                controlCleanup = nil
            end

            controlCleanup = Actions.ToggleControls()

            if peek(preferredInput) == Enum.PreferredInput.Gamepad and GamepadService.GamepadCursorEnabled then
                GamepadService:DisableGamepadCursor()
                restoreGamepadCursor = true
            end

            table.insert(
                scope,
                UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
                    if not gameProcessedEvent then
                        props.OnChange(input.KeyCode)
                        editingKeybind:set(nil)
                    end
                end)
            )
        end))
        :onChange(function() end)

    -- Debounce
    scope:Observer(isEditing):onChange(function()
        if peek(isEditing) then
            return
        end

        task.delay(0.1, function()
            disabled = false

            if controlCleanup then
                controlCleanup()
                controlCleanup = nil
            end
            if restoreGamepadCursor then
                GamepadService:EnableGamepadCursor(peek(button))
                restoreGamepadCursor = false
            end
        end)
    end)
    table.insert(scope, function()
        if peek(editingKeybind) == peek(inputStates.Input) then
            editingKeybind:set(nil)
        end
    end)
    table.insert(scope, function()
        if controlCleanup then
            controlCleanup()
            controlCleanup = nil
        end
    end)

    return scope:SettingsLabel(Utils.merge(props, {
        Name = inputStates.DisplayName,

        Content = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 16),
                PaddingRight = UDim.new(0, 16)
            },
            scope:Block({
                Size = UDim2.fromScale(0, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:New "UIFlexItem" {
                        ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                    },
                    Clear = scope:Computed(function(use, scope: typeof(scope))
                        if use(inputStates.IsClearable) and use(inputStates.HasBinding) then
                            return scope:PrimaryButton({
                                Size = UDim2.fromOffset(48, 48),
                                Icon = Images.Icons_26px.Close,
                                Gradient = Colors.Gradients.Grey,

                                [Keys.Tooltip] = "Clear Keybind",
                                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                                [OnEvent("Activated")] = function()
                                    props.OnChange(Enum.KeyCode.Unknown)
                                end
                            })
                        end
                    end),
                    button:set(scope:PrimaryButton({
                        Size = UDim2.fromOffset(96, 48),
                        Text = scope:Switch(isEditing)({
                            [true] = "Editing..."
                        }),
                        Gradient = scope:Switch(isEditing)({
                            [false] = scope:Switch(inputStates.HasBinding)({
                                [true] = Colors.Gradients.Grey,
                                [false] = Colors.Gradients.DarkGrey
                            }),
                            [true] = scope:ScrollingGradient({
                                ColorSequence = Colors.Gradients.BrightBlue,
                                Keypoints = 3
                            })
                        }),
                        TextSize = 20,
                        Outlined = isEditing,
                        Selected = isEditing,
                        LayoutOrder = 10,

                        [OnEvent("Activated")] = function()
                            if disabled then
                                return
                            end

                            if peek(isEditing) then
                                editingKeybind:set(nil)
                            else
                                editingKeybind:set(peek(inputStates.Input))
                            end
                        end,

                        Overlay = scope:Computed(function(use, scope: typeof(scope))
                            if not use(isEditing) and use(inputStates.HasBinding) then
                                return scope:KeyLabel({
                                    Position = UDim2.fromScale(0.5, 0.5),
                                    AnchorPoint = Vector2.new(0.5, 0.5),
                                    Input = inputStates.Input,
                                    ZIndex = 1000
                                })
                            end
                        end)
                    }))
                }
            })
        }
    }))
end
