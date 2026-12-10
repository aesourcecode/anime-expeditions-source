local Package = script:FindFirstAncestor("FusionPackage")

local Colors = require(Package.Colors)
local Fusion = require("@packages/Fusion")
local State = require(Package.State)
local Utils = require(Package.Utils)
local Children = Fusion.Children
local Out = Fusion.Out
local innerScope = Fusion.innerScope

local Components = {
    Block = require(Package.Components.Base.Block)
}

export type TextProperties = {
    Text: Fusion.UsedAs<string>,
    TextSize: Fusion.UsedAs<number>,
    FontFace: Fusion.UsedAs<Font>
}
export type ProcessorResults = {
    Text: Fusion.UsedAs<string>?,
    GuiObject: Fusion.Child?,
    [Fusion.SpecialKey]: Fusion.Child?
}
export type Processor = (Fusion.Scope<any>, textProps: TextProperties) -> ProcessorResults
export type Processors = { [string]: Processor }
export type ProcessorCollection = { Fusion.UsedAs<Processors> }
export type Properties = {
    Text: Fusion.UsedAs<string>?,
    TextSize: Fusion.UsedAs<number>?,
    FontFace: Fusion.UsedAs<Font>?,
    ZIndex: Fusion.UsedAs<number>?,
    VerticalAlignment: Enum.VerticalAlignment?,
    UseAbsoluteContentSize: boolean?,
    Wraps: boolean?,

    Processors: Fusion.UsedAs<Processors | ProcessorCollection>,
    [any]: any
}
local DefaultProperties: Properties = {
    TextSize = 20,
    FontFace = Font.fromName("FredokaOne"),
    TextTransparency = 0,
    StrokeTransparency = 0,
    TextColor3 = Colors.White,
    UseAbsoluteContentSize = true
}

local STICKY_LEFT = {
    ["("] = true,
    ["["] = true,
    ["{"] = true,
    ['"'] = true,
    ["'"] = true,
    ["+"] = true,
    ["-"] = true
}

local function processTag(tag: string, activeTags: { { name: string, open: string, close: string } })
    local isClosing = tag:sub(2, 2) == "/"
    local tagName = tag:match(isClosing and "^</(%w+)" or "^<(%w+)")
    if not tagName then
        return
    end

    if isClosing then
        for i = #activeTags, 1, -1 do
            if activeTags[i].name == tagName then
                table.remove(activeTags, i)
                break
            end
        end
    else
        table.insert(activeTags, {
            name = tagName,
            open = tag,
            close = "</" .. tagName .. ">"
        })
    end
end

local function copyTagStack(activeTags: { any })
    return table.clone(activeTags)
end

