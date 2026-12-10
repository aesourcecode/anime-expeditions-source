local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Package = script:FindFirstAncestor("FusionPackage")

local Codec = require(ReplicatedStorage.Shared.Information.AutoPlayPresetCodec)
local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local PromptWindow = require(Package.Components.Base.Prompt.Window)
local ShareCode = require(ReplicatedStorage.Shared.Information.AutoPlayShareCode)
local State = require(Package.State)
local Children = Fusion.Children
local OnEvent = Fusion.OnEvent
local innerScope = Fusion.innerScope
local peek = Fusion.peek

local Components = {
    Block = require(Package.Components.Base.Block),
    DarkGrayBlock = require(Package.Components.Base.StyledBlock.DarkGray),
    StyledTextLabel = require(Package.Components.Base.StyledTextLabel),
    TextBox = require(Package.Components.Base.TextBox),
    PrimaryButton = require(Package.Components.Base.PrimaryButton),
    PromptHeader = require(Package.Components.Base.Prompt.Window.Header),
    PromptFooter = require(Package.Components.Base.Prompt.Window.Footer)
}

type Properties = {
    Preset: {}?,
    OnShare: (() -> (boolean?, string?))?,
    OnImport: ((string) -> (boolean?, any?))?
}

return function(scope: Fusion.Scope, props: Properties)
    local promptScope
    promptScope = PromptWindow(scope, {
        Size = UDim2.fromOffset(720, 0),
        AutomaticSize = Enum.AutomaticSize.Y,
        Padding = UDim.new(0, 0),
        HideCloseButton = true,
        ClearOnInput = false,

        ContentConstructor = function(scope: Fusion.Scope)
            local scope = innerScope(scope, Fusion, State, Components)

            -- States
            local isMounted = true
            table.insert(scope, function()
                isMounted = false
            end)
            local sharing = props.Preset ~= nil or props.OnShare ~= nil
            local initialCode, encodeError = "", nil
            if sharing and not props.OnShare then
                initialCode, encodeError = Codec:Encode(props.Preset)
            end
            local code = scope:Value(initialCode or "")
            local status = scope:Value(encodeError or "")
            local busy = scope:Value(false)
            local textBox

            -- Callbacks
            local function onCreateCode()
                if not isMounted or peek(busy) then
                    return
                end
                busy:set(true)
                status:set("")
                local ok, success, detail = pcall(props.OnShare)
                if not isMounted then
                    return
                end
                busy:set(false)
                if ok and success and ShareCode:Normalize(detail) then
                    code:set(detail)
                else
                    status:set(if ok and typeof(detail) == "string"
                        then detail
                        else "Sharing is unavailable. Please try again.")
                end
            end

            local function onImport()
                if peek(busy) then
                    return
                end
                local input = peek(code)
                local shortCode, message = ShareCode:Normalize(input)
                if not shortCode then
                    local preset, decodeMessage = Codec:Decode(input)
                    if not preset then
                        status:set(if string.find(input, "AEAP", 1, true) then decodeMessage else message)
                        return
                    end
                end
                busy:set(true)
                status:set("")
                local ok, success, detail = pcall(props.OnImport, shortCode or input)
                if not isMounted then
                    return
                end
                busy:set(false)
                if ok and success then
                    promptScope:doCleanup()
                else
                    status:set(if typeof(detail) == "string" then detail else "Import failed. Please try again.")
                end
            end

            local function onSelectCode()
                if not textBox then
                    return
                end
                textBox:CaptureFocus()
                textBox.SelectionStart = 1
                textBox.CursorPosition = #textBox.Text + 1
            end

            local function onPrimary()
                if not sharing then
                    onImport()
                elseif peek(code) == "" and props.OnShare then
                    onCreateCode()
                else
                    onSelectCode()
                end
            end

            if props.OnShare then
                task.defer(onCreateCode)
            end

            local input = scope:TextBox({
                Size = UDim2.new(1, 0, 0, 56),
                Text = code,
                TextSize = if sharing and props.OnShare then 28 else 20,
                TextXAlignment = if sharing then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left,
                PlaceholderText = if sharing then "" else "Enter code...",
                OnFocusLost = function(text: string)
                    local normalized = ShareCode:Normalize(text)
                    return if normalized then ShareCode:Format(normalized) else text
                end,
                LayoutOrder = 20
            })
            -- Preserve the full code when focused so normal select/copy/paste works.
            textBox = input:FindFirstChildWhichIsA("TextBox", true)
            textBox.ClearTextOnFocus = false
            textBox.TextEditable = not sharing
            textBox.Selectable = true

            return {
                Header = scope:PromptHeader({
                    Text = if sharing then "Share Auto Play Preset" else "Import Auto Play Preset"
                }),
                Body = scope:Block({
                    Name = "PresetSharingBody",
                    Size = UDim2.fromScale(1, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    LayoutOrder = 20,

                    [Children] = {
                        scope:New "UIPadding" {
                            PaddingTop = UDim.new(0, 20),
                            PaddingBottom = UDim.new(0, 20),
                            PaddingLeft = UDim.new(0, 20),
                            PaddingRight = UDim.new(0, 20)
                        },
                        scope:DarkGrayBlock({
                            Name = "PresetCodeContent",
                            Size = UDim2.fromScale(1, 0),
                            AutomaticSize = Enum.AutomaticSize.Y,
                            Padding = UDim.new(0, 12),
                            LayoutOrder = 20,

                            Content = {
                                scope:New "UIPadding" {
                                    PaddingTop = UDim.new(0, 16),
                                    PaddingBottom = UDim.new(0, 16),
                                    PaddingLeft = UDim.new(0, 16),
                                    PaddingRight = UDim.new(0, 16)
                                },
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = "Equip units in the same slot order. Zones only work on matching maps.",
                                    TextWrapped = true,
                                    TextSize = 18,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    TextXAlignment = Enum.TextXAlignment.Left
                                }),
                                input,
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Text = if sharing
                                        then "Type this code on any device."
                                        else "Adds a new preset. Old codes also work.",
                                    TextWrapped = true,
                                    TextSize = 16,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    LayoutOrder = 30
                                }),
                                scope:StyledTextLabel({
                                    Size = UDim2.fromScale(1, 0),
                                    AutomaticSize = Enum.AutomaticSize.Y,
                                    Name = "PresetStatus",
                                    Text = status,
                                    Visible = scope:Computed(function(use)
                                        return use(status) ~= ""
                                    end),
                                    TextXAlignment = Enum.TextXAlignment.Left,
                                    TextWrapped = true,
                                    TextSize = 16,
                                    TextColor3 = Colors.Red,
                                    FontFace = Font.fromName("Montserrat", Enum.FontWeight.SemiBold),
                                    LayoutOrder = 40
                                })
                            }
                        })
                    }
                }),
                Footer = scope:PromptFooter({
                    ContentPadding = UDim.new(0, 20),

                    Content = {
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 52),
                            Text = scope:Computed(function(use)
                                if use(busy) then
                                    return if sharing then "Creating Code..." else "Importing..."
                                end
                                return if not sharing
                                    then "Import Preset"
                                    elseif use(code) == "" then "Retry"
                                    else "Select Code"
                            end),
                            TextSize = 20,
                            Gradient = Colors.Gradients.BrightGreen,
                            Disabled = busy,

                            [OnEvent("Activated")] = onPrimary
                        }),
                        scope:PrimaryButton({
                            Size = UDim2.fromOffset(0, 52),
                            Text = "Close",
                            TextSize = 20,
                            Gradient = Colors.Gradients.Grey,
                            LayoutOrder = 10,

                            [OnEvent("Activated")] = function()
                                promptScope:doCleanup()
                            end
                        })
                    }
                })
            }
        end
    })
    return promptScope
end
