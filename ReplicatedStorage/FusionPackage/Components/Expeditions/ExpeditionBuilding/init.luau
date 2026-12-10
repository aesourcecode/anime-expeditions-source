local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    GrayStrokeBlock = require(Package.Components.Base.StyledBlock.GrayStroke),
    Menu = require(Package.Components.Base.Menu),
    Stroke = require(Package.Components.Base.Stroke),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    FlowLabel = require(Package.Components.Labels.FlowLabel),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    MapIsland = require(Package.Components.Decals.MapIsland),
    DirectionalSpecks = require(Package.Components.Effects.DirectionalSpecks),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    DarkGrayLabel = require(Package.Components.Labels.DarkGrayLabel),
    ExpeditionBuildingProcessor = require(Package.Components.Processors.Expeditions.ExpeditionBuilding)
}

type Properties = {
    Building: Fusion.UsedAs<string>?,
    Page: Fusion.UsedAs<string>?,
    OnClose: () -> (),
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- States
    local buildingStates = scope:ExpeditionBuildingProcessor(props)
    local selectedPage = scope:GetState("ExpeditionBuilding_Page", peek(props.Page) or "Home")
    local displayedPage = scope:Switch(buildingStates.HasBuilding)({
        [true] = selectedPage,
        [false] = "Construct"
    })
    local previewModel = scope:Computed(function(use, scope: typeof(scope))
        local building = use(buildingStates.Building)
        local _isUnlocked = use(buildingStates.HasBuilding)
        local buildingModel = Actions.GetExpeditionBuildingPreview(building)
        table.insert(scope, buildingModel)
        return buildingModel
    end)
    local cameraInitialCFrame = scope:AttributeOf(previewModel, "ViewportCamera")
    local cameraGoalCFrame = scope:Fallback(scope:AttributeOf(previewModel, "ViewportGoalCamera"), cameraInitialCFrame)

    local cameraTween = scope:TweenIntro(TweenInfo.new(24, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true))
    local cameraCFrame = scope:Lerp(cameraInitialCFrame, cameraGoalCFrame, cameraTween)
    local cameraFOV = scope:AttributeOf(previewModel, "ViewportFOV")

    -- Styling
    local _intro = scope:Intro(12)
    local gradient = buildingStates.Gradient

    local pageModule = scope:ChildOf(script.Pages, displayedPage)
    local pageContent = scope:Computed(function(use, scope: typeof(scope))
        local pageModule = use(pageModule)
        if not pageModule then
            return
        end

        local success, result = pcall(require, pageModule)
        if not success then
            warn(result)
            return
        end

        local pageConstructor = result
        local success, result = pcall(
            pageConstructor,
            scope,
            Utils.merge(props, {
                BuildingStates = buildingStates,
                Gradient = gradient
            })
        )
        if success then
            return result
        else
            warn(result)
        end
    end)

    -- Functions
    local function onUpgradeButtonActivated()
        local currentPage = peek(selectedPage)

        if currentPage == "Home" then
            selectedPage:set("Upgrade")
        elseif not Actions[`{currentPage}_Back`]() then
            selectedPage:set("Home")
        end
    end

    scope:Observer(buildingStates.Upgrade):onChange(function()
        selectedPage:set("Home")
    end)

    return scope:Menu({
        Size = scope:Computed(function(use, scope: typeof(scope))
            local building = use(props.Building)
            local hasBuilding = use(buildingStates.HasBuilding)

            if hasBuilding and (building == "Armory" or building == "QuestBoard") then
                return Constants.Size.Menu + UDim2.fromOffset(120, 0)
            end
            return Constants.Size.Menu
        end),
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        Title = scope:Switch(selectedPage)({
            Default = buildingStates.Name,
            Upgrade = "Upgrade Building",
            Construct = "Construct Building",
            RerollEquipment = "Reroll Equipment",
            ForgeEquipment = "Forge Equipment",
            ScrapEquipment = "Scrap Equipment"
        }),
        Gradient = gradient,
        LayoutOrder = props.LayoutOrder,
        ZIndex = props.ZIndex,
        Parent = props.Parent,

        OnClose = props.OnClose,

        HeaderChildren = {},

        [Children] = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            FillDirection = Enum.FillDirection.Horizontal,
            Padding = UDim.new(0, 12),

            [Children] = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 8),
                    PaddingBottom = UDim.new(0, 12),
                    PaddingLeft = UDim.new(0, 12),
                    PaddingRight = UDim.new(0, 12)
                },
                Left = scope:Block({
                    Size = UDim2.new(0, 400, 1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),

                    [Children] = {
                        Title = scope:GlowTextLabel({
                            AutomaticSize = Enum.AutomaticSize.XY,
                            Text = "Building Info",
                            TextSize = 20,
                            TextGradient = gradient,
                            GradientRotation = 90,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold)
                        }),
                        Content = scope:StyledBlock({
                            Size = UDim2.fromScale(1, 1),
                            AutomaticSize = Enum.AutomaticSize.None,
                            Padding = UDim.new(0, 8),
                            LayoutOrder = 10,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, -4)
                                },
                                Header = scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,

                                    [Children] = {
                                        Type = scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = scope:Output(string.format, "%s Structure", buildingStates.Type),
                                            TextSize = 20,
                                            TextTransparency = 0.25,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                                            TextWrapped = true,
                                            LayoutOrder = 10
                                        }),
                                        Name = scope:StyledTextLabel({
                                            Size = UDim2.fromScale(1, 0),
                                            AutomaticSize = Enum.AutomaticSize.Y,
                                            Text = buildingStates.Name,
                                            TextSize = 32,
                                            TextXAlignment = Enum.TextXAlignment.Left,
                                            TextWrapped = true
                                        })
                                    }
                                }),
                                Preview = scope:DarkGrayBlock({
                                    Size = UDim2.fromScale(1, 1),
                                    AutomaticSize = Enum.AutomaticSize.None,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Center,
                                    VerticalAlignment = Enum.VerticalAlignment.Center,
                                    LayoutOrder = 10,

                                    Content = {
                                        scope:New "ViewportFrame" {
                                            Size = UDim2.fromScale(1, 1),
                                            Ambient = Colors.Gray:Lerp(Colors.Orange, 0.25),
                                            LightColor = Colors.White,
                                            LightDirection = Vector3.new(0, -2, -2),
                                            BackgroundColor3 = Colors.Black,
                                            BackgroundTransparency = 1,
                                            CurrentCamera = scope:New "Camera" {
                                                CFrame = scope:Fallback(cameraCFrame, CFrame.identity),
                                                FieldOfView = scope:Fallback(cameraFOV, 32)
                                            },

                                            [Children] = {
                                                previewModel,

                                                scope:New "UIGradient" {
                                                    Transparency = NumberSequence.new({
                                                        NumberSequenceKeypoint.new(0, 1),
                                                        NumberSequenceKeypoint.new(0.25, 0),
                                                        NumberSequenceKeypoint.new(0.75, 0),
                                                        NumberSequenceKeypoint.new(1, 1)
                                                    }),
                                                    Rotation = 90
                                                }
                                            }
                                        }
                                    },

                                    [Children] = scope:New "UIFlexItem" {
                                        FlexMode = Enum.UIFlexMode.Fill
                                    }
                                }),
                                Description = scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = buildingStates.Description,
                                    TextSize = 18,
                                    TextTransparency = 0.25,
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    TextWrapped = true,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    LayoutOrder = 20
                                })
                            },
                            [Children] = scope:New "UIFlexItem" {
                                FlexMode = Enum.UIFlexMode.Fill
                            }
                        }),
                        UpgradeInfo = scope:Computed(function(use, scope: typeof(scope))
                            if use(buildingStates.HasBuilding) then
                                return {
                                    Upgrade = scope:DarkGrayLabel({
                                        Label = "Building Level",
                                        Text = scope:Output(
                                            string.format,
                                            `{Utils.weight(Utils.transparency("%i", 0), "ExtraBold")} / %i`,
                                            buildingStates.Upgrade,
                                            buildingStates.MaxUpgrade
                                        ),
                                        TextTransparency = 0.25,
                                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                        LayoutOrder = 50
                                    }),
                                    UpgradeButton = scope:PrimaryButton({
                                        Size = UDim2.new(1, 0, 0, 64),
                                        Text = scope:Switch(selectedPage)({
                                            Default = "Back",
                                            Home = scope:Switch(buildingStates.IsMaxed)({
                                                [false] = "Upgrade Building",
                                                [true] = "Building Maxed"
                                            })
                                        }),
                                        TextSize = 24,
                                        Color = scope:Switch(selectedPage)({
                                            Default = Colors.Gray,
                                            Home = Colors.AnniversaryBlue
                                        }),
                                        Disabled = scope:Switch(selectedPage)({
                                            Home = buildingStates.IsMaxed
                                        }),
                                        LayoutOrder = 100,

                                        [OnEvent("Activated")] = onUpgradeButtonActivated
                                    })
                                }
                            end
                        end)
                    }
                }),
                Right = scope:Block({
                    Size = UDim2.fromScale(0, 1),
                    AutomaticSize = Enum.AutomaticSize.None,
                    Padding = UDim.new(0, 8),
                    LayoutOrder = 10,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        pageContent
                    }
                })
            }
        })
    })
end
