local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Fusion = require("@packages/Fusion")
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local StyledBlock = require(Package.Components.Base.StyledBlock)
local Components = {
    PinnedObjectives = require(Package.Components.HUD.PinnedObjectives),
    SettingProcessor = require(Package.Components.Processors.Setting),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    Frame = require(Package.Components.Base.Frame),
    Stroke = require(Package.Components.Base.Stroke),
    Block = require(Package.Components.Base.Block),
    Container = require(Package.Components.Base.Container),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    ScrollingFrame = require(Package.Components.Base.ScrollingFrame),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    AssetIcon = require(Package.Components.Icons.AssetIcon),
    ProgressBar = require(Package.Components.Gamemodes.Expedition.ProgressBar),
    GamemodeProcessor = require(Package.Components.Gamemodes.Expedition.GamemodeProcessor),
    SetHUDLabel = require(Package.Components.Gamemodes.Expedition.Set.SetHUDLabel)
}

type Properties = StyledBlock.Properties & {
    [any]: any
}
local DefaultProperties: Properties = {
    Size = UDim2.fromScale(1, 0),
    AutomaticSize = Enum.AutomaticSize.None,
    HorizontalAlignment = Enum.HorizontalAlignment.Left,
    VerticalAlignment = Enum.VerticalAlignment.Center
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local gamemodeStates = scope:GamemodeProcessor()
    local displaySetting = scope:SettingProcessor("DisplayPinnedObjectives")
    local isPinnedObjectivesEnabled = scope:Fallback(scope:GetState("PinnedObjectivesEnabled"), displaySetting.Value)
    local _isAtCheckpoint = scope:IsEqual(gamemodeStates.Status, "Checkpoint")

    -- Sets
    local orderedSets = scope:Computed(function(use, scope: typeof(scope))
        local setCounts = use(gamemodeStates.SetCounts) or {}
        local output = {}

        for set, upgrades in setCounts do
            table.insert(output, set)
        end
        table.sort(output, function(a, b)
            local countA, countB = setCounts[a], setCounts[b]
            if countA ~= countB then
                return countA > countB
            end
            return a < b
        end)
        return output
    end)

    -- Styling
    local _intro = scope:Intro(12)

    -- Functions

    return scope:Block(Utils.merge(props, {
        [Children] = {
            props[Children],

            scope:New "UIFlexItem" {
                FlexMode = Enum.UIFlexMode.Fill
            },
            scope:PinnedObjectives({}),

            Sets = scope:Computed(function(use, scope: typeof(scope))
                if use(isPinnedObjectivesEnabled) then
                    return
                end

                return scope:Container({
                    Constructor = function(scope: typeof(scope), content: Fusion.Child)
                        local contentSize = scope:Value()
                        local deviceScale = scope:DeviceScale()
                        local _viewportSize = scope:ViewportSize()
                        local size = scope:Computed(function(use, scope: typeof(scope))
                            local contentSize = use(contentSize) or Vector2.one
                            local deviceScale = use(deviceScale) or 1
                            local displaySize = use(Shared.DisplaySize)

                            local maxHeight = if displaySize == Enum.DisplaySize.Small then 200 else 400
                            local clampedHeight = math.min(contentSize.Y / deviceScale, maxHeight)
                            return UDim2.new(1, 0, 0, clampedHeight)
                        end)

                        return scope:StyledScrollingFrame({
                            Size = size,
                            ScrollBarThickness = 0,
                            ScrollBarImageTransparency = 1,
                            ScrollBarInset = UDim.new(),
                            Padding = UDim.new(0, 16),
                            PaddingLeft = UDim.new(0, 16),
                            PaddingRight = UDim.new(0, 16),
                            Intro = 1,

                            [Out("AbsoluteContentSize")] = contentSize,

                            Content = {
                                PaddingTop = scope:Frame({
                                    LayoutOrder = -100
                                }),
                                PaddingBottom = scope:Frame({
                                    LayoutOrder = 100
                                }),
                                content
                            },
                            Styling = {
                                scope:Frame({
                                    Size = UDim2.fromScale(0.75, 1),
                                    BackgroundTransparency = 0.5,
                                    BackgroundColor3 = Colors.Black,

                                    [Children] = {
                                        scope:New "UICorner" {
                                            CornerRadius = Constants.CornerRadius.Menu
                                        },
                                        scope:New "UIGradient" {
                                            Transparency = NumberSequence.new(0, 1)
                                        },
                                        scope:Stroke({
                                            Thickness = 2,
                                            Inset = 2,
                                            Transparency = 0.75,
                                            CornerRadius = Constants.CornerRadius.Menu,

                                            [Children] = scope:New "UIGradient" {
                                                Transparency = NumberSequence.new(0, 1)
                                            }
                                        })
                                    }
                                })
                            }
                        })
                    end,
                    Content = scope:ForPairs(
                        scope:StableKeys(orderedSets),
                        function(use, scope: typeof(scope), index: number)
                            local set = scope:KeyOf(orderedSets, index)

                            return index,
                                scope:SetHUDLabel({
                                    Set = set,
                                    LayoutOrder = index
                                })
                        end
                    )
                })
            end)
        }
    }))
end
