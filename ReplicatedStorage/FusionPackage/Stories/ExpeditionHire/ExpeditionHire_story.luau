local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    BuyButton = require(Package.Components.Base.PrimaryButton.Buy),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    UnitTooltip = require(Package.Components.Tooltips.AssetTooltip.Unit),
    ExpeditionHireProcessor = require(Package.Components.Processors.ExpeditionHire),
    TooltipController = require(Package.Components.Tooltips.TooltipController)
}

local function makeHelpers()
    return {
        Helper1 = {
            Asset = "KenpachiEVO",
            Level = 50,
            MaxPlacements = 1,
            Trait = "Strength 2",
            Price = 2500,
            StatPotential = {
                Damage = { Potential = "A", Range = 0.5 },
                Range = { Potential = "B", Range = 0.5 },
                SPA = { Potential = "S", Range = 0.5 }
            },
            Equipment1 = {
                Asset = "KenpachiEquipment",
                Stats = {
                    { Value = 0.12, Type = 1 },
                    { Value = 0.03, Type = 1 }
                },
                Passives = {
                    { Values = { 0.01, 0.03, 0.33 }, Type = 1 },
                    { Values = { 0.49 }, Type = 1 }
                }
            }
        },
        Helper2 = {
            Asset = "Ichiraku",
            Level = 50,
            MaxPlacements = 1,
            Price = 2000,
            StatPotential = {
                Damage = { Potential = "B", Range = 0.5 },
                Range = { Potential = "B", Range = 0.5 },
                SPA = { Potential = "B", Range = 0.5 }
            }
        }
    }
end

return function(target: GuiObject, parentScope: Fusion.Scope?)
    local scope = if parentScope
        then innerScope(parentScope, Fusion, State, Components)
        else Fusion.scoped(Fusion, State, Components)

    -- Isolated Offer State
    local helpers = scope:Value(makeHelpers())
    local selected = scope:Value("Helper1")
    local status = scope:Value("Preview only — hiring changes this story's local state.")
    local choices = scope:Computed(function(use)
        return {
            {
                Choice = "Hire",
                Actions = {
                    { Action = "SendGameRequest", Arguments = { "HireUnit", use(selected) } }
                }
            }
        }
    end)
    local hireStates = scope:ExpeditionHireProcessor({
        Choices = choices,
        Helpers = helpers
    })

    -- Callbacks
    local function selectHelper(helperId: string)
        helpers:set(makeHelpers())
        selected:set(helperId)
        status:set("Preview only — hiring changes this story's local state.")
    end

    local function hire()
        local helperId = peek(hireStates.HelperID)
        if not peek(hireStates.HasOffer) then
            return
        end

        local remaining = table.clone(peek(helpers))
        remaining[helperId] = nil
        helpers:set(remaining)
        status:set("Hired in this preview. Select a unit to reset the offer.")
    end

    -- Layout
    local size = scope:Value(Vector2.new(960, 720))
    local scale = scope:Computed(function(use)
        local size = use(size)
        return math.min(size.X / 960, size.Y / 720, 1)
    end)

    scope:New "Frame" {
        Name = "ExpeditionHireStory",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Colors.Black,
        Parent = target,

        [Fusion.Out("AbsoluteSize")] = size,

        [Children] = scope:Block({
            Size = UDim2.fromOffset(840, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Position = UDim2.fromScale(0.5, 0.5),
            AnchorPoint = Vector2.new(0.5, 0.5),
            HorizontalAlignment = Enum.HorizontalAlignment.Center,
            Padding = UDim.new(0, 24),

            [Children] = {
                scope:New "UIScale" {
                    Scale = scale
                },
                scope:StyledTextLabel({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    Text = "Expedition Hire Preview",
                    TextSize = 28,
                    LayoutOrder = 1
                }),
                scope:Block({
                    AutomaticSize = Enum.AutomaticSize.XY,
                    FillDirection = Enum.FillDirection.Horizontal,
                    Padding = UDim.new(0, 16),
                    LayoutOrder = 2,

                    [Children] = {
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 48),
                            Text = "Combat Unit",
                            TextSize = 20,
                            Gradient = Colors.Gradients.Red,

                            [OnEvent("Activated")] = function()
                                selectHelper("Helper1")
                            end
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(180, 48),
                            Text = "Farm Unit",
                            TextSize = 20,
                            Gradient = Colors.Gradients.Green,

                            [OnEvent("Activated")] = function()
                                selectHelper("Helper2")
                            end
                        })
                    }
                }),
                scope:New "Frame" {
                    Size = UDim2.fromOffset(420, 350),
                    BackgroundTransparency = 1,
                    LayoutOrder = 3,

                    [Children] = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hireStates.HasOffer) then
                            return
                        end

                        return scope:UnitTooltip({
                            Name = "HirePreview",
                            Data = hireStates.UnitData,
                            Position = UDim2.fromScale(0.5, 0.5),
                            AnchorPoint = Vector2.new(0.5, 0.5),
                            HidePreview = true,
                            ShowObtainments = false,
                            UIScale = 1
                        })
                    end)
                },
                scope:BuyButton({
                    Size = UDim2.fromOffset(360, 56),
                    BuyText = "Hire",
                    Price = hireStates.Price,
                    Currency = "Yen",
                    CurrencyAmount = 10000,
                    Disabled = scope:Not(hireStates.HasOffer),
                    TextSize = 22,
                    LayoutOrder = 4,

                    [OnEvent("Activated")] = hire
                }),
                scope:StyledTextLabel({
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = status,
                    TextSize = 16,
                    TextWrapped = true,
                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                    LayoutOrder = 5
                })
            }
        })
    }
    scope:TooltipController({})

    return function()
        scope:doCleanup()
    end
end
