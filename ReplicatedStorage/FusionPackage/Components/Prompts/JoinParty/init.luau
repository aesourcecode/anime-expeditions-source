local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Constants = require(Package.Constants)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local Images = require(Package.Images)
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local PartyDataProcessor = require(Package.Components.Processors.PartyData)
local PromptMenu = require(Package.Components.Base.Prompt.Menu)
local Components = {
    Slot = require(Package.Components.Base.Slot),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    Block = require(Package.Components.Base.Block),
    BlackBlock = require(Package.Components.Base.StyledBlock.Black),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    Stroke = require(Package.Components.Base.Stroke),
    DarkGrayVirtualScroller = require(Package.Components.Base.VirtualScroller.DarkGray),
    Sizeless = require(Package.Components.Base.Sizeless),
    RoundFrame = require(Package.Components.Base.RoundFrame),
    PromptMenu = require(Package.Components.Base.Prompt.Menu),
    PlayerIcon = require(Package.Components.Icons.Player),
    Icon_26px = require(Package.Components.Icons.Icon_26px),
    ScrollingGradient = require(Package.Components.Effects.ScrollingGradient),
    PartyDataProcessor = require(Package.Components.Processors.PartyData),
    QueueDataProcessor = require(Package.Components.Processors.QueueData),
    GamemodeBanner = require(Package.Components.Menu.PartyView.GamemodeBanner),
    PartyLabel = require(Package.Components.Prompts.JoinParty.PartyLabel)
}

type Properties = PromptMenu.Properties & {
    PartyStates: PartyDataProcessor.State?,
    Gradient: Fusion.UsedAs<ColorSequence>?,
    OnJoin: (leader: Player) -> ()
}
local DefaultProperties: Properties = {
    Size = Constants.Size.Menu,
    AutomaticSize = Enum.AutomaticSize.None,
    Title = "Public Parties",
    Gradient = Colors.Gradients.BrightBlue,
    UniqueID = "JoinParty",
    StackOrder = 5
}

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)
    local promptScope = scope

    local partyStates: PartyDataProcessor.State = props.PartyStates or {}

    -- If joined party, close menu
    scope:Observer(partyStates.IsInParty):onBind(function()
        if peek(partyStates.IsInParty) then
            promptScope:doCleanup()
        end
    end)

    return scope:PromptMenu(Utils.merge(props, {
        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            local sortedParties = scope:Computed(function(use, scope: typeof(scope))
                local publicParties = use(Dependencies.PublicParties) or {}
                local output = {}

                for partyId, partyData in publicParties do
                    if not partyData.IsPublic then
                        continue
                    end
                    table.insert(output, partyId)
                end
                table.sort(output)
                return output
            end)
            local isEmpty = scope:IsEmpty(sortedParties)

            return scope:Block({
                Size = UDim2.fromScale(1, 1),
                AutomaticSize = Enum.AutomaticSize.None,

                [Children] = {
                    scope:New "UIPadding" {
                        PaddingLeft = UDim.new(0, 12),
                        PaddingRight = UDim.new(0, 12),
                        PaddingTop = UDim.new(0, 12),
                        PaddingBottom = UDim.new(0, 12)
                    },
                    scope:DarkGrayVirtualScroller({
                        Size = UDim2.fromScale(1, 1),
                        BackgroundTransparency = 1,
                        ItemCount = scope:Length(sortedParties),
                        ItemHeight = 200,
                        ItemPadding = 8,

                        RenderItem = function(scope: Fusion.Scope, index: Fusion.UsedAs<number>)
                            local scope = innerScope(scope, Fusion, State, Components)

                            local partyId = scope:KeyOf(sortedParties, index)
                            local partyData = scope:KeyOf(Dependencies.PublicParties, partyId)
                            local partyStates = scope:PartyDataProcessor({
                                PartyData = partyData
                            })
                            local _mapStates = scope:QueueDataProcessor(partyStates.QueueData)

                            return scope:PartyLabel({
                                PartyId = partyId,
                                OnJoin = props.OnJoin
                            })
                        end,

                        Content = {
                            Empty = scope:Computed(function(use, scope: typeof(scope))
                                if use(isEmpty) then
                                    return scope:DarkGrayBlock({
                                        Size = UDim2.fromScale(1, 0),
                                        AutomaticSize = Enum.AutomaticSize.Y,
                                        HorizontalAlignment = Enum.HorizontalAlignment.Center,

                                        Content = {
                                            scope:New "UIPadding" {
                                                PaddingLeft = UDim.new(0, 16),
                                                PaddingRight = UDim.new(0, 16),
                                                PaddingTop = UDim.new(0, 12),
                                                PaddingBottom = UDim.new(0, 16)
                                            },
                                            scope:Icon_26px({
                                                Icon = Images.Icons_26px.Close
                                            }),
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "No Parties Available",
                                                TextSize = 24,
                                                LayoutOrder = 10
                                            }),
                                            scope:StyledTextLabel({
                                                Size = UDim2.fromScale(1, 0),
                                                AutomaticSize = Enum.AutomaticSize.Y,
                                                Text = "Want to play with others? Create your own party and set it to public!",
                                                TextSize = 20,
                                                TextTransparency = 0.25,
                                                TextWrapped = true,
                                                FontFace = Font.fromName("Montserrat", Enum.FontWeight.Bold),
                                                LayoutOrder = 20
                                            })
                                        }
                                    })
                                end
                            end)
                        }
                    })
                }
            })
        end
    }))
end
