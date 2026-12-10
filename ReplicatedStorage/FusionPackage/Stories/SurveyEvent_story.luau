local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Dependencies = require(Package.Dependencies)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local UILabs = require(script.Parent["ui-labs"])
local Children = Fusion.Children

local Components = {
    SurveyLayout = require(Package.Components.Menu.EventView.Layouts.SurveyEvent),
    Block = require(Package.Components.Base.Block),
    SurveyBackground = require(Package.Components.Menu.EventView.Backgrounds.SurveyEvent)
}

local info = Dependencies.Information.Events.SurveyEvent
local surveyNames = {}

for name in info.Surveys do
    table.insert(surveyNames, name)
end
table.sort(surveyNames)

local story = {}
story.fusion = Fusion

story.controls = {
    Survey = UILabs.Choose(surveyNames, table.find(surveyNames, "BeginnerPlayerSurvey") or 1)
}

-- Isolated preview: no server requests, reward grants, or PlayerData mutations.
story.story = function(props)
    local scope = Fusion.scoped(Fusion, State, Components)
    local playerData = scope:Value({})
    local eventStates = {
        EventId = "SurveyEvent",
        Info = info,
        PlayerData = playerData,
        DisplayName = "Surveys",
        Gradient = Colors.Gradients.BrightBlue,
        IsActive = true,
        BackgroundImage = ""
    }

    scope:New "ScreenGui" {
        Name = "SurveyEventPreview",
        ScreenInsets = Enum.ScreenInsets.None,
        ClipToDeviceSafeArea = false,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Parent = props.target,

        [Children] = {
            scope:SurveyBackground({
                EventStates = eventStates,
                ZIndex = -10
            }),
            scope:Block({
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = Color3.fromRGB(19, 23, 32),
                BorderSizePixel = 0,
                AutomaticSize = Enum.AutomaticSize.None,
                BackgroundTransparency = 1,

                [Children] = scope:Block({
                    Size = UDim2.fromScale(1, 1),
                    AutomaticSize = Enum.AutomaticSize.None,

                    [Children] = {
                        scope:New "UIFlexItem" {
                            FlexMode = Enum.UIFlexMode.Fill
                        },
                        scope:New "UIScale" {
                            Scale = scope:DeviceScale()
                        },
                        scope:Computed(function(use, scope)
                            -- SurveyName is an initial selection, so remount when the
                            -- control changes.
                            local surveyName = use(props.controls.Survey)

                            return scope:SurveyLayout({
                                EventStates = eventStates,
                                SurveyName = surveyName,
                                PlayerLevel = 100,
                                OnSubmit = function(name, answers)
                                    task.wait(0.4)
                                    local data = table.clone(Fusion.peek(playerData))
                                    data[name] = {
                                        Answered = true,
                                        Questions = answers
                                    }
                                    playerData:set(data)
                                    return true
                                end
                            })
                        end)
                    }
                })
            })
        }
    }

    return function()
        scope:doCleanup()
    end
end

return story
