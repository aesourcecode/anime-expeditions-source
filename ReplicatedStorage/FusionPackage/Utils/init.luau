--[=[
        @class Util

        Important utilities for UI development.
]=]

local TableUtils = require(script.Table)
local Signal = require(script.Signal)
local Promise = require(script.Promise)
local combineProps = require(script.combineProps)
local isState = require(script.isState)
local splitTime = require(script.splitTime)
local formatTime = require(script.formatTime)
local formatTimeHMS = require(script.formatTimeHMS)
local roundNumber = require(script.roundNumber)
local formatNumber = require(script.formatNumber)
local convertNumber = require(script.convertNumber)
local lerpProgress = require(script.lerpProgress)
local overlay = require(script.overlay)
const overlayColor3 = require("@self/overlayColor3")
const overlayGradient = require("@self/overlayGradient")
local contrast = require(script.contrast)
local getLuminance = require(script.getLuminance)
local debounceCall = require(script.debounceCall)
local deepCopy = require(script.deepCopy)
local deepPeek = require(script.deepPeek)
local deepUse = require(script.deepUse)
local extend = require(script.extend)
local merge = require(script.merge)
local mergeMeta = require(script.mergeMeta)
local isDeepEqual = require(script.isDeepEqual)
local getComponents = require(script.getComponents)
local isValidDragInput = require(script.isValidDragInput)
local getCore = require(script.getCore)
local gsub = require(script.gsub)

-- Text
local color = require(script.RichText.color)
local size = require(script.RichText.size)
local stroke = require(script.RichText.stroke)
local underline = require(script.RichText.underline)
local italicize = require(script.RichText.italicize)
local weight = require(script.RichText.weight)
local transparency = require(script.RichText.transparency)
local strikethrough = require(script.RichText.strikethrough)

export type Signal = Signal.Class

return {
    Table = TableUtils,
    Signal = Signal,
    Promise = Promise,
    combineProps = combineProps,
    isState = isState,
    splitTime = splitTime,
    formatTime = formatTime,
    formatTimeHMS = formatTimeHMS,
    roundNumber = roundNumber,
    formatNumber = formatNumber,
    convertNumber = convertNumber,
    lerpProgress = lerpProgress,
    overlay = overlay,
    overlayColor3 = overlayColor3,
    overlayGradient = overlayGradient,
    contrast = contrast,
    getLuminance = getLuminance,
    debounceCall = debounceCall,
    deepCopy = deepCopy,
    deepPeek = deepPeek,
    deepUse = deepUse,
    extend = extend,
    merge = merge,
    mergeMeta = mergeMeta,
    isDeepEqual = isDeepEqual,
    getComponents = getComponents,
    isValidDragInput = isValidDragInput,
    getCore = getCore,
    gsub = gsub,

    color = color,
    size = size,
    stroke = stroke,
    italicize = italicize,
    underline = underline,
    weight = weight,
    transparency = transparency,
    strikethrough = strikethrough
}
