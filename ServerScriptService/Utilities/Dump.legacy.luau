local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HTTP = game:GetService("HttpService")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Nodes = require(ReplicatedStorage:WaitForChild("Nodes"))

local Colors = require(FusionPackage:WaitForChild("Colors"))
local Information = require(Shared:WaitForChild("Information"))
local TableUtils = require(Shared:WaitForChild("Utils"):WaitForChild("Table"))

Information:WaitForSync()

local function color3ToHex(color: Color3)
    local r = math.floor(color.R * 255)
    local g = math.floor(color.G * 255)
    local b = math.floor(color.B * 255)
    return string.format("#%02X%02X%02X", r, g, b)
end

local colorsData = {}
for colorName, color in Colors do
    if typeof(color) == "Color3" then
        colorsData[colorName] = color3ToHex(color)
    end
end

local gradientsData = {}
for gradientName, gradient in Colors.Gradients do
    if typeof(gradient) == "ColorSequence" then
        local stops = {}
        for _, keypoint in ipairs(gradient.Keypoints) do
            table.insert(stops, {
                offset = keypoint.Time,
                color = color3ToHex(keypoint.Value)
            })
        end
        gradientsData[gradientName] = stops
    end
end

-- Example output colorsData["Red"] -> "#FF4141" gradientsData["Health"] -> { { offset=0,
-- color="#5A991B" }, { offset=1, color="#96FF2E" } }

local informationToDump = {
    PassivesData = Information.Passives.Passives,
    AbilitiesData = Information.Abilities.Abilities,
    StatusEffectsData = Information.StatusEffects.Effects,
    EnemiesData = Information.Enemies.List,
    TraitsData = Information.Traits.TraitData,
    Keywords = Information.Keywords.Keywords,
    EvolutionData = Information.Evolutions.Recipes,

    ColorsData = colorsData,
    GradientsData = gradientsData
}
for key, values in informationToDump do
    informationToDump[key] = TableUtils.Copy(values, true)
end

for assetType in Information.AssetTypes do
    local assets = Information:GetAssetsByType(assetType)
    if not assets then
        continue
    end

    informationToDump[assetType .. "Data"] = TableUtils.Copy(assets, true)

    if assetType == "Unit" then
        for key, value in informationToDump[assetType .. "Data"] do
            if typeof(value) == "table" and value.UpgradeInfo then
                local upgradeInfo = value.UpgradeInfo
                local newUpgradeInfo = {}

                for oldIndex, data in pairs(upgradeInfo) do
                    local newIndex = oldIndex + 1
                    newUpgradeInfo[newIndex] = data
                end

                value.UpgradeInfo = newUpgradeInfo
            end
        end
    end
end

local hook = "https://devtrack-backend-production.up.railway.app/api/roblox-dump/webhook"
local secret = "2B^xjn7DK*R*_cYa"

local function dump(dumpName)
    local respond = HTTP:RequestAsync({
        Url = hook,
        Method = "POST",

        Headers = {
            ["Content-Type"] = "application/json",
            ["X-Roblox-Secret"] = secret
        },

        Body = HTTP:JSONEncode({
            event = dumpName or "UNDEFINED",
            changes = {
                "UNDEFINED"
            },
            ts = os.time(),
            content = informationToDump
        })
    })

    if not respond.Success then
        warn("UNABLE TO POST!")
        warn(respond)
        return
    end

    print("Posted")
    print(respond)
end

Nodes.DUMP_INFORMATION:IgnoreClient()
Nodes.DUMP_INFORMATION:Connect(function(dumpName)
    dump(dumpName)
end)
