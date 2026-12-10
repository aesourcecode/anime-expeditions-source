local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Block = require(Package.Components.Base.Block)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    EnemyProcessor = require(Package.Components.Processors.Asset.Enemy),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets),
    AssetSearcher = require(Package.Components.Processors.Searchers.Assets),
    ControlLabel = require(Package.Components.Game.SandboxControls.ControlLabel)
}

type Properties = Block.Properties & {
    Gradient: Fusion.UsedAs<ColorSequence>
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 1),
    AutomaticSize = Enum.AutomaticSize.None,
    FillDirection = Enum.FillDirection.Horizontal
}
local persistentData = {
    ForcedHealth = 0,
    ForcedSpeed = 0,
    HealthMultiplier = 1,
    SpeedMultiplier = 1,
    Shield = 0,
    Amount = 1,
    Modifier1 = nil,
    Modifier2 = nil,
    Modifier3 = nil
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedEnemy = scope:Value()
    local searchText = scope:Value()

    local enemyInfo = scope:Value(persistentData)
    local sandboxEnemies = scope:Computed(function(use, scope: typeof(scope))
        local output = {}

        for modelName, enemyInfo in Dependencies.Information.Enemies.List do
            output[modelName] = {
                Asset = modelName,
                DisplayName = enemyInfo.DisplayName
            }
        end
        return output
    end)
    local searchedEnemies = scope:AssetSearcher({
        Assets = sandboxEnemies,
        Text = searchText
    })
    local sortedEnemies = scope:AssetSorter({
        Assets = searchedEnemies
    })
    local enemyStates = scope:EnemyProcessor({
        Asset = selectedEnemy,
        Data = enemyInfo
    })
    selectedEnemy:set(peek(sortedEnemies)[1])

    -- Parameters
    local modifiers = scope:Computed(function(use, scope: typeof(scope))
        local enemyInfo = use(enemyInfo)
        local output, displayNames = {}, {}

        for enemyModifier, modifierInfo in Dependencies.Information.EnemyModifiers.List do
            if modifierInfo.Hidden then
                continue
            end
            table.insert(output, enemyModifier)
            displayNames[enemyModifier] = modifierInfo.DisplayName
        end
        for _, key in { "Modifier1", "Modifier2", "Modifier3" } do
            local selectedModifier = enemyInfo[key]
            if selectedModifier == "None" then
                continue
            end

            local index = table.find(output, selectedModifier)
            if index then
                table.remove(output, index)
            end
        end
        table.sort(output)
        table.insert(output, 1, "None")

        return {
            Array = output,
            DisplayNames = displayNames
        }
    end)
    local parameters = scope:Computed(function(use, scope: typeof(scope))
        local output = {
            {
                Parameter = "HealthMultiplier",
                DisplayName = "Health Multiplier",
                InputType = "Slider",
                Min = 1,
                Max = 100,
                Step = 1
            },
            {
                Parameter = "SpeedMultiplier",
                DisplayName = "Speed Multiplier",
                InputType = "Slider",
                Min = 0,
                Max = 100,
                Step = 1
            },
            {
                Parameter = "ForcedHealth",
                DisplayName = "Forced Health",
                InputType = "Number",
                Min = 0,
                Max = 99999999,
                PlaceholderText = "0 to Disable"
            },
            {
                Parameter = "ForcedSpeed",
                DisplayName = "Forced Speed",
                InputType = "Number",
                Min = 0,
                Max = 100,
                PlaceholderText = "0 to Disable"
            },
            {
                Parameter = "Shield",
                InputType = "Slider",
                Min = 0,
                Max = 1000,
                Step = 1
            },
            {
                Parameter = "Amount",
                InputType = "Slider",
                Min = 1,
                Max = 10,
                Step = 1
            },
            {
                Parameter = "Modifier1",
                DisplayName = "Modifier 1",
                InputType = "Dropdown",
                Options = scope:KeyOf(modifiers, "Array"),
                DisplayNames = scope:KeyOf(modifiers, "DisplayNames")
            },
            {
                Parameter = "Modifier2",
                DisplayName = "Modifier 2",
                InputType = "Dropdown",
                Options = scope:KeyOf(modifiers, "Array"),
                DisplayNames = scope:KeyOf(modifiers, "DisplayNames")
            },
            {
                Parameter = "Modifier3",
                DisplayName = "Modifier 3",
                InputType = "Dropdown",
                Options = scope:KeyOf(modifiers, "Array"),
                DisplayNames = scope:KeyOf(modifiers, "DisplayNames")
            }
        }
        return output
    end)

    -- Styling
    local gradient = props.Gradient

    -- Functions
    local function onSpawnEnemy()
        local modelName = peek(selectedEnemy)
        local enemyData = peek(scope:KeyOf(sandboxEnemies, modelName))
        local displayName = peek(scope:KeyOf(enemyData, "DisplayName"))
        local enemyInfo = peek(enemyInfo)
        local modifiers = {}

        for _, key in { "Modifier1", "Modifier2", "Modifier3" } do
            local modifier = enemyInfo[key]
            if modifier ~= "None" then
                table.insert(modifiers, modifier)
            end
        end

        Actions.Sandbox_SpawnEnemy({
            Name = displayName,
            ModelName = modelName,
            Health = if enemyInfo.ForcedHealth ~= 0 then enemyInfo.ForcedHealth else nil,
            Speed = if enemyInfo.ForcedSpeed ~= 0 then enemyInfo.ForcedSpeed else nil,
            HealthMultiplier = enemyInfo.HealthMultiplier,
            SpeedMultiplier = enemyInfo.SpeedMultiplier,
            Shield = enemyInfo.Shield,
            Amount = enemyInfo.Amount,
            Modifiers = modifiers
        })
    end
    local function onClearEnemies()
        Actions.Sandbox_ClearEnemies()
    end
    local function onParameterChanged(parameter: string, newValue: any)
        local data = peek(enemyInfo)

        if newValue == "None" then
            newValue = nil
        end
        data[parameter] = newValue
        enemyInfo:set(data)
    end

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            Left = scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        Padding = UDim.new(0, 8),

                        [Children] = {
                            scope:TextBox({
                                Text = searchText,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            })
                        }
                    }),
                    Content = scope:DarkGrayVirtualGrid({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,

                        ItemHeight = 118,
                        ItemWidth = 118,
                        ItemCount = scope:Length(searchedEnemies),
                        ItemPadding = 10,
                        LayoutOrder = 10,

                        RenderItem = function(scope: Fusion.Scope, index: Fusion.Value<number>)
                            local scope = innerScope(scope, Fusion, State, Components)

                            local enemyName = scope:KeyOf(sortedEnemies, index)
                            local enemyData = scope:KeyOf(sandboxEnemies, enemyName)
                            local isSelected = scope:IsEqual(selectedEnemy, enemyName)

                            return scope:Slot({
                                Size = UDim2.fromOffset(118, 118),
                                AssetType = "Enemy",
                                Data = enemyData,
                                Selected = isSelected,
                                Outlined = isSelected,
                                DisplayType = "Textless",

                                [Keys.TooltipPosition] = Vector2.new(1, 0.5),

                                [OnEvent("Activated")] = function()
                                    selectedEnemy:set(peek(enemyName))
                                end
                            })
                        end,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Clear All Enemies",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Grey,
                        LayoutOrder = 20,

                        [OnEvent("Activated")] = onClearEnemies
                    })
                }
            }),
            Right = scope:StyledBlock({
                Size = UDim2.new(0, 420, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,

                        Content = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 12),
                                PaddingRight = UDim.new(0, 12),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = "Enemy Properties",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    }),
                    scope:DarkGrayScrollingFrame({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 0.25,
                        ScrollingFrameConstructor = Components.VirtualGrid,
                        StyledBlockConstructor = Components.BlackBlock,
                        Padding = UDim.new(0, 6),
                        LayoutOrder = 10,

                        Content = {
                            scope:ForPairs(
                                scope:StableKeys(parameters),
                                function(use, scope: typeof(scope), index: string)
                                    local parameterInfo = scope:KeyOf(parameters, index)
                                    local parameter = scope:KeyOf(parameterInfo, "Parameter")

                                    return index,
                                        scope:ControlLabel({
                                            Size = UDim2.new(1, 0, 0, 0),
                                            Info = parameterInfo,
                                            Value = scope:TKeyOf(enemyInfo, { parameter }, "None"),
                                            Gradient = gradient,
                                            LayoutOrder = index,

                                            OnChange = function(newValue: any)
                                                onParameterChanged(peek(parameter), newValue)
                                            end
                                        })
                                end
                            )
                        },
                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Spawn Enemy",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 100,

                        [OnEvent("Activated")] = onSpawnEnemy
                    })
                },
                Styling = scope:RoundFrame({
                    BackgroundColor3 = Colors.DarkerGray,
                    CornerRadius = Constants.CornerRadius.Menu,
                    CornerPosition = Vector2.new(1, 1),

                    [Children] = scope:New "UIGradient" {
                        Transparency = NumberSequence.new(0.5, 0),
                        Rotation = 90
                    }
                })
            })
        }
    }))
end
