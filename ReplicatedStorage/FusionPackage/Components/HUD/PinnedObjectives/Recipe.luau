local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local RecipePins = require(ReplicatedStorage.Shared.RecipePins)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    IconButton = require(Package.Components.Base.Button.Icon_26px),
    ObjectiveLabel = require(Package.Components.Menu.Quests.ObjectiveLabel),
    PinnedRecipeProcessor = require(Package.Components.Processors.PinnedRecipe)
}

export type Properties = {
    Pin: RecipePins.Pin,
    Recipe: { Requirements: { any }, Amount: number? }?,
    HorizontalAlignment: Fusion.UsedAs<Enum.HorizontalAlignment>?,
    LayoutOrder: Fusion.UsedAs<number>?,
    PlayerSource: any?,
    OnPin: ((RecipePins.Pin, boolean) -> ())?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local pin = props.Pin
    local recipe = props.Recipe or RecipePins.Resolve(pin, Dependencies.Information)
    local states = if recipe
        then scope:PinnedRecipeProcessor({
            Pin = pin,
            Recipe = recipe,
            PlayerSource = props.PlayerSource
        })
        else nil
    local assetInfo = Dependencies.Information:GetAsset(pin.Asset)
    local name = assetInfo and assetInfo.DisplayName or pin.Asset or "Unavailable Recipe"
    local gradient = if pin.Kind == "Evolution" then Colors.Gradients.Evolve else Colors.Gradients.Crafting
    local horizontalAlignment = props.HorizontalAlignment or Enum.HorizontalAlignment.Left
    local isRightAligned = scope:IsEqual(horizontalAlignment, Enum.HorizontalAlignment.Right)
    local textXAlignment = scope:Switch(isRightAligned)({
        [false] = Enum.TextXAlignment.Left,
        [true] = Enum.TextXAlignment.Right
    })
    local leadingOrder = scope:Switch(isRightAligned)({
        [false] = 0,
        [true] = 20
    })
    local kind = if pin.Kind == "Evolution" then "Evolve" else "Craft"
    local amount = (pin.Amount or 1) * (recipe and recipe.Amount or 1)
    local title = if amount > 1 then `{kind} {Utils.formatNumber(amount)}x {name}` else `{kind} {name}`

    return scope:Block({
        Name = "PinnedRecipe",
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 4),
        LayoutOrder = props.LayoutOrder,

        [Children] = {
            scope:New "UIPadding" {
                PaddingLeft = UDim.new(0, 4),
                PaddingRight = UDim.new(0, 4),
                PaddingTop = UDim.new(0, 4),
                PaddingBottom = UDim.new(0, 10)
            },
            Header = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 8),

                [Children] = {
                    scope:IconButton({
                        Icon = Images.Icons_26px.Pin,
                        Gradient = gradient,
                        LayoutOrder = leadingOrder,

                        [Keys.Tooltip] = "Unpin Recipe",
                        [OnEvent("Activated")] = function()
                            (props.OnPin or Actions.SetPinnedRecipe)(pin, false)
                        end
                    }),

                    scope:Block({
                        Size = UDim2.fromOffset(0, 17),
                        AutomaticSize = Enum.AutomaticSize.None,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        HorizontalAlignment = horizontalAlignment,
                        Padding = UDim.new(0, 8),
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            },
                            Category = scope:GlowTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = if states
                                    then if pin.Kind == "Evolution" then "Evolution" else "Crafting"
                                    else "Unavailable · Unpin to remove",
                                TextSize = 17,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextXAlignment = textXAlignment,
                                TextWrapped = true,
                                TextGradient = gradient,
                                GradientRotation = 90,
                                LayoutOrder = leadingOrder
                            }),
                            Name = scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = title,
                                TextSize = 17,
                                TextTransparency = 0.1,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                TextTruncate = Enum.TextTruncate.SplitWord,
                                TextXAlignment = textXAlignment,
                                LayoutOrder = 10,

                                [Children] = {
                                    scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }
                            })
                        }
                    })
                }
            }),
            -- Status = scope:StyledTextLabel { Size = UDim2.fromScale(1, 0),
            -- AutomaticSize = Enum.AutomaticSize.Y, Text = if states then
            -- scope:Switch(states.Ready) { [false] = if pin.Kind == "Evolution" then
            -- "Evolution requirements" else `Crafting · Recipe {pin.RecipeIndex or 1}`,
            -- [true] = "Requirements ready", } else "Recipe unavailable · unpin to
            -- remove", TextSize = 14, FontFace = Font.fromName("Montserrat",
            -- Enum.FontWeight.SemiBold), TextXAlignment = textXAlignment,
            -- TextTransparency = 0.25, TextWrapped = true, LayoutOrder = 10, },
            Requirements = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 12),
                LayoutOrder = 20,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 18),
                        PaddingRight = UDim.new(0, 18)
                        -- PaddingTop = UDim.new(0, 10),
                    },
                    if states
                        then scope:ForPairs(states.Requirements, function(use, scope, index, requirement)
                            local info = Dependencies.Information:GetAsset(requirement.Asset)
                            local objective = tostring(index)
                            return index,
                                scope:ObjectiveLabel({
                                    Objective = objective,
                                    QuestStates = {
                                        Objectives = { [objective] = { LayoutOrder = index } }
                                    },
                                    Description = info and info.DisplayName or requirement.Asset,
                                    Progress = states.OwnedAmounts[index],
                                    Goal = (requirement.Amount or 1) * (pin.Amount or 1),
                                    Gradient = gradient,
                                    TextSize = 16,
                                    TextXAlignment = textXAlignment,
                                    TextTransparency = 0.25,
                                    BackgroundTransparency = 1,
                                    Padding = UDim.new(),
                                    ContentPadding = UDim.new(0, 12),
                                    UseAbsoluteContentSize = false,
                                    Interactable = false,
                                    LayoutOrder = index
                                })
                        end)
                        else nil
                }
            })
        }
    })
end
