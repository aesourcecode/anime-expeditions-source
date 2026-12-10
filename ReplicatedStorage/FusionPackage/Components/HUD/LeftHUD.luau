local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local TutorialHUD = require(ReplicatedStorage.Shared.Information.TutorialHUD)

local Actions = require(Package.Actions)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek
local innerScope = Fusion.innerScope

local Block = require(Package.Components.Base.Block)
local Components = {
    Frame = require(Package.Components.Base.Frame),
    Block = require(Package.Components.Base.Block),
    Sizeless = require(Package.Components.Base.Sizeless),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    MenuButton = require(Package.Components.Base.Button.MenuButton),
    SmallMenuButton = require(Package.Components.Base.Button.MenuButton.Small),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    KeyLabel = require(Package.Components.Labels.Key),
    PinnedObjectives = require(Package.Components.HUD.PinnedObjectives),
    TimedBundleButton = require(Package.Components.HUD.TimedBundleButton),
    TutorialStep = require(Package.Components.Processors.TutorialStep)
}

type Properties = Block.Properties & {}

local DefaultProperties: Properties = {
    Size = UDim2.new(0, 400, 1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    Position = UDim2.fromScale(0, 1),
    AnchorPoint = Vector2.new(0, 1),
    FillDirection = Enum.FillDirection.Vertical,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 24)
}

local function LeftGameHUD(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    return scope:Block({
        Size = UDim2.fromScale(1, 0),
        AutomaticSize = Enum.AutomaticSize.None,
        HorizontalAlignment = Enum.HorizontalAlignment.Left,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        Padding = UDim.new(0, 12),

        [Children] = {
            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            scope:PinnedObjectives({})
        }
    })
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local deviceScale = scope:DeviceScale()
    local preferredInput = scope:PreferredInput()
    local guiInset = scope:GuiInset()
    local _displaySize = scope:DisplaySize()

    local _isUnitManagementAllowed = scope:KeyOf(Dependencies.HotbarState, "UnitManagement")
    local _isTouchInput = scope:IsEqual(preferredInput, Enum.PreferredInput.Touch)
    local tutorialStep = scope:TutorialStep()

    local gamemode = scope:KeyOf(Dependencies.GameState, "Parameters", "Gamemode")
    local gamemodeDirectory = scope:ChildOf(Package.Components.Gamemodes, gamemode)
    local contentConstructor = scope:Fallback(scope:ChildOf(gamemodeDirectory, "LeftHUD"), LeftGameHUD)

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIPadding" {
                PaddingTop = scope:Computed(function(use, scope: typeof(scope))
                    local guiInset = use(guiInset) or Vector2.zero
                    return UDim.new(0, guiInset.Y)
                end)
            },
            scope:Block({
                Size = scope:Computed(function(use, scope: typeof(scope))
                    local deviceScale = use(deviceScale)
                    return UDim2.new(0, 400 * deviceScale, 1, 0)
                end),
                AutomaticSize = Enum.AutomaticSize.None,
                FillDirection = Enum.FillDirection.Vertical,
                HorizontalAlignment = Enum.HorizontalAlignment.Left,
                VerticalAlignment = Enum.VerticalAlignment.Center,
                Padding = UDim.new(0, 16),

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIScale" {
                        Scale = deviceScale
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 16),
                        PaddingBottom = scope:Switch(preferredInput)({
                            Default = UDim.new(0, 16),
                            [Enum.PreferredInput.Touch] = UDim.new(0, 160)
                        })
                        -- PaddingBottom = UDim.new(0, 16),
                    },
                    Lobby = scope:Computed(function(use, scope: typeof(scope))
                        if use(Shared.IsInGame) then
                            return
                        end

                        local menuButtons = scope:Computed(function(use, scope: typeof(scope))
                            local tutorialStep = use(tutorialStep)
                            local reopenMenu = use(Shared.TutorialReopenMenu)
                            local output = {}

                            for _, menu in
                                {
                                    "Shop",
                                    "UnitInventory",
                                    "ItemInventory",
                                    "Quests",
                                    "Summon",
                                    "Areas",
                                    "Play",
                                    "Events"
                                }
                            do
                                if TutorialHUD.IsRevealed(tutorialStep, menu) or menu == reopenMenu then
                                    table.insert(output, menu)
                                end
                            end
                            return output
                        end)

                        return scope:Block({
                            Size = UDim2.fromOffset(200 + 12, 0),
                            AutomaticSize = Enum.AutomaticSize.None,
                            HorizontalAlignment = Enum.HorizontalAlignment.Left,
                            VerticalAlignment = Enum.VerticalAlignment.Center,
                            Padding = UDim.new(0, 12),

                            [Children] = {
                                scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                },
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 8),
                                    PaddingBottom = scope:Switch(preferredInput)({
                                        Default = UDim.new(),
                                        [Enum.PreferredInput.Touch] = UDim.new(0, 160)
                                    })
                                },
                                scope:Block({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    FillDirection = Enum.FillDirection.Horizontal,
                                    HorizontalAlignment = Enum.HorizontalAlignment.Left,
                                    Padding = UDim.new(0, 12),
                                    Wraps = true,

                                    [Children] = {
                                        MenuButtons = scope:ForPairs(menuButtons, function(
                                            use,
                                            scope: typeof(scope),
                                            index: number,
                                            menu: string
                                        )
                                            return index,
                                                scope:MenuButton({
                                                    Menu = menu,
                                                    LayoutOrder = index,
                                                    OnActivated = function()
                                                        if peek(Shared.TutorialReopenMenu) == menu then
                                                            Actions.ReopenTutorialMenu()
                                                        elseif menu == "Summon" then
                                                            Actions.TeleportToArea(menu)
                                                        else
                                                            Actions.ToggleMenu(menu)
                                                        end
                                                    end
                                                })
                                        end),
                                        scope:Sizeless({
                                            [Children] = {
                                                scope:Block({
                                                    Size = UDim2.fromScale(1, 0),
                                                    AutomaticSize = Enum.AutomaticSize.Y,
                                                    Position = UDim2.fromOffset(0, -24),
                                                    AnchorPoint = Vector2.yAxis,

                                                    [Children] = scope:Computed(function(use, scope: typeof(scope))
                                                        if TutorialHUD.IsRevealed(use(tutorialStep), "TimedBundle") then
                                                            return scope:TimedBundleButton({})
                                                        end
                                                    end)
                                                })
                                            }
                                        })
                                    }
                                })
                            }
                        })
                    end),
                    Game = scope:Computed(function(use, scope: typeof(scope))
                        if not use(Shared.IsInGame) then
                            return
                        end

                        return scope:Construct(contentConstructor, {
                            LayoutOrder = 100
                        })
                    end)
                }
            })
        }
    }))
end
