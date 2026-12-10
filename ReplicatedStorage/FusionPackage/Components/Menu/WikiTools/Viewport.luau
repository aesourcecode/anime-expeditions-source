local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local Block = require(Package.Components.Base.Block)
local Components = {
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    FilterButton = require(Package.Components.Base.PrimaryButton.Filters),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    ParameterInputs = require(Package.Components.Base.ParameterInputs),
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    DarkGrayScrollingFrame = require(Package.Components.Base.ScrollingFrame.DarkGray),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    LockCamera = require(Package.Components.Camera.LockCamera),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData),
    ViewAssetPrompt = require(Package.Components.Prompts.ViewAsset),
    WikiViewportPrompt = require(Package.Components.Prompts.WikiViewport)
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
    Transformation = nil,
    Shiny = false,
    BackgroundColor3 = Colors.Black,
    Brightness = 1,
    ViewportSize = 320,
    AnimationSpeed = 1,
    AnimationTimePosition = 0,
    EffectsEnabled = true,
    EffectPauseTime = 0,
    Filters = nil
}

const TRANSFORMATIONS = {
    Gohan = {
        GohanTransformation = "Transformation"
    },
    GohanEVO = {
        GohanTransformation = "Transformation"
    },
    GohanBallinSkin = {
        GohanBallinTransformation = "Transformation"
    },
    GohanMangaSkin = {
        GohanMangaTransformation = "Transformation"
    },

    GokuSS1 = {
        GokuSS1Transformation = "Transformation"
    },
    GokuSS1EVO = {
        GokuSS1Transformation = "Transformation"
    },
    GokuSS1BallinSkin = {
        GokuSS1BallinTransformation = "Transformation"
    },

    Trunks = {
        TrunksTransformation = "Transformation"
    },
    TrunksEVO = {
        TrunksTransformation = "Transformation"
    },
    TrunksBallinSkin = {
        TrunksBallinTransformation = "Transformation"
    },

    Vegeta = {
        VegetaTransformation = "Transformation"
    },
    VegetaEVO = {
        VegetaTransformation = "Transformation"
    },
    VegetaBallinSkin = {
        VegetaBallinTransformation = "Transformation"
    },

    Cell = {
        MiniCell = "Mini",
        SemiPerfectCell = "SemiPerfect",
        PerfectCell = "Perfect"
    },
    CellEVO = {
        MiniCell = "Mini",
        SemiPerfectCell = "SemiPerfect",
        PerfectCell = "Perfect"
    },
    CellBallinSkin = {
        MiniCell = "Mini",
        SemiPerfectCellBallin = "SemiPerfect",
        PerfectCellBallin = "Perfect"
    }
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local selectedAsset = scope:Value()
    local searchText = scope:Value()
    local filters = scope:Value(persistentData.Filters)

    local parameterValues = scope:Value(persistentData)
    local isShiny = scope:KeyOf(parameterValues, "Shiny")

    local assetList = scope:Computed(function(use, scope: typeof(scope))
        local assets = Dependencies.Information.Assets
        local isShiny = use(isShiny)
        local output = {}

        for assetName, assetInfo in assets do
            output[assetName] = {
                Asset = assetName,
                Shiny = isShiny
            }
        end
        return output
    end)
    local selectedData = scope:KeyOf(assetList, selectedAsset)
    local assetStates = scope:AssetDataProcessor({
        Data = selectedData
    })

    table.insert(scope, function()
        persistentData.Filters = peek(filters)
    end)

    -- Parameters
    local parameters = scope:Computed(function(use, scope: typeof(scope))
        local output = {
            {
                Parameter = "Shiny",
                InputType = "Toggle"
            },
            {
                Parameter = "BackgroundColor3",
                DisplayName = "Background Color",
                InputType = "Color"
            },
            {
                Parameter = "Brightness",
                InputType = "Slider",
                Min = 0,
                Max = 3,
                Step = 0.1
            },
            {
                Parameter = "ViewportSize",
                DisplayName = "Viewport Size",
                InputType = "Slider",
                DragUpdates = true,
                Min = 0,
                Max = 1000,
                Step = 1
            },
            {
                Parameter = "AnimationSpeed",
                DisplayName = "Animation Speed",
                InputType = "Slider",
                DragUpdates = true,
                Min = 0,
                Max = 2,
                Step = 0.01
            },
            {
                Parameter = "AnimationTimePosition",
                DisplayName = "Animation Position",
                InputType = "Slider",
                DragUpdates = true,
                Min = 0,
                Max = 30,
                Step = 0.01
            },
            {
                Parameter = "EffectsEnabled",
                DisplayName = "Effects Enabled",
                InputType = "Toggle"
            },
            {
                Parameter = "EffectPauseTime",
                DisplayName = "Effect Pause Time",
                InputType = "Slider",
                Min = 0,
                Max = 10,
                Step = 0.1
            }
        }

        local assetName = use(assetStates.Asset)
        local transformations = TRANSFORMATIONS[assetName]
        if transformations then
            local options = Utils.Table.Keys(transformations)
            table.sort(options)
            table.insert(options, 1, "None")

            table.insert(output, 1, {
                Parameter = "Transformation",
                InputType = "Dropdown",
                Options = options,
                DisplayNames = transformations
            })
        end
        return output
    end)

    -- Styling
    local gradient = props.Gradient

    -- Lighting Preset
    local initialLighting = Actions.FireNode("GET_LIGHTING", "InvokeSelf")
    Actions.FireNode("CHANGE_LIGHTING", "FireSelf", "Wiki")
    scope:LockCamera(CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 1000, 0)))

    table.insert(scope, function()
        Actions.FireNode("CHANGE_LIGHTING", "FireSelf", initialLighting)
    end)

    -- Functions
    local function onParameterChanged(parameter: string, newValue: any)
        local data = peek(parameterValues)

        if newValue == "None" then
            newValue = nil
        end
        data[parameter] = newValue
        parameterValues:set(data)
    end
    local function onDisplayAsset()
        scope:ViewAssetPrompt({
            Data = selectedData,
            Transformation = scope:KeyOf(parameterValues, "Transformation"),
            AnimationSpeed = scope:KeyOf(parameterValues, "AnimationSpeed"),
            AnimationTimePosition = scope:KeyOf(parameterValues, "AnimationTimePosition"),
            GreenScreenColor = scope:KeyOf(parameterValues, "BackgroundColor3"),
            EffectPauseTime = scope:KeyOf(parameterValues, "EffectPauseTime"),
            AssetAura = scope:KeyOf(parameterValues, "EffectsEnabled"),
            Brightness = scope:KeyOf(parameterValues, "Brightness"),
            GreenScreen = true,
            PlayerPreview = true,
            RarityAura = false,
            Interface = false,
            Settings = true,
            Intro = 1
        })
    end
    scope:WikiViewportPrompt({
        Data = selectedData,
        Transformation = scope:KeyOf(parameterValues, "Transformation"),
        ViewportSize = scope:KeyOf(parameterValues, "ViewportSize"),
        BackgroundColor3 = scope:KeyOf(parameterValues, "BackgroundColor3"),
        AnimationSpeed = scope:KeyOf(parameterValues, "AnimationSpeed"),
        AnimationTimePosition = scope:KeyOf(parameterValues, "AnimationTimePosition")
    })

    scope:Observer(selectedAsset):onChange(function()
        onParameterChanged("Transformation", "None")
    end)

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
                            }),
                            scope:FilterButton({
                                Size = UDim2.fromOffset(160, 0),
                                Filters = filters,
                                FilterType = "WikiAsset",
                                Gradient = gradient,
                                StackOrder = 2,
                                LayoutOrder = 10,

                                [Children] = scope:New "UIFlexItem" {
                                    ItemLineAlignment = Enum.ItemLineAlignment.Stretch
                                }
                            })
                        }
                    }),
                    Content = scope:DarkGrayVirtualGrid({
                        Size = UDim2.fromScale(1, 1),
                        AutomaticSize = Enum.AutomaticSize.None,
                        BackgroundTransparency = 1,
                        FillDirection = Enum.FillDirection.Horizontal,
                        ScrollingFrameConstructor = Components.AssetGrid,
                        Assets = assetList,
                        Filters = filters,
                        Selection = selectedAsset,
                        SearchText = searchText,
                        LayoutOrder = 10,

                        SlotContentConstructor = function(scope: typeof(scope), assetStates: AssetDataProcessor.State)
                            local update = scope:KeyOf(assetStates.Info, "Update")

                            return {
                                Content = scope:StyledTextLabel({
                                    AutomaticSize = Enum.AutomaticSize.XY,
                                    Position = UDim2.fromOffset(12, 8),
                                    Text = scope:Computed(function(use)
                                        local assetType = use(assetStates.DisplayType)
                                        local update = use(update)
                                        if update then
                                            return `{assetType}\n{update}`
                                        end
                                        return assetType
                                    end),
                                    TextSize = 16,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    StrokeTransparency = 0.5,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                    ZIndex = 1000
                                })
                            }
                        end,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    })
                }
            }),
            Right = scope:StyledBlock({
                Size = UDim2.new(0, 420, 1, 0),
                AutomaticSize = Enum.AutomaticSize.None,
                HorizontalAlignment = Enum.HorizontalAlignment.Center,
                Padding = UDim.new(0, 12),
                LayoutOrder = 10,

                Content = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    Label = scope:DarkGrayBlock({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 10,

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
                                Text = "Viewport Properties",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                            })
                        }
                    }),
                    scope:ParameterInputs({
                        Parameters = parameters,
                        Output = parameterValues,
                        Gradient = gradient,
                        LayoutOrder = 20,

                        OnParameterChanged = onParameterChanged,

                        [Children] = scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        }
                    }),
                    scope:PrimaryButton({
                        Size = UDim2.new(1, 0, 0, 64),
                        Text = "Display Asset",
                        TextSize = 24,
                        Gradient = Colors.Gradients.Green,
                        LayoutOrder = 100,

                        [OnEvent("Activated")] = onDisplayAsset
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
