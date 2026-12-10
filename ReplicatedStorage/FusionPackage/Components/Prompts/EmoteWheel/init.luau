local Package = script:FindFirstAncestor("FusionPackage")

local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Prompt = require(Package.Components.Base.Prompt),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    EmoteWheelSegment = require(Package.Components.Prompts.EmoteWheel.Segment)
}

type Properties = {
    Editing: Fusion.UsedAs<boolean>?,
    Equipping: Fusion.UsedAs<boolean>?,
    OnSelect: (slotIndex: number) -> (),
    [any]: any
}
local DefaultProperties = {
    CornerRadius = UDim.new(0, 8),
    MouseOffset = Vector2.new(12, 12)
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    return scope:Prompt({
        BackgroundTransparency = 0.5,
        ClearOnInput = true,
        StackOrder = 10,
        -- SinkInput = false,

        Constructor = function(scope: Fusion.Scope)
            local scope = scope:innerScope(Fusion, State, Components)
            local deviceScale = scope:DeviceScale()

            return {
                Header = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,
                    ZIndex = 10,

                    [Children] = scope:Block({
                        Position = UDim2.fromScale(0.5, 0.05),
                        AnchorPoint = Vector2.new(0.5, 0),
                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                        [Children] = {
                            scope:New "UIScale" {
                                Scale = deviceScale
                            },
                            Title = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Emote Wheel",
                                TextSize = 44
                            }),
                            Subtitle = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = scope:Computed(function(use, scope: typeof(scope))
                                    if use(props.Editing) then
                                        return "Select an emote to unequip!"
                                    end
                                    if use(props.Equipping) then
                                        return "Select a slot to equip!"
                                    end
                                    return "Select an emote to play!"
                                end),
                                TextSize = 24,
                                TextTransparency = 0.25,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 10
                            })
                        }
                    })
                },
                Wheel = scope:New "Frame" {
                    Size = UDim2.fromScale(1, 1),
                    Position = UDim2.fromScale(0.5, 0.5),
                    AnchorPoint = Vector2.new(0.5, 0.5),
                    BackgroundTransparency = 1,

                    [Children] = {
                        scope:New "UIScale" {
                            Scale = deviceScale
                        },
                        scope:ForPairs(table.create(4, true), function(use, scope: typeof(scope), index: number)
                            return index,
                                scope:EmoteWheelSegment({
                                    Emote = scope:KeyOf(Dependencies.PlayerData, "EquippedEmotes", tostring(index)),
                                    Editing = props.Editing,
                                    Equipping = props.Equipping,
                                    Index = index,

                                    [OnEvent("Activated")] = function()
                                        if props.OnSelect then
                                            props.OnSelect(index)
                                        end
                                        promptScope:doCleanup()
                                    end
                                })
                        end)
                    }
                }
            }
        end
    })
end
