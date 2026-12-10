local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local State = require(Package.State)
local Types = require(Package.Types)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PinRecipeButton = require(Package.Components.Menu.Crafting.PinButton),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    RequirementGrid = require(Package.Components.Base.VirtualGrid.Requirements),
    StyledVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    StarDecal = require(Package.Components.Decals.StarDecal),
    Checkered = require(Package.Components.Patterns.Checkered),
    Shine = require(Package.Components.Effects.Shine),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    UnitProcessor = require(Package.Components.Processors.Asset.Unit),
    RequirementProcessor = require(Package.Components.Processors.Requirements),
    EventProcessor = require(Package.Components.Processors.Event),
    UnitSelectionPrompt = require(Package.Components.Prompts.UnitSelection),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    UnitPreview = require(Package.Components.Menu.UnitInventory.UnitPreview),
    UnitPreviewButton = require(Package.Components.Menu.UnitInventory.UnitPreview.Button),
    EvolveAdditions = require(Package.Components.Menu.Evolve.EvolveAdditions),
    QuickCraftButton = require(Package.Components.Menu.Evolve.QuickCraftButton),
    EventTooltip = require(Package.Components.Tooltips.Event)
}

type Properties = {
    UnitID: Fusion.UsedAs<Types.UnitID>?,
    EvolvedUnit: string?,
    InventoryData: Fusion.UsedAs<{}>?,
    RequiredUnitSelection: ((Fusion.Scope, {}) -> {})?,
    OnEvolve: ((string, string, { string }?) -> boolean)?,
    DeviceScale: Fusion.UsedAs<number>?,
    OnClose: (() -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local selectedUnevoUnitId = scope:Value(peek(props.UnitID))
    local selectedEvoUnit = scope:Value(props.EvolvedUnit)
    local inventoryData = props.InventoryData or Dependencies.UnitData

    local unitStates = scope:UnitProcessor({
        ID = selectedUnevoUnitId,
        Data = if props.InventoryData then scope:KeyOf(inventoryData, selectedUnevoUnitId) else nil
    })
    local isUnitSelected = scope:Computed(function(use)
        return use(unitStates.Data) ~= nil and use(selectedEvoUnit) ~= nil
    end)
    local forgeFeverStates = scope:EventProcessor({
        EventId = "ForgeFever"
    })

    local evolutionRecipes = Dependencies.Information.Evolutions.Recipes
    local evolvableUnits = scope:Computed(function(use, scope: typeof(scope))
        local evolutionRecipes = use(evolutionRecipes) or {}
        local output = {}

        for unitName, recipeInfo in evolutionRecipes do
            local requirements = recipeInfo.Requirements or {}
            local requirementInfo = requirements[1]
            if not requirementInfo then
                continue
            end

            output[requirementInfo.Asset] = true
        end
        return output
    end)

    local possibleEvolutions = scope:Computed(function(use)
        local unitName = use(unitStates.Asset)
        if not unitName then
            return
        end
        local output = {}
        for _, evolvedUnit in Dependencies.Information.Evolutions:GetEvolvedUnits(unitName) do
            local recipe = Dependencies.Information.Evolutions:GetRecipe(evolvedUnit)
            local baseRequirement = recipe and recipe.Requirements[1]
            if baseRequirement and baseRequirement.Asset == unitName then
                table.insert(output, evolvedUnit)
            end
        end
        return output
    end)
    local isEvoUnitSelectionEnabled = scope:Computed(function(use)
        local possibleEvolutions = use(possibleEvolutions) or {}
        return #possibleEvolutions > 1
    end)
    scope:Observer(possibleEvolutions):onBind(function()
        local possibleEvolutions = peek(possibleEvolutions) or {}
        if #possibleEvolutions <= 1 then
            selectedEvoUnit:set(possibleEvolutions[1])
        elseif not props.EvolvedUnit or not table.find(possibleEvolutions, peek(selectedEvoUnit)) then
            selectedEvoUnit:set(nil)
        end
    end)

    -- Selection model shared by the live menu and story.
    local requiredUnitSelection = props.RequiredUnitSelection
        and props.RequiredUnitSelection(scope, {
            UnitID = selectedUnevoUnitId,
            EvolvedUnit = selectedEvoUnit,
            InventoryData = inventoryData
        })
    assert(not requiredUnitSelection or props.OnEvolve, "Required-unit selection needs an evolution handler")

    -- Simulate evolution result data
    local resultUnitData = scope:Computed(function(use, scope: typeof(scope))
        local unitData = use(unitStates.Data)
        if not unitData then
            return
        end

        local selectedEvoUnit = use(selectedEvoUnit)
        if not selectedEvoUnit then
            return
        end

        local resultData = Utils.deepCopy(unitData)

        -- Stat Potential
        local orderedStatGrades = use(unitStates.StatPotential.OrderedGrades) or {}
        local maxEvolveGrade = use(unitStates.StatPotential.MaxEvolveGrade)
        local maxIndex = table.find(orderedStatGrades, maxEvolveGrade)

        local isForgeFeverActive = use(forgeFeverStates.IsActive)
        local increaseAmount = if isForgeFeverActive then 2 else 1

        for stat, potentialData in resultData.StatPotential do
            local grade = potentialData.Potential
            local index = table.find(orderedStatGrades, grade) or 0
            local evolveIndex = math.max(index - increaseAmount, maxIndex)

            -- Do not exceed evolve stat upgrade limit
            if evolveIndex < index then
                local nextGrade = orderedStatGrades[evolveIndex]
                potentialData.Potential = nextGrade
            end
        end

        -- Equipment
        local equippedEquipmentData = Actions.GetEquipmentData(unitData.Equipment)
        resultData.Equipment =
            Dependencies.Information.Equipment:GetEvolvedEquipmentData(equippedEquipmentData, unitData, selectedEvoUnit)
        resultData.Asset = selectedEvoUnit
        if requiredUnitSelection then
            resultData.Shiny = use(requiredUnitSelection.Shiny)
        end
        return resultData
    end)
    local resultUnitStates = scope:UnitProcessor({
        -- Show blank result unit preview if evo unit not selected
        ID = scope:Computed(function(use)
            local selectedEvoUnit = use(selectedEvoUnit)
            if not selectedEvoUnit then
                return
            end
            return use(selectedUnevoUnitId)
        end),
        Data = resultUnitData
    })
    local unitRecipe = scope:Computed(function(use, scope: typeof(scope))
        local unitName = use(resultUnitStates.Asset)
        return Dependencies.Information.Evolutions:GetFilteredRecipe(unitName)
    end)
    local requirementStates = scope:RequirementProcessor({
        Requirements = if requiredUnitSelection
            then requiredUnitSelection.Requirements
            else scope:KeyOf(unitRecipe, "Requirements")
    })

    local hasRequiredUnits = if requiredUnitSelection then requiredUnitSelection.HasSufficient else true

    local craftRequirementStates = if requiredUnitSelection
        then scope:RequirementProcessor({
            Requirements = requiredUnitSelection.MaterialRequirements
        })
        else requirementStates

    local recipePin = scope:Computed(function(use)
        if not use(isUnitSelected) then
            return nil
        end
        return {
            Kind = "Evolution",
            Asset = use(selectedEvoUnit),
            UnitID = use(selectedUnevoUnitId),
            Amount = 1
        }
    end)

    -- Styling
    local _intro = scope:Intro(12)
    local component = scope:Value()
    local _inputPosition = scope:Spring(scope:InputPosition(component), 60)
    local gradient = Colors.Gradients.Evolve

    -- Functions
    local function confirmEvolve()
        local thread = coroutine.running()
        local resultName = Utils.weight(Utils.transparency(peek(resultUnitStates.Name), 0), "ExtraBold")

        scope:ConfirmationPrompt({
            Title = "Evolve Confirmation",
            Text = `Are you sure you would like to evolve this unit into {resultName}?`
                .. (if requiredUnitSelection then requiredUnitSelection.GetConfirmationText() else ""),
            SubText = Utils.transparency(Utils.color("You will NOT be able to undo this evolution!", Colors.Red), 0),
            AcceptText = "Confirm",
            Icon = Images.Icons_26px.Evolve,
            UnitID = unitStates.ID,
            DelayTime = 0.5,
            StackOrder = 2,

            OnAccept = function()
                coroutine.resume(thread, true)
            end,
            OnCancel = function()
                coroutine.resume(thread, false)
            end
        })
        return coroutine.yield()
    end
    local function selectUnevoUnit()
        scope:UnitSelectionPrompt({
            Title = "Evolve",
            Assets = props.InventoryData,
            InventoryData = props.InventoryData,
            Filters = {
                Asset = evolvableUnits,
                Extra = { InTrainingGrounds = false }
            },
            Gradient = gradient,
            OnSelect = function(unitId: string)
                selectedUnevoUnitId:set(unitId)
            end
        })
    end
    local function selectEvoUnit()
        local possibleEvolutions = peek(possibleEvolutions)
        local unitFilter, unitDict = {}, {}
        for _, unitName in possibleEvolutions do
            unitFilter[unitName], unitDict[unitName] = true, { Asset = unitName }
        end

        scope:UnitSelectionPrompt({
            Title = "Result Unit",
            Assets = unitDict,
            Filters = {
                Asset = unitFilter
            },
            Gradient = gradient,
            OnSelect = function(unitName: string)
                selectedEvoUnit:set(unitName)
            end
        })
    end
    local function evolve()
        if not peek(isUnitSelected) then
            return
        end
        if requiredUnitSelection and not peek(hasRequiredUnits) then
            requiredUnitSelection.ChooseNextUnit()
            return
        end
        if not peek(requirementStates.HasSufficient) then
            return
        end
        if not confirmEvolve() then
            return
        end
        if not peek(hasRequiredUnits) or not peek(requirementStates.HasSufficient) then
            return
        end

        local selectedIDs = requiredUnitSelection and requiredUnitSelection.GetSelectedIDs()
        local onEvolve = props.OnEvolve or Actions.EvolveUnit
        local result = onEvolve(peek(selectedUnevoUnitId), peek(resultUnitStates.Asset), selectedIDs)
        if result then
            selectedUnevoUnitId:set(nil)
        end
    end

    -- Music
    Actions.SetMusic("Music", "EvolveMusic")
    table.insert(scope, Actions.ResetMusic)

    return component:set(scope:Menu({
        Size = UDim2.fromOffset(1200, 680),
        DeviceScale = props.DeviceScale,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = "Evolve",
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = props.OnClose or function()
            Actions.ToggleMenu("Evolve")
        end,

        HeaderChildren = {},

        [Children] = scope:StyledBlock({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            VerticalAlignment = Enum.VerticalAlignment.Center,
            Padding = UDim.new(0, 24),

            Content = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 12),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Unevolved = scope:UnitPreviewButton({
                    Size = UDim2.fromScale(1, 1),
                    Data = unitStates.Data,
                    Gradient = gradient,
                    Description = "Choose a unit to evolve from!",
                    HideActions = true,
                    LayoutOrder = 10,

                    [OnEvent("Activated")] = selectUnevoUnit,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                }),
                Center = scope:Block({
                    Size = UDim2.new(0, 360, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                    VerticalAlignment = Enum.VerticalAlignment.Bottom,
                    Padding = UDim.new(0, 12),
                    LayoutOrder = 10,
                    ZIndex = 10,

                    [Children] = {
                        Requirements = scope:StyledBlock({
                            Size = UDim2.new(1, 0, 0, 240),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Center,
                            VerticalAlignment = Enum.VerticalAlignment.Bottom,
                            Padding = UDim.new(0, 16),
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 48),
                                    PaddingRight = UDim.new(0, 4)
                                },
                                scope:RequirementGrid({
                                    Size = UDim2.fromScale(1, 1),
                                    RequirementStates = requirementStates,
                                    GetSlotProps = requiredUnitSelection and requiredUnitSelection.GetSlotProps,
                                    ItemHeight = 104,
                                    ScrollBarImageColor3 = Colors.White,
                                    ScrollBarThickness = 6,
                                    LayoutOrder = 10
                                })
                            },
                            Styling = {
                                scope:New "Frame" {
                                    Size = UDim2.fromScale(1, 1),
                                    BackgroundColor3 = Colors.Black,

                                    [Children] = scope:New "UICorner" {
                                        CornerRadius = UDim.new(0, 8)
                                    }
                                },
                                Header = scope:StyledBlock({
                                    Size = UDim2.new(1, 0, 0, 48),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    Padding = UDim.new(0, 4),
                                    ZIndex = 10,

                                    Content = {
                                        scope:New "UIPadding" {
                                            PaddingLeft = UDim.new(0, 16),
                                            PaddingRight = UDim.new(0, 16)
                                        },
                                        scope:StyledTextLabel({
                                            AutomaticSize = Enum.AutomaticSize.XY,
                                            Text = scope:Output(
                                                string.format,
                                                "Requirements (%i/%i)",
                                                requirementStates.RequirementsMet,
                                                requirementStates.RequirementCount
                                            ),
                                            TextSize = 22,
                                            TextTransparency = scope:Switch(isUnitSelected)({
                                                [false] = 0.5,
                                                [true] = 0
                                            }),
                                            TextXAlignment = Enum.TextXAlignment.Center,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                                        }),
                                        scope:Icon_26px({
                                            Icon = scope:Switch(requirementStates.HasSufficient)({
                                                [false] = Images.Icons_26px.Close,
                                                [true] = Images.Icons_26px.Check
                                            }),
                                            LayoutOrder = 10,

                                            [Children] = scope:New "UIGradient" {
                                                Color = scope:Switch(requirementStates.HasSufficient)({
                                                    [false] = Colors.Gradients.Red,
                                                    [true] = Colors.Gradients.Green
                                                }),
                                                Rotation = 90
                                            }
                                        })
                                    },
                                    Styling = {
                                        scope:RoundFrame({
                                            Size = UDim2.fromScale(1, 1),
                                            BackgroundColor3 = Colors.DarkerGray,
                                            CornerRadius = UDim.new(0, 8),
                                            CornerPosition = Vector2.new(0.5, 0)
                                        })
                                    }
                                })
                            },
                            Overlay = scope:Stroke({
                                Thickness = 2,
                                Inset = 2,
                                Color = Colors.DarkGray,
                                CornerRadius = UDim.new(0, 8),
                                ZIndex = 20
                            })
                        }),
                        QuickCraft = scope:QuickCraftButton({
                            RequirementStates = craftRequirementStates,
                            LayoutOrder = 20
                        }),
                        Arrow = scope:New "ImageLabel" {
                            Size = UDim2.fromOffset(64, 64),
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            BackgroundTransparency = 1,
                            Image = "rbxassetid://85387188452863",
                            ScaleType = Enum.ScaleType.Fit,
                            LayoutOrder = 30,

                            [Children] = {
                                scope:New "UIAspectRatioConstraint" {},
                                scope:New "UIGradient" {
                                    Color = scope:ScrollingGradient({
                                        ColorSequence = gradient,
                                        Keypoints = 3,
                                        StepTime = 1 / 25
                                    }),
                                    Transparency = NumberSequence.new({
                                        NumberSequenceKeypoint.new(0, 1),
                                        NumberSequenceKeypoint.new(0.5, 0),
                                        NumberSequenceKeypoint.new(1, 0)
                                    })
                                }
                            }
                        },
                        Footer = scope:Block({
                            Size = UDim2.new(1, 0, 0, 64),
                            AutomaticSize = Enum.AutomaticSize.None,
                            FillDirection = Enum.FillDirection.Horizontal,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 110,

                            [Children] = {
                                Evolve = scope:PrimaryButton({
                                    Size = UDim2.fromScale(0, 1),
                                    Text = scope:Computed(function(use)
                                        if not use(hasRequiredUnits) then
                                            return "Choose Required Units"
                                        end
                                        return if use(requirementStates.HasSufficient)
                                            then "Evolve Unit"
                                            else "Insufficient Materials"
                                    end),
                                    TextSize = 24,
                                    Gradient = gradient,
                                    Disabled = scope:Computed(function(use)
                                        return not use(isUnitSelected)
                                            or (use(hasRequiredUnits) and not use(requirementStates.HasSufficient))
                                    end),
                                    Label = scope:Switch(forgeFeverStates.IsActive)({
                                        [true] = "Forge Fever Active!"
                                    }),

                                    [Keys.TooltipPosition] = Vector2.new(0.5, 0),
                                    [Keys.Tooltip] = scope:Switch(forgeFeverStates.IsActive)({
                                        [true] = function(scope: Fusion.Scope)
                                            local scope = innerScope(scope, Fusion, State, Components)

                                            return scope:EventTooltip({
                                                EventStates = forgeFeverStates
                                            })
                                        end
                                    }),

                                    [OnEvent("Activated")] = evolve,

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                PinRecipe = scope:PinRecipeButton({
                                    Size = UDim2.fromOffset(64, 64),
                                    Recipe = recipePin,
                                    PlayerSource = props.PlayerSource,
                                    OnPin = props.OnPinRecipe,
                                    LayoutOrder = 10
                                })
                            }
                        }),
                        Additions = scope:EvolveAdditions({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            UnitStates = unitStates,
                            EvolvedStates = resultUnitStates,
                            LayoutOrder = 100,

                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        })
                    }
                }),
                Evolved = scope:UnitPreviewButton({
                    Size = UDim2.fromScale(1, 1),
                    Data = resultUnitStates.Data,
                    Gradient = scope:Switch(isEvoUnitSelectionEnabled)({
                        Default = ColorSequence.new(Colors.DarkerGray),
                        [true] = gradient
                    }),
                    Description = "Choose a unit to evolve into!",
                    HideActions = true,
                    Interactable = isEvoUnitSelectionEnabled,
                    LayoutOrder = 20,

                    [OnEvent("Activated")] = selectEvoUnit,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }
                })
            }
        })
    }))
end
