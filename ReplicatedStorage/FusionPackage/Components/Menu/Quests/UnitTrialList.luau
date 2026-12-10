local Package = script:FindFirstAncestor("FusionPackage")

local Actions = require(Package.Actions)
local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local AssetDataProcessor = require(Package.Components.Processors.Asset.AssetData)
local QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory)
local TrialDiscovery = require(script.Parent.TrialDiscovery)
local Components = {
    NewTrials = require(Package.Components.Processors.NewTrials),
    NotificationIcon = require(Package.Components.Icons.Notification),
    DarkTag = require(Package.Components.Labels.DarkTag),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    StyledBlock = require(Package.Components.Base.StyledBlock),
    Block = require(Package.Components.Base.Block),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Slot = require(Package.Components.Base.Slot),
    AssetGrid = require(Package.Components.Base.AssetGrid),
    DarkGrayVirtualGrid = require(Package.Components.Base.VirtualGrid.DarkGray),
    UnitTrialButton = require(Package.Components.Menu.Quests.UnitTrialButton),
    QuestDataProcessor = require(Package.Components.Processors.QuestData),
    QuestCategoryProcessor = require(Package.Components.Processors.QuestCategory),
    AssetSorter = require(Package.Components.Processors.Sorters.Assets)
}

type Properties = {
    Selection: Fusion.Value<{}>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    CategoryStates: QuestCategoryProcessor.State,
    NewTrials: Fusion.UsedAs<{ [string]: boolean }>?,
    OnTrialViewed: ((string) -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local categoryStates = props.CategoryStates

    local selectedInfo = props.Selection or scope:Value({})
    local selectedUnit = scope:Computed(function(use)
        local selection = use(selectedInfo) or {}
        return if selection.TrialUnit then "Trial:" .. selection.TrialUnit else selection.Quest
    end)
    local selectedCategory = scope:KeyOf(selectedInfo, "Category")
    local selectedName = scope:KeyOf(selectedInfo, "Quest")

    local questStates = scope:QuestDataProcessor({
        Quest = selectedName,
        Category = selectedCategory
    })
    local _gradient = scope:Fallback(props.Gradient, questStates.Gradient)

    local newTrials = props.NewTrials or scope:NewTrials()
    local trialQuests = scope:Computed(function(use)
        return TrialDiscovery.GetTrialQuests(Dependencies.Information, use(categoryStates.CategoryQuests) or {})
    end)
    -- Special trials share the regular trial grid and disabled-slot treatment.
    local additionalTrials = props.AdditionalTrials
        or scope:Computed(function(use)
            return TrialDiscovery.GetEntries(
                Dependencies.Information,
                use(trialQuests),
                use(Dependencies.UnitData) or {},
                use(Dependencies.QuestData) or {},
                use(props.SearchText),
                use
            )
        end)
    local disabledUnits = scope:Computed(function(use)
        local quests = use(categoryStates.QuestArray)
        local trialQuests = use(trialQuests)
        local output = {}

        for trialUnit, questName in trialQuests do
            output[questName] = true
        end
        for _, questEntry in quests do
            output[questEntry.Quest] = nil
        end
        for _, option in use(additionalTrials) do
            if option.Available == false then
                output["Trial:" .. option.TrialUnit] = true
            end
        end
        return output
    end)

    local trialUnits = scope:Computed(function(use)
        local output = {}
        for trialUnit, questName in use(trialQuests) do
            local info = Dependencies.Information.UnitTrials:GetTrialInfo(trialUnit) or {}
            output[questName] = {
                Asset = info.FeaturedEquipment or trialUnit,
                Quest = questName,
                FeaturedEquipment = info.FeaturedEquipment,
                TrialUnit = trialUnit
            }
        end
        for _, option in use(additionalTrials) do
            output["Trial:" .. option.TrialUnit] = {
                Asset = option.PortraitAsset or option.TrialUnit,
                TrialUnit = option.TrialUnit,
                Trial = option
            }
        end
        return output
    end)

    -- Functions
    local function onSlotActivated(assetStates: AssetDataProcessor.State)
        local entry = peek(assetStates.Data) or {}
        if entry.TrialUnit and (peek(newTrials) or {})[entry.TrialUnit] then
            if props.OnTrialViewed then
                props.OnTrialViewed(entry.TrialUnit)
            elseif not props.NewTrials then
                Actions.MarkTrialViewed(entry.TrialUnit)
            end
        end
        if entry.Trial then
            selectedInfo:set({ Category = "Unit", TrialUnit = entry.Trial.TrialUnit })
        elseif entry.Quest then
            selectedInfo:set({ Category = peek(categoryStates.Category), Quest = entry.Quest })
        end
    end

    return scope:StyledBlock({
        Size = props.Size or UDim2.fromScale(1, 1),
        AutomaticSize = Enum.AutomaticSize.None,

        Content = {
            scope:DarkGrayVirtualGrid({
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Assets = trialUnits,
                InventoryData = trialUnits,
                Selection = selectedUnit,
                DisableSelection = true,
                DisabledIDs = disabledUnits,
                SlotSize = 112,
                DisplayType = "Textless",
                ScrollingFrameConstructor = Components.AssetGrid,
                LayoutOrder = props.LayoutOrder,
                ZIndex = props.ZIndex,

                OnSlotActivated = onSlotActivated,
                SlotContentConstructor = function(scope: typeof(scope), assetStates: AssetDataProcessor.State)
                    local trial = scope:KeyOf(assetStates.Data, "Trial")
                    local trialUnit = scope:KeyOf(assetStates.Data, "TrialUnit")
                    return {
                        Outer = scope:Computed(function(use, scope: typeof(scope))
                            if not (use(newTrials) or {})[use(trialUnit)] then
                                return
                            end
                            return scope:NotificationIcon({})
                        end),
                        Inner = scope:Computed(function(use, scope: typeof(scope))
                            local option = use(trial)
                            local featuredEquipment = use(scope:KeyOf(assetStates.Data, "FeaturedEquipment"))
                                or (option and option.FeaturedEquipment)
                            if not option and not featuredEquipment then
                                return
                            end
                            return scope:DarkTag({
                                Text = if featuredEquipment
                                    then "Equipment"
                                    elseif (option.Ordinal or 1) > 1 then `Trial {option.Ordinal}`
                                    else "Trial",
                                TextSize = 13,
                                HorizontalPadding = UDim.new(0, 6),
                                VerticalPadding = UDim.new(0, 3),
                                BackgroundTransparency = 0.15,
                                TextGradient = Colors.Gradients.BrightYellow
                            })
                        end),
                        Text = scope:StyledTextLabel({
                            Size = UDim2.new(1, 0, 0, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Text = assetStates.DisplayName,
                            FontFace = Font.fromName("Montserrat", Enum.FontWeight.ExtraBold),
                            TextSize = 14,
                            TextWrapped = true,
                            TextXAlignment = Enum.TextXAlignment.Right,
                            TextYAlignment = Enum.TextYAlignment.Bottom,
                            RichText = false,
                            LayoutOrder = 100
                        }),
                        Tooltip = false
                    }
                end,

                [Children] = {
                    scope:New "UIFlexItem" {
                        FlexMode = Enum.UIFlexMode.Fill
                    },
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    }
                }
            }),
            Footer = scope:Computed(function(use, scope: typeof(scope))
                if use(categoryStates.HasClaimableQuests) then
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        LayoutOrder = 10,

                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingLeft = UDim.new(0, 8),
                                PaddingRight = UDim.new(0, 8),
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8)
                            },
                            scope:PrimaryButton({
                                Size = UDim2.new(1, 0, 0, 56),
                                Text = "Claim All",
                                TextSize = 24,
                                Gradient = Colors.Gradients.Green,

                                [OnEvent("Activated")] = function()
                                    local category = peek(categoryStates.Category)
                                    if category == "All" then
                                        Actions.ClaimAllQuests()
                                    else
                                        Actions.ClaimQuestCategory(category)
                                    end
                                end
                            })
                        }
                    })
                end
            end)
        },
        Styling = {
            scope:RoundFrame({
                BackgroundColor3 = Colors.DarkerGray:Lerp(Colors.Black, 0.25),
                BackgroundTransparency = 0,
                CornerRadius = Constants.CornerRadius.Menu,
                CornerPosition = Vector2.new(0, 1),

                [Children] = scope:New "UIGradient" {
                    Color = ColorSequence.new(Colors.White, Colors.Black),
                    Rotation = 90
                }
            })
        },
        [Children] = props[Children]
    })
end