local function parseRichText(richText: string)
    if not richText:find("<[^>]+>") then
        return {
            Plain = richText,
            Length = #richText
        }
    end

    local chunks = {}
    local visibleBefore = {}
    local stackBefore = {}
    local activeTags = {}
    local plainParts = {}

    local pos = 1
    local visibleCount = 0

    while pos <= #richText do
        local tagStart, tagEnd = richText:find("<[^>]+>", pos)

        if tagStart == pos then
            local tag = richText:sub(tagStart, tagEnd)

            chunks[#chunks + 1] = {
                Type = "Tag",
                Text = tag
            }
            visibleBefore[#chunks] = visibleCount
            stackBefore[#chunks] = copyTagStack(activeTags)

            processTag(tag, activeTags)
            pos = tagEnd + 1
        else
            local nextTagStart = tagStart or (#richText + 1)
            local text = richText:sub(pos, nextTagStart - 1)

            if #text > 0 then
                chunks[#chunks + 1] = {
                    Type = "Text",
                    Text = text
                }
                visibleBefore[#chunks] = visibleCount
                stackBefore[#chunks] = copyTagStack(activeTags)

                plainParts[#plainParts + 1] = text
                visibleCount += #text
            end

            pos = nextTagStart
        end
    end

    return {
        Chunks = chunks,
        VisibleBefore = visibleBefore,
        StackBefore = stackBefore,
        Plain = table.concat(plainParts),
        Length = visibleCount
    }
end

local function findChunkAtVisible(parsed, index: number): number?
    local chunks = parsed.Chunks
    local visibleBefore = parsed.VisibleBefore

    local lo = 1
    local hi = #chunks
    local best = 1

    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        if visibleBefore[mid] < index then
            best = mid
            lo = mid + 1
        else
            hi = mid - 1
        end
    end

    for i = best, #chunks do
        local chunk = chunks[i]
        if chunk.Type == "Text" then
            local startIndex = visibleBefore[i] + 1
            local endIndex = visibleBefore[i] + #chunk.Text
            if index >= startIndex and index <= endIndex then
                return i
            end
        end
    end

    return nil
end

local function extractRichTextSegment(parsed, startIndex: number, endIndex: number): string
    if startIndex > endIndex then
        return ""
    end

    local length = parsed.Length
    if startIndex < 1 then
        startIndex = 1
    end
    if endIndex > length then
        endIndex = length
    end
    if startIndex > endIndex then
        return ""
    end

    if not parsed.Chunks then
        return parsed.Plain:sub(startIndex, endIndex)
    end

    local startChunk = findChunkAtVisible(parsed, startIndex)
    local endChunk = findChunkAtVisible(parsed, endIndex)
    if not startChunk or not endChunk then
        return ""
    end

    local chunks = parsed.Chunks
    local visibleBefore = parsed.VisibleBefore

    if startChunk == endChunk then
        local chunk = chunks[startChunk]
        if not chunk.RichPrefix then
            local tags = parsed.StackBefore[startChunk]
            local open = table.create(#tags)
            local close = table.create(#tags)
            for i = 1, #tags do
                open[i] = tags[i].open
                close[#tags - i + 1] = tags[i].close
            end
            chunk.RichPrefix = table.concat(open)
            chunk.RichSuffix = table.concat(close)
        end

        local offset = visibleBefore[startChunk]
        return chunk.RichPrefix .. chunk.Text:sub(startIndex - offset, endIndex - offset) .. chunk.RichSuffix
    end

    local activeTags = copyTagStack(parsed.StackBefore[startChunk])
    local result = table.create(16)

    for i = 1, #activeTags do
        result[#result + 1] = activeTags[i].open
    end

    for i = startChunk, endChunk do
        local chunk = chunks[i]

        if chunk.Type == "Tag" then
            result[#result + 1] = chunk.Text
            processTag(chunk.Text, activeTags)
        else
            local chunkStart = visibleBefore[i] + 1
            local chunkEnd = visibleBefore[i] + #chunk.Text

            local a = 1
            local b = #chunk.Text

            if startIndex > chunkStart then
                a = startIndex - chunkStart + 1
            end
            if endIndex < chunkEnd then
                b = endIndex - chunkStart + 1
            end

            if a <= b then
                result[#result + 1] = chunk.Text:sub(a, b)
            end
        end
    end

    for i = #activeTags, 1, -1 do
        result[#result + 1] = activeTags[i].close
    end

    return table.concat(result)
end

local function isWordByte(byte: number?): boolean
    return byte ~= nil
        and (byte >= 48 and byte <= 57 or byte >= 65 and byte <= 90 or byte >= 97 and byte <= 122 or byte == 95)
end

local function isStickyLeftChar(ch: string): boolean
    return STICKY_LEFT[ch] == true
end

local function getLineBreakLength(text: string, pos: number): number?
    local byte = text:byte(pos)
    if byte == 10 then
        return 1
    end
    if byte == 13 then
        return if text:byte(pos + 1) == 10 then 2 else 1
    end
    return nil
end

local function isDollarWordStart(plain: string, pos: number): boolean
    if plain:byte(pos) ~= 36 then
        return false
    end

    local nextByte = plain:byte(pos + 1)
    if isWordByte(nextByte) then
        return true
    end
    if nextByte == 38 then
        return plain:find("^&[^;]+;", pos + 1) ~= nil
    end
    return false
end

local function consumeDollarToken(plain: string, pos: number): (string, number)
    local i = pos + 1
    local byte = plain:byte(i)
    if byte == 38 then
        local _, finish = plain:find("^&[^;]+;", i)
        if finish then
            return plain:sub(pos, finish), finish
        end
    elseif isWordByte(byte) then
        local _, finish = plain:find("^[%w_-]+", i)
        i = finish + 1
        while plain:byte(i) == 40 do
            local _, parameterEnd = plain:find("^%b()", i)
            if not parameterEnd then
                break
            end
            i = parameterEnd + 1
        end
        return plain:sub(pos, i - 1), i - 1
    end
    return "$", pos
end

local function consumeWordToken(plain: string, pos: number): (string?, number?)
    local byte = plain:byte(pos)
    if byte == 38 then
        local _, finish = plain:find("^&[^;]+;", pos)
        if finish then
            return plain:sub(pos, finish), finish
        end
    elseif byte == 36 then
        local token, finish = consumeDollarToken(plain, pos)
        if token ~= "$" then
            return token, finish
        end
    elseif isWordByte(byte) then
        local _, finish = plain:find("^[%w_-]+", pos)
        local firstGroup = plain:sub(pos, finish)
        if firstGroup:match("^%d%d?%d?$") then
            -- Keep comma-grouped amounts together when the row wraps.
            while plain:sub(finish + 1, finish + 4):match("^,%d%d%d$") do
                if isWordByte(plain:byte(finish + 5)) then
                    break
                end
                finish += 4
            end
        end
        return plain:sub(pos, finish), finish
    end
    return nil, nil
end

local function isWordTokenStart(plain: string, pos: number): boolean
    local byte = plain:byte(pos)
    if byte == 38 then
        return plain:find("^&[^;]+;", pos) ~= nil
    end
    if byte == 36 then
        return isDollarWordStart(plain, pos)
    end
    return isWordByte(byte)
end

local function splitProcessorWord(wordText: string, wordStart: number, wordEnd: number, processorKeys)
    if processorKeys[wordText] then
        return wordText, wordStart, wordEnd, nil, nil
    end

    if #wordText >= 3 and wordText:sub(-2) == "es" then
        local base = wordText:sub(1, -3)
        if processorKeys[base] then
            return base, wordStart, wordEnd - 2, wordEnd - 1, wordEnd
        end
    end

    if #wordText >= 2 and wordText:sub(-1) == "s" then
        local base = wordText:sub(1, -2)
        if processorKeys[base] then
            return base, wordStart, wordEnd - 1, wordEnd, wordEnd
        end
    end

    return wordText, wordStart, wordEnd, nil, nil
end

local function findNextPrefixStart(plain: string, startPos: number, endPos: number): number?
    local i = endPos

    while i >= startPos and plain:sub(i, i):match("%s") do
        i -= 1
    end

    local stickyEnd = i

    while i >= startPos and isStickyLeftChar(plain:sub(i, i)) do
        i -= 1
    end

    if i < stickyEnd then
        return i + 1
    end

    return nil
end

local function splitRichTextWordPairs(richText: string, processorKeys)
    local parsed = parseRichText(richText)
    local plain = parsed.Plain

    local function extract(startIndex: number?, endIndex: number?): string
        if not startIndex or not endIndex or startIndex > endIndex then
            return ""
        end
        return extractRichTextSegment(parsed, startIndex, endIndex)
    end

    local out = {}
    local pendingPrefixStart: number? = nil
    local pendingPrefixEnd: number? = nil

    local pos = 1
    while pos <= #plain do
        local lineBreakLength = getLineBreakLength(plain, pos)

        if lineBreakLength then
            local lineBreakStart = pos
            local lineBreakCount = 0

            while lineBreakLength do
                lineBreakCount += 1
                pos += lineBreakLength
                lineBreakLength = getLineBreakLength(plain, pos)
            end

            -- The first line break only needs to force wrapping when it sits between
            -- visible content. Every additional line break represents a real blank line
            -- and therefore needs its own line height.
            local blankLineCount = lineBreakCount
            if lineBreakStart > 1 and pos <= #plain then
                blankLineCount -= 1
            end

            out[#out + 1] = {
                "",
                "\n",
                "",
                nil,
                blankLineCount
            }
            pendingPrefixStart = nil
            pendingPrefixEnd = nil
            continue
        end

        local wordText, wordEnd = consumeWordToken(plain, pos)

        if wordText and wordEnd then
            local plainWord, visibleWordStart, visibleWordEnd, suffixStart, suffixEnd =
                splitProcessorWord(wordText, pos, wordEnd, processorKeys)

            local prefixRich = ""
            if pendingPrefixStart and pendingPrefixEnd then
                prefixRich = extract(pendingPrefixStart, pendingPrefixEnd)
                pendingPrefixStart = nil
                pendingPrefixEnd = nil
            end

            local sepParts = table.create(3)
            if suffixStart and suffixEnd then
                sepParts[#sepParts + 1] = extract(suffixStart, suffixEnd)
            end

            pos = wordEnd + 1

            local apostrophe = plain:sub(pos, pos)
            if
                (apostrophe == "'" or apostrophe == "’")
                and plain:sub(pos + 1, pos + 1) == "s"
                and not isWordByte(plain:byte(pos + 2))
            then
                sepParts[#sepParts + 1] = extract(pos, pos + 1)
                pos += 2
            end

            local sepStart = pos
            while pos <= #plain do
                if getLineBreakLength(plain, pos) or isWordTokenStart(plain, pos) then
                    break
                end
                pos += 1
            end
            local sepEnd = pos - 1

            if sepStart <= sepEnd then
                local nextIsWord = pos <= #plain and not getLineBreakLength(plain, pos) and isWordTokenStart(plain, pos)

                if nextIsWord then
                    local prefixStart = findNextPrefixStart(plain, sepStart, sepEnd)

                    if prefixStart then
                        if sepStart <= prefixStart - 1 then
                            sepParts[#sepParts + 1] = extract(sepStart, prefixStart - 1)
                        end
                        pendingPrefixStart = prefixStart
                        pendingPrefixEnd = sepEnd
                    else
                        sepParts[#sepParts + 1] = extract(sepStart, sepEnd)
                    end
                else
                    sepParts[#sepParts + 1] = extract(sepStart, sepEnd)
                end
            end

            out[#out + 1] = {
                prefixRich,
                extract(visibleWordStart, visibleWordEnd),
                table.concat(sepParts),
                plainWord
            }
        else
            local sepStart = pos
            while pos <= #plain do
                if getLineBreakLength(plain, pos) or isWordTokenStart(plain, pos) then
                    break
                end
                pos += 1
            end
            local sepEnd = pos - 1

            if sepStart <= sepEnd then
                local nextIsWord = pos <= #plain and not getLineBreakLength(plain, pos) and isWordTokenStart(plain, pos)

                if nextIsWord then
                    local prefixStart = findNextPrefixStart(plain, sepStart, sepEnd)

                    if prefixStart then
                        if sepStart <= prefixStart - 1 then
                            out[#out + 1] = {
                                "",
                                "",
                                extract(sepStart, prefixStart - 1),
                                nil
                            }
                        end
                        pendingPrefixStart = prefixStart
                        pendingPrefixEnd = sepEnd
                    else
                        out[#out + 1] = {
                            "",
                            "",
                            extract(sepStart, sepEnd),
                            nil
                        }
                    end
                else
                    out[#out + 1] = {
                        "",
                        "",
                        extract(sepStart, sepEnd),
                        nil
                    }
                end
            end
        end
    end

    if pendingPrefixStart and pendingPrefixEnd then
        out[#out + 1] = {
            extract(pendingPrefixStart, pendingPrefixEnd),
            "",
            "",
            nil
        }
    end

    return out
end

local function processProcessors(use, input: any, output: Processors)
    for key, value in input do
        if type(value) == "table" then
            processProcessors(use, use(value), output)
        else
            output[key] = value
        end
    end
    return output
end

return function(scope: Fusion.Scope, props: Properties)
    local scope = innerScope(scope, Fusion, State, Components)
    local props = Utils.merge(DefaultProperties, props)

    local textSize = props.TextSize
    local font = props.FontFace
    local textTransparency = props.TextTransparency
    local textColor3 = props.TextColor3
    local absoluteContentSize = scope:Value()
    local deviceScale = scope:DeviceScale()

    local uiStrokeProps = props.UIStroke
        or {
            Thickness = scope:Computed(function(use, scope: typeof(scope))
                local textSize = use(textSize)
                local strokeThicknessAmplifier = use(props.StrokeThicknessAmplifier) or 1
                return math.max(textSize / 12, 2.5) * strokeThicknessAmplifier
            end),
            Transparency = props.StrokeTransparency,
            Color = props.StrokeColor
        }
    local uiGradientProps = props.UIGradient
    if props.TextGradient then
        uiGradientProps = uiGradientProps
            or {
                Color = props.TextGradient,
                Rotation = props.GradientRotation or 90
            }
    end

    local hasUIStroke = if type(uiStrokeProps) == "table" and uiStrokeProps.type == "State"
        then scope:IsValid(uiStrokeProps, "table")
        else typeof(uiStrokeProps) == "table"
    local hasUIGradient = if type(uiGradientProps) == "table" and uiGradientProps.type == "State"
        then scope:IsValid(uiGradientProps, "table")
        else typeof(uiGradientProps) == "table"

    local flattenedProcessors = scope:Computed(function(use, scope: typeof(scope))
        local processors = use(props.Processors)
        if processors then
            return processProcessors(use, processors, {})
        end
        return {}
    end)

    local splitData = scope:Computed(function(use, scope: typeof(scope))
        local text = use(props.Text)
        local processors = use(flattenedProcessors)

        if type(text) ~= "string" then
            return {
                NeedsSplit = false,
                Text = "",
                Tokens = {}
            }
        end

        local processorKeys = {}
        for key in processors do
            processorKeys[key] = true
        end

        local tokens = splitRichTextWordPairs(text, processorKeys)

        local hasMatchedProcessor = false
        for i = 1, #tokens do
            if tokens[i][4] ~= nil then
                hasMatchedProcessor = true
                break
            end
        end

        if hasMatchedProcessor then
            return {
                NeedsSplit = true,
                Text = text,
                Tokens = tokens
            }
        end

        return {
            NeedsSplit = false,
            Text = text,
            Tokens = {}
        }
    end)

    local needsSplit = scope:KeyOf(splitData, "NeedsSplit")
    local rawText = scope:KeyOf(splitData, "Text")
    local tokens = scope:KeyOf(splitData, "Tokens")
    local stableKeys = scope:StableKeys(tokens)

    local function createDecorator(
        scope: typeof(scope),
        className: string,
        properties: any,
        hasProperties: Fusion.UsedAs<boolean>
    )
        if type(hasProperties) == "boolean" then
            if hasProperties then
                return scope:New(className)(properties)
            end
            return nil
        end

        return scope:Computed(function(use, scope: typeof(scope))
            if use(hasProperties) then
                return scope:New(className)(properties)
            end
        end)
    end

    local function createDecoratorChildren(scope: typeof(scope), extraChildren: Fusion.Child?)
        return {
            extraChildren,
            UIStroke = createDecorator(scope, "UIStroke", uiStrokeProps, hasUIStroke),
            UIGradient = createDecorator(scope, "UIGradient", uiGradientProps, hasUIGradient)
        }
    end

    local function createTextLabel(
        scope: typeof(scope),
        layoutOrder: number,
        text: Fusion.UsedAs<string>,
        children: Fusion.Child?
    )
        return scope:New "TextLabel" {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            Text = text,
            TextSize = textSize,
            TextColor3 = textColor3,
            TextTransparency = textTransparency,
            TextXAlignment = props.TextXAlignment,
            TextYAlignment = props.TextYAlignment,
            FontFace = font,
            RichText = true,
            TextWrapped = false,
            LayoutOrder = layoutOrder,

            [Children] = createDecoratorChildren(scope, children)
        }
    end

    local function createWrappedTextLabel(scope: typeof(scope), text: Fusion.UsedAs<string>)
        return scope:New "TextLabel" {
            Size = UDim2.fromScale(1, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Text = text,
            TextSize = textSize,
            TextColor3 = textColor3,
            TextTransparency = textTransparency,
            TextXAlignment = props.TextXAlignment,
            TextYAlignment = props.TextYAlignment,
            FontFace = font,
            RichText = true,
            TextWrapped = true,

            [Children] = createDecoratorChildren(scope)
        }
    end

    local function createOrderedWrapper(scope: typeof(scope), layoutOrder: number, child: Fusion.Child)
        return scope:New "Frame" {
            Size = UDim2.fromOffset(0, 0),
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,
            LayoutOrder = layoutOrder,

            [Children] = {
                child
            }
        }
    end

    local function createLineBreak(scope: typeof(scope), layoutOrder: number, blankLineCount: number)
        if blankLineCount > 0 then
            return scope:New "TextLabel" {
                Size = UDim2.fromScale(1, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Text = string.rep("\n", blankLineCount - 1) .. " ",
                TextSize = textSize,
                TextTransparency = 1,
                TextStrokeTransparency = 1,
                FontFace = font,
                RichText = false,
                TextWrapped = false,
                LayoutOrder = layoutOrder
            }
        end

        return scope:New "Frame" {
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            LayoutOrder = layoutOrder
        }
    end

    return scope:Block({
        Size = props.Size or UDim2.fromScale(1, 0),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        Position = props.Position,
        AnchorPoint = props.AnchorPoint,
        BackgroundTransparency = props.BackgroundTransparency or 1,
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalFlex = scope:Switch(props.AutomaticSize)({
            Default = Enum.UIFlexAlignment.Fill,
            [Enum.AutomaticSize.XY] = Enum.UIFlexAlignment.None
        }),
        Interactable = props.Interactable,
        ZIndex = props.ZIndex,
        LayoutOrder = props.LayoutOrder,
        Visible = props.Visible,

        [Children] = {
            props[Children],

            scope:Block({
                Size = if props.UseAbsoluteContentSize
                    then scope:Computed(function(use, scope: typeof(scope))
                        local currentAbsoluteContentSize = use(absoluteContentSize) or Vector2.zero
                        local currentDeviceScale = use(deviceScale)
                        return UDim2.fromOffset(0, currentAbsoluteContentSize.Y / currentDeviceScale)
                    end)
                    else nil,
                AutomaticSize = if props.UseAbsoluteContentSize
                    then Enum.AutomaticSize.None
                    else props.AutomaticSize or Enum.AutomaticSize.Y,
                FillDirection = Enum.FillDirection.Horizontal,
                HorizontalAlignment = props.HorizontalAlignment or scope:Switch(props.TextXAlignment)({
                    Default = Enum.HorizontalAlignment.Left,
                    [Enum.TextXAlignment.Center] = Enum.HorizontalAlignment.Center,
                    [Enum.TextXAlignment.Right] = Enum.HorizontalAlignment.Right
                }),
                VerticalAlignment = props.VerticalAlignment,
                Wraps = scope:Fallback(props.Wraps, true),

                [Out("AbsoluteContentSize")] = if props.UseAbsoluteContentSize then absoluteContentSize else nil,

                [Children] = scope:Computed(function(use, scope: typeof(scope))
                    if not use(needsSplit) then
                        return createWrappedTextLabel(scope, rawText)
                    end

                    return {
                        scope:ForPairs(stableKeys, function(use, scope: typeof(scope), key: number)
                            return key,
                                scope:Computed(function(use, scope: typeof(scope))
                                    local currentPair = use(tokens)[key]
                                    if not currentPair then
                                        return
                                    end

                                    local prefixText = currentPair[1] or ""
                                    local wordText = currentPair[2] or ""
                                    local sepText = currentPair[3] or ""
                                    local blankLineCount = currentPair[5] or 0

                                    if prefixText == "" and wordText == "\n" and sepText == "" then
                                        return createLineBreak(scope, key, blankLineCount)
                                    end

                                    local plainWord = currentPair[4]
                                    local currentProcessor = if plainWord ~= nil
                                        then use(use(flattenedProcessors)[plainWord])
                                        else nil
                                    if typeof(currentProcessor) == "function" then
                                        local result = currentProcessor(scope, {
                                            Text = wordText,
                                            TextSize = textSize,
                                            FontFace = font
                                        })

                                        if result.GuiObject then
                                            if prefixText == "" and sepText == "" then
                                                return createOrderedWrapper(scope, key, result.GuiObject)
                                            end

                                            return scope:Block({
                                                AutomaticSize = Enum.AutomaticSize.XY,
                                                FillDirection = Enum.FillDirection.Horizontal,
                                                VerticalAlignment = Enum.VerticalAlignment.Center,
                                                LayoutOrder = key,

                                                [Children] = {
                                                    if prefixText ~= ""
                                                        then createTextLabel(scope, 1, prefixText)
                                                        else nil,

                                                    createOrderedWrapper(scope, 2, result.GuiObject),

                                                    if sepText ~= "" then createTextLabel(scope, 3, sepText) else nil
                                                }
                                            })
                                        end

                                        local processedText = result.Text or wordText
                                        local processedCombinedText = if type(processedText) == "table"
                                                and processedText.type == "State"
                                            then scope:Computed(function(use, scope: typeof(scope))
                                                return prefixText .. use(processedText) .. sepText
                                            end)
                                            else prefixText .. processedText .. sepText

                                        return createTextLabel(scope, key, processedCombinedText, result[Children])
                                    end

                                    return createTextLabel(scope, key, prefixText .. wordText .. sepText)
                                end)
                        end)
                    }
                end)
            })
        }
    })
end
