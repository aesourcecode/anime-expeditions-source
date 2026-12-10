local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local SessionRewards = require(ReplicatedStorage.Shared.SessionRewards)
local State = require(Package.State)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local Components = {
    Menu = require(Package.Components.Base.Menu),
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TextBox = require(Package.Components.Base.TextBox),
    VirtualGrid = require(Package.Components.Base.VirtualGrid),
    RewardSlot = require(Package.Components.Base.Slot.Reward),
    RewardProcessor = require(Package.Components.Processors.Reward)
}

export type RewardState = {
    Asset: Fusion.UsedAs<string>,
    Amount: Fusion.UsedAs<number>,
    Shiny: Fusion.UsedAs<boolean?>
}

export type ViewModel = {
    Keys: Fusion.UsedAs<{ [string]: string }>,
    ReadReward: (scope: Fusion.Scope, key: Fusion.UsedAs<string>) -> RewardState
}

export type Properties = {
    Data: ViewModel,
    DeviceScale: Fusion.UsedAs<number>?,
    OnClose: (() -> ())?,
    Parent: Instance?
}

local WIDTH = 1000
local HEIGHT = 660
local BODY_INSET = 20
local SLOT_SIZE = 130
local CELL_SIZE = 146
local BODY_FONT = Font.fromName("Montserrat", Enum.FontWeight.SemiBold)

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)

    -- Collection state
    local searchText = scope:Value("")
    local canvasPosition = scope:Value(Vector2.zero)
    local collectionSize = scope:Value(Vector2.zero)
    local deviceScale = props.DeviceScale or scope:DeviceScale()
    local effectiveScale = scope:Computed(function(use)
        local measuredWidth = use(collectionSize).X
        return if measuredWidth > 0 then measuredWidth / (WIDTH - BODY_INSET * 2) else use(deviceScale)
    end)

    -- This computation only depends on membership and search. Quantity updates bind
    -- directly to visible slots and never sort or rebuild the collection.
    local sortedKeys = scope:Computed(function(use)
        local search = string.lower(use(searchText))
        local names = {}
        local keys = {}
        for key in use(props.Data.Keys) or {} do
            local asset = SessionRewards.AssetFromKey(key)
            local info = Dependencies.Information:GetAsset(asset) or {}
            local name = string.lower(info.DisplayName or asset)
            local searchName = if key:match(":Shiny$") then "shiny " .. name else name
            if search == "" or searchName:find(search, 1, true) or string.lower(asset):find(search, 1, true) then
                names[key] = name
                table.insert(keys, key)
            end
        end
        table.sort(keys, function(left, right)
            if names[left] == names[right] then
                return left < right
            end
            return names[left] < names[right]
        end)
        return table.freeze(keys)
    end)
    local rewardCount = scope:Length(props.Data.Keys)
    local shownCount = scope:Length(sortedKeys)

    -- Callbacks
    local function onSearchChanged(text: string): string
        canvasPosition:set(Vector2.zero)
        return text
    end

    local function renderReward(rowScope, index)
        local key = rowScope:KeyOf(sortedKeys, index)
        local reward = props.Data.ReadReward(rowScope, key)
        local identity = rowScope:Computed(function(use)
            return {
                Asset = use(reward.Asset),
                Shiny = use(reward.Shiny)
            }
        end)
        local rewardStates = rowScope:RewardProcessor(identity)
        -- Keep metadata/model dependencies separate from the changing quantity.
        rewardStates.Amount = reward.Amount

        return rowScope:New "Frame" {
            Name = "RewardCell",
            Size = UDim2.fromOffset(CELL_SIZE, CELL_SIZE),
            BackgroundTransparency = 1,

            [Children] = rowScope:RewardSlot({
                Name = rowScope:Computed(function(use)
                    local name = use(rewardStates.DisplayName) or use(reward.Asset) or ""
                    return if use(reward.Shiny) then `Shiny {name}` else name
                end),
                Size = UDim2.fromOffset(SLOT_SIZE, SLOT_SIZE),
                Position = UDim2.fromScale(0.5, 0.5),
                AnchorPoint = Vector2.new(0.5, 0.5),
                RewardStates = rewardStates,
                HideChance = true,
                BypassesLimit = true
            })
        }
    end

    return scope:Menu({
        Name = "SessionRewards",
        Title = "Session Rewards",
        TitleTextSize = 30,
        HeaderIcon = Images.MenuIcons.ItemInventory,
        Size = UDim2.fromOffset(WIDTH, HEIGHT),
        Gradient = Colors.Gradients.BrightYellow,
        DeviceScale = deviceScale,
        Parent = props.Parent,
        OnClose = props.OnClose,

        HeaderChildren = scope:Block({
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            VerticalAlignment = Enum.VerticalAlignment.Center,

            [Children] = scope:TextBox({
                Name = "Search",
                Size = UDim2.new(1, 0, 0, 40),
                Text = searchText,
                TextSize = 18,
                PlaceholderText = "Search Rewards...",
                OnChange = onSearchChanged
            })
        }),

        [Children] = scope:Block({
            Name = "Content",
            Size = UDim2.fromScale(1, 1),
            AutomaticSize = Enum.AutomaticSize.None,
            Padding = UDim.new(0, 14),

            [Children] = {
                scope:New "UIPadding" {
                    PaddingTop = UDim.new(0, 18),
                    PaddingBottom = UDim.new(0, BODY_INSET),
                    PaddingLeft = UDim.new(0, BODY_INSET),
                    PaddingRight = UDim.new(0, BODY_INSET)
                },
                scope:DarkGrayBlock({
                    Name = "Summary",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Padding = UDim.new(0, 4),
                    LayoutOrder = 1,

                    Content = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 12),
                            PaddingBottom = UDim.new(0, 12),
                            PaddingLeft = UDim.new(0, 14),
                            PaddingRight = UDim.new(0, 14)
                        },
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = scope:Computed(function(use)
                                local count = use(rewardCount)
                                return `{count} Reward {if count == 1 then "Type" else "Types"} Earned`
                            end),
                            TextSize = 20,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            LayoutOrder = 1
                        }),
                        scope:StyledTextLabel({
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = "Total rewards received this session, including retries and auto rejoin.",
                            TextSize = 16,
                            FontFace = BODY_FONT,
                            TextColor3 = Color3.fromRGB(200, 200, 200),
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextWrapped = true,
                            LayoutOrder = 2
                        })
                    }
                }),
                scope:DarkGrayBlock({
                    Name = "Rewards",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.None,
                    LayoutOrder = 2,

                    [Children] = scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    Content = scope:New "Frame" {
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        [Out("AbsoluteSize")] = collectionSize,

                        [Children] = {
                            scope:VirtualGrid({
                                Name = "RewardGrid",
                                Size = UDim2.fromScale(1, 1),
                                BackgroundTransparency = 1,
                                ItemWidth = CELL_SIZE,
                                ItemHeight = CELL_SIZE,
                                ItemPadding = 8,
                                ItemCount = shownCount,
                                UIScale = effectiveScale,
                                CanvasPosition = canvasPosition,
                                ScrollingDirection = Enum.ScrollingDirection.Y,
                                ScrollBarThickness = 8,
                                ScrollBarImageColor3 = Colors.Gray,
                                ClipsDescendants = true,
                                RecycleCacheCount = 0,
                                MaxItemsPerFrame = 2,
                                BuildBudgetMs = 2,
                                RenderItem = renderReward,

                                [Children] = scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 12),
                                    PaddingBottom = UDim.new(0, 12),
                                    PaddingLeft = UDim.new(0, 12),
                                    PaddingRight = UDim.new(0, 12)
                                }
                            }),
                            scope:StyledTextLabel({
                                Name = "EmptyState",
                                Size = UDim2.new(1, -48, 0, 60),
                                Position = UDim2.fromScale(0.5, 0.5),
                                AnchorPoint = Vector2.new(0.5, 0.5),
                                Visible = scope:IsEqual(shownCount, 0),
                                Text = scope:Computed(function(use)
                                    return if use(rewardCount) == 0
                                        then "No rewards earned yet.\nRewards will appear here as you receive them."
                                        else "No rewards match your search."
                                end),
                                TextSize = 18,
                                FontFace = BODY_FONT,
                                TextWrapped = true
                            })
                        }
                    }
                }),
                scope:StyledTextLabel({
                    Name = "SessionNote",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    Text = "A new session starts after returning to the lobby. Pending win rewards appear when awarded.",
                    TextSize = 16,
                    FontFace = BODY_FONT,
                    TextColor3 = Color3.fromRGB(180, 180, 180),
                    TextWrapped = true,
                    LayoutOrder = 3
                })
            }
        })
    })
end
