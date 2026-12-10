local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local TrialCopy = require(script.Parent.TrialCopy)
local TrialEntryOptions = require(script.Parent.TrialEntryOptions)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local peek = Fusion.peek

local Components = {
    QuestView = require(script.Parent.QuestView),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    Block = require(Package.Components.Base.Block),
    Slot = require(Package.Components.Base.Slot),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel)
}

export type Properties = {
    TrialUnit: Fusion.UsedAs<string>,
    CategoryStates: any,
    Options: Fusion.UsedAs<{ any }>?,
    MapStates: any?,
    Rewards: Fusion.UsedAs<{ any }>?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnEnter: ((any) -> ())?,
    [any]: any
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = Fusion.innerScope(scope, Fusion, State, Components)
    local options = props.Options or TrialEntryOptions(scope, props.TrialUnit)
    local option = scope:Computed(function(use)
        for _, entry in use(options) or {} do
            if entry.TrialUnit == use(props.TrialUnit) then
                return entry
            end
        end
    end)
    local trialUnit = scope:KeyOf(option, "TrialUnit")
    local featuredEquipment = scope:KeyOf(option, "FeaturedEquipment")
    local available = scope:Computed(function(use)
        local entry = use(option)
        return entry ~= nil and entry.Available ~= false
    end)
    local description = scope:Computed(function(use)
        local entry = use(option)
        if not entry then
            return
        end
        local copy = table.clone(entry)
        copy.Available = true
        return TrialCopy.GetPresentation({ copy }, copy.TrialUnit).Notice
    end)
    local mapStates = props.MapStates
        or scope:QueueDataProcessor({
            Gamemode = scope:TKeyOf(option, { "Gamemode" }, "Trial"),
            TrialUnit = trialUnit
        })
    local rewards = props.Rewards
        or scope:Computed(function(use)
            local output = table.clone(use(mapStates.Rewards) or {})
            local info = use(Dependencies.Quests):GetQuestInfo("Unit", use(trialUnit)) or {}
            for _, reward in info.Rewards or {} do
                table.insert(output, reward)
            end
            return output
        end)
    local gradient = props.Gradient or Colors.Gradients.Yellow
    local questStates = {
        CategoryStates = props.CategoryStates,
        HasQuest = scope:IsValid(option),
        DisplayName = scope:KeyOf(option, "DisplayName"),
        Description = description,
        HasDescription = scope:IsValid(description),
        Objectives = {},
        Rewards = rewards,
        Completed = false,
        Claimed = true,
        Gradient = gradient
    }

    return scope:QuestView(Utils.merge(props, {
        QuestStates = questStates,
        TrialUnit = trialUnit,
        TrialButtonText = "Enter Trial",
        TrialEnabled = available,
        OnTrialActivated = if props.OnEnter
            then function()
                if peek(available) then
                    props.OnEnter(peek(option))
                end
            end
            else nil,
        CategoryLabel = scope:Computed(function(use)
            return if use(featuredEquipment) then "Equipment Trial" else "Unit Trial"
        end),
        ClaimDisabled = true,
        DetailContent = scope:Block({
            Name = "TrialDetails",
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            Padding = UDim.new(0, 12),
            LayoutOrder = -10,
            [Children] = {
                Equipment = scope:Computed(function(use, scope: typeof(scope))
                    local equipment = use(featuredEquipment)
                    if not equipment then
                        return
                    end
                    return scope:Block({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        [Children] = {
                            scope:New "UIPadding" {
                                PaddingTop = UDim.new(0, 8),
                                PaddingBottom = UDim.new(0, 8),
                                PaddingLeft = UDim.new(0, 8)
                            },
                            scope:Slot({
                                Size = UDim2.fromOffset(112, 112),
                                Asset = equipment,
                                ShowObtainments = false
                            })
                        }
                    })
                end),
                Requirement = scope:Computed(function(use, scope: typeof(scope))
                    if use(available) then
                        return
                    end
                    local entry = use(option)
                    if not entry then
                        return
                    end
                    return scope:StyledTextLabel({
                        Size = UDim2.fromScale(1, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        Text = entry.UnavailableMessage or "Trial unavailable",
                        TextSize = 18,
                        TextWrapped = true,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                        LayoutOrder = 10
                    })
                end)
            }
        })
    }))
end
