local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local Keys = require(Package.Keys)
local Shared = require(Package.Shared)
local State = require(Package.State)
local Utils = require(Package.Utils)
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PrimaryButton = require(Package.Components.Base.PrimaryButton)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    DarkGrayButton = require(Package.Components.Base.Button.DarkGrayButton),
    DarkIconButton = require(Package.Components.Base.Button.DarkIcon),
    StyledScrollingFrame = require(Package.Components.Base.ScrollingFrame.StyledBase),
    VirtualScroller = require(Package.Components.Base.VirtualScroller),
    RewardScroller = require(Package.Components.Base.VirtualScroller.Rewards),
    BlackVirtualScroller = require(Package.Components.Base.VirtualScroller.Black),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    Block = require(Package.Components.Base.Block),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    ThemedBlock = require(Package.Components.Base.StyledBlock.Themed),
    Stroke = require(Package.Components.Base.Stroke),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    GlowTextLabel = require(Package.Components.Base.StyledTextLabel.Glow),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    GrayLabel = require(Package.Components.Tooltips.AssetTooltip.Unit.GrayLabel),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    GameMapProcessor = require(Package.Components.Processors.GameMap),
    DropdownActionsPrompt = require(Package.Components.Prompts.DropdownWindow.Actions),
    ConfirmationPrompt = require(Package.Components.Prompts.Confirmation),
    TextInputPrompt = require(Package.Components.Prompts.Text)
}

type Properties = PrimaryButton.Properties & {
    PresetIndex: Fusion.UsedAs<number>?,
    PresetData: Fusion.UsedAs<{}>?,
    OnAction: ((string, ...any) -> any)?
}

local DefaultProperties: Properties = {
    Size = UDim2.new(1, 0, 0, 56),
    TextSize = 18,
    TextWrapped = false,
    TextTruncate = Enum.TextTruncate.AtEnd,
    Gradient = Colors.Gradients.BrightPurple
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    -- States
    local autoPlayInfo = Dependencies.Information.AutoPlayUtils
    local presetData = props.PresetData or scope:TKeyOf(Shared.AutoPlayPresets, { props.PresetIndex }, {})
    local name = scope:TKeyOf(presetData, { "Name" })

    -- Styling
    local _deviceScale = scope:DeviceScale()
    local _intro = scope:Intro(12)
    local gradient = props.Gradient

    -- Functions
    local function dispatch(action: string, ...: any)
        if props.OnAction then
            return props.OnAction(action, ...)
        end
        return Actions[action](...)
    end
    local function onEquip()
        dispatch("AutoPlay_SelectPreset", peek(props.PresetIndex))
    end

    local function onRename()
        local promptScope = scope.scoped(Fusion, State, Components)

        table.insert(
            scope:TextInputPrompt({
                Title = promptScope:Computed(function(use)
                    local presetIndex = use(props.PresetIndex) or 1
                    return `Rename Preset #{presetIndex}`
                end),
                Text = "What would you like to rename this preset to?",
                SubText = promptScope:Computed(function(use)
                    local name = use(name)
                    return `(Current Name: {name})`
                end),
                AcceptText = "Rename",
                OnAccept = function(text: string)
                    dispatch("AutoPlay_RenamePreset", peek(props.PresetIndex), text)
                end,
                OnCancel = function() end
            }),
            promptScope
        )
    end

    local function onDuplicate()
        dispatch("AutoPlay_DuplicatePreset", peek(props.PresetIndex))
    end

    local function onDelete()
        scope:ConfirmationPrompt({
            Title = "Delete Confirmation",
            Text = "Are you sure you would like to delete this preset?",
            SubText = Utils.transparency(Utils.color("You will NOT be able to undo this action!", Colors.Red), 0),

            DeclineText = "Delete",
            OnDecline = function(text: string)
                dispatch("AutoPlay_DeletePreset", peek(props.PresetIndex))
            end,
            OnCancel = function() end
        })
    end

    local function onManagePreset(presetIndex: number)
        scope:DropdownActionsPrompt({
            Actions = {
                {
                    Text = "Rename",
                    Gradient = Colors.Gradients.Grey,
                    Icon = Images.Icons_26px.Edit,
                    OnActivated = onRename
                },
                {
                    Text = "Duplicate",
                    Gradient = Colors.Gradients.Grey,
                    Icon = Images.Icons_26px.Download,
                    OnActivated = onDuplicate
                },
                {
                    Text = "Delete",
                    Gradient = Colors.Gradients.Grey,
                    Icon = Images.Icons_26px.Trash,
                    OnActivated = onDelete
                }
            }
            -- Constructor = Components.DarkGrayButton,
        })
    end

    return scope:PrimaryButton(Utils.merge(props, {
        Text = name,
        Selected = props.Selected,
        Outlined = props.Selected,
        Gradient = scope:Switch(props.Selected)({
            Default = Colors.Gradients.Grey,
            [true] = gradient
        }),

        [Keys.Tooltip] = name,
        [OnEvent("Activated")] = onEquip,

        Content = {
            scope:DarkIconButton({
                Icon = Images.Icons_26px.More,
                LayoutOrder = 100,

                [Keys.Tooltip] = "Manage Preset",
                [Keys.TooltipPosition] = Vector2.new(0.5, 0),

                [OnEvent("Activated")] = onManagePreset
            })
        }
    }))
end
