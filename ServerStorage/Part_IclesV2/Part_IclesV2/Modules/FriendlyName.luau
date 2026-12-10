--[[
    Qwinkle's Part-Icles, a Roblox Studio plugin by Qwinkle (QwinkleTee).
    Copyright (C) 2026 Qwinkle. All rights reserved.
    Use is governed by the LICENSE script at the root of this plugin:
    no redistribution, resale or repackaging of the plugin or its code.
]]

--[[
    FriendlyName  -  safe asset Names for CreateAssetAsync uploads.
    Roblox moderation can ban an upload named like `Spritesheet_8942146902_9` (ids, an underscore
    before digits), so uploads are named one safe noun plus a frame number with no separator.
]]

local FriendlyName = {}

local WORDS = {
    "Petal",
    "Bloom",
    "Sparkle",
    "Glimmer",
    "Wisp",
    "Cloud",
    "Mist",
    "Star",
    "Comet",
    "Aurora",
    "Prism",
    "Crystal",
    "Ember",
    "Flake",
    "Dawn",
    "Dusk",
    "Meadow",
    "Brook",
    "Stream",
    "Pebble",
    "Shell",
    "Coral",
    "Pearl",
    "Opal",
    "Jade",
    "Amber",
    "Topaz",
    "Quartz",
    "Lily",
    "Daisy",
    "Tulip",
    "Iris",
    "Maple",
    "Willow",
    "Cedar",
    "Birch",
    "Fern",
    "Moss",
    "Clover",
    "Ivy",
    "Breeze",
    "Whisper",
    "Echo",
    "Halo",
    "Beam",
    "Glow",
    "Spark",
    "Twinkle",
    "Drift",
    "Ripple",
    "Bubble",
    "Foam",
    "Snowdrop",
    "Dewdrop",
    "Sunbeam",
    "Moonbeam",
    "Starlet",
    "Lantern",
    "Beacon",
    "Candle",
    "Lamplight",
    "Firefly",
    "Lightning",
    "Flicker",
    "Feather",
    "Plume",
    "Quill",
    "Frond",
    "Bough",
    "Bud",
    "Sprig",
    "Seed",
    "Acorn",
    "Berry",
    "Honey",
    "Nectar",
    "Velvet",
    "Silk",
    "Linen",
    "Cotton"
}

-- A random safe word.
function FriendlyName.base()
    return WORDS[math.random(#WORDS)]
end

-- "Petal" + 3 -> "Petal3"; no underscore, which moderation flags.
function FriendlyName.frame(base, idx)
    return base .. tostring(idx)
end

return FriendlyName
