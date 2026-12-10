local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local Keys = require(Package.Keys)
local PartyTeamPreview = require(game.ReplicatedStorage.Shared.PartyTeamPreview)
local State = require(Package.State)
local Children = Fusion.Children
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block),
    Tooltip = require(Package.Components.Tooltips.Base),
    DarkTag = require(Package.Components.Labels.DarkTag),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Slot = require(Package.Components.Base.Slot)
}

export type Properties = {
    DisplayName: Fusion.UsedAs<string>,
    Username: Fusion.UsedAs<string>,
    Team: Fusion.UsedAs<PartyTeamPreview.Team?>,
    Columns: Fusion.UsedAs<number>?,
    UIScale: Fusion.UsedAs<number>?
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Team data
    local slots = scope:KeyOf(props.Team, "Slots")
    local columns = scope:Fallback(props.Columns, 6)
    local slotCount = scope:Computed(function(use)
        local team = use(props.Team)
        return if team then team.MaxSlots else 0
    end)
    local hasUnits = scope:IsFilled(slots)
    local countLabel = scope:Computed(function(use)
        local team = use(props.Team)
        if not team then
            return "Unavailable"
        end

        local count = 0
        for index = 1, team.MaxSlots do
            if team.Slots[tostring(index)] then
                count += 1
            end
        end
        return `{count} / {team.MaxSlots}`
    end)

    -- Native tooltip framing and device scale.
    return scope:Tooltip({
        Name = "PartyMemberCard",
        Size = scope:Computed(function(use)
            return UDim2.fromOffset(use(columns) * 112 + 32, 0)
        end),
        AutomaticSize = Enum.AutomaticSize.Y,
        ItemPadding = UDim.new(0, 16),
        UIScale = props.UIScale,
        Gradient = Colors.Gradients.Play,
        Title = props.DisplayName,
        TitleTextSize = 26,
        Subtitle = scope:Computed(function(use)
            return `@{use(props.Username)}`
        end),
        SubtitleGradient = ColorSequence.new(Colors.Gray),

        Content = {
            Team = scope:Block({
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                Padding = UDim.new(0, 12),
                LayoutOrder = 1,

                [Children] = {
                    Header = scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        FillDirection = Enum.FillDirection.Horizontal,
                        VerticalAlignment = Enum.VerticalAlignment.Center,
                        Padding = UDim.new(0, 12),
                        LayoutOrder = 1,

                        [Children] = {
                            scope:StyledTextLabel({
                                AutomaticSize = Enum.AutomaticSize.XY,
                                Text = "Equipped Team",
                                TextSize = 20,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = 1,

                                [Children] = scope:New "UIFlexItem" {
                                    FlexMode = Enum.UIFlexMode.Fill
                                }
                            }),
                            scope:DarkTag({
                                Name = "TeamCount",
                                Text = countLabel,
                                TextSize = 18,
                                TextGradient = Colors.Gradients.Play,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                LayoutOrder = 2
                            })
                        }
                    }),
                    Slots = scope:Computed(function(use, scope: typeof(scope))
                        if not use(hasUnits) then
                            return scope:StyledTextLabel({
                                Size = UDim2.fromScale(1, 0),
                                AutomaticSize = Enum.AutomaticSize.Y,
                                Text = if use(props.Team)
                                    then "No units equipped"
                                    else "This member's team is unavailable.",
                                TextSize = 20,
                                TextColor3 = Colors.Gray,
                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                TextWrapped = true,
                                TextXAlignment = Enum.TextXAlignment.Left,
                                LayoutOrder = 2
                            })
                        end

                        local columnCount = use(columns)
                        return scope:Block({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 20),
                            LayoutOrder = 2,

                            [Children] = {
                                scope:New "UIPadding" {
                                    PaddingLeft = UDim.new(0, 6),
                                    PaddingRight = UDim.new(0, 6),
                                    PaddingTop = UDim.new(0, 6),
                                    PaddingBottom = UDim.new(0, 12)
                                },
                                scope:ForPairs(
                                    table.create(math.ceil(use(slotCount) / columnCount), true),
                                    function(use, scope: typeof(scope), row: number)
                                        local children = {}
                                        for column = 1, columnCount do
                                            local index = (row - 1) * columnCount + column
                                            if index > use(slotCount) then
                                                break
                                            end

                                            children[column] = scope:Hydrate(scope:Slot({
                                                Size = UDim2.fromOffset(100, 100),
                                                LayoutOrder = column,
                                                AssetType = "Unit",
                                                Data = scope:KeyOf(slots, tostring(index)),
                                                DisplayType = "Inventory",
                                                SlotNumber = index,
                                                Interactable = false,
                                                Active = false,

                                                [Keys.Tooltip] = false
                                            })) {
                                                Name = `TeamSlot{index}`
                                            }
                                        end

                                        return row,
                                            scope:Block({
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                Padding = UDim.new(0, 12),
                                                LayoutOrder = row,

                                                [Children] = children
                                            })
                                    end
                                )
                            }
                        })
                    end)
                }
            })
        }
    })
end
