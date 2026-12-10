--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

-- The two tool decks (WidgetDeck): "Re:" holds the Size and Time pages (Resize / Retime),
-- "PropertyTools" Clipboard and Shifter. Page refs keep the panel names QOLWiring,
-- SelectionHandler and Actions read (ResizePanel is the Size page, and so on). Either
-- deck splits into one panel per page (DeckSplit). Sizes and content come from the mode's
-- builders (ToolPanels.builders()).

local W = require(script.Parent.Widgets)
local TP = require(script.Parent.ToolPanels)
local DeckPages = require(script.Parent.DeckPages)

local ToolDecks = {}

local function merge(into, refs)
    for key, value in pairs(refs) do
        into[key] = value
    end
end

function ToolDecks.build(sg, TypeRegistry)
    local refs = {}
    local builders = TP.builders()
    -- A size of the mode's deck layout, asked again when the layout changes (Relayout).
    local function sized(key)
        return function()
            return builders.deckLayout()[key]
        end
    end

    -- A page is labelled by its key and sized by the deck layout's entry of that name.
    local function pagesOf(deck)
        local pages = {}
        for _, key in ipairs(DeckPages[deck]) do
            table.insert(pages, { key = key, label = key, height = sized(key) })
        end
        return pages
    end

    local re = W.makeDeck(sg, {
        name = "ReDeck",
        title = "Re:",
        titleWidth = 20,
        trayTitle = "Re: Size/Time",
        width = sized("ReWidth"),
        minWidth = sized("ReMinWidth"),
        pages = pagesOf("ReDeck")
    })
    merge(refs, builders.buildResize(re.Pages.Size))
    merge(refs, builders.buildRetime(re.Pages.Time))
    refs.ReDeck = re.Frame
    refs.ReDeckApi = re.api
    refs.ReDeckSolos = re.Solos

    local props = W.makeDeck(sg, {
        -- Opens at the narrowest it may be dragged to: more width only takes room from
        -- the scene.
        name = "PropertyToolsDeck",
        trayTitle = "PropertyTools",
        width = sized("ToolsWidth"),
        minWidth = sized("ToolsMinWidth"),
        fitWidth = true,
        pages = pagesOf("PropertyToolsDeck")
    })
    merge(refs, builders.buildClipboard(props.Pages.Clipboard, TypeRegistry))
    merge(refs, builders.buildShifter(props.Pages.Shifter, TypeRegistry))
    refs.PropertyToolsDeck = props.Frame
    refs.PropertyToolsDeckApi = props.api
    refs.PropertyToolsDeckSolos = props.Solos

    return refs
end

return ToolDecks
