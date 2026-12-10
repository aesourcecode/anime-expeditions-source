local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Maps = require(ReplicatedStorage.Shared.Information.Maps)
local Constants = require(ReplicatedStorage.FusionPackage.Constants)
local Images = require(ReplicatedStorage.FusionPackage.Images)
local Colors = require(ReplicatedStorage.FusionPackage.Colors)

export type Model = {
    CameraDistance: number?,
    CameraOffset: Vector3?,
    CameraRotation: number?,
    Hidden: boolean?,
    Index: number?,
    LabelPosition: UDim2?,
    ViewportPosition: UDim2?,
    ZIndex: number?
}
export type Styling = {
    Background: string?,
    Description: string?,
    FullDescription: string?,
    Gradient: ColorSequence?,
    LayoutOrder: number?,
    Models: { [string]: { [number]: Model } }?,
    Name: string?
}

const BannerStyling: { [string]: Styling } = {}

BannerStyling.Standard = {
    Name = "Standard",
    Description = "Secret unit obtainable!",
    FullDescription = [[
Spend Gems to summon powerful units! Standard Banner units are changed every hour, hosting a new set of units to summon!
The Standard Banner also features a Pity system, guaranteeing Mythic and Secret units within a set amount summons! <font transparency='0.5'>(Pity is reset upon receiving a unit of its respective rarity, regardless of whether it was guaranteed by the Pity system or not.)</font>]],
    Gradient = Colors.Gradients.BrightBlue,
    Background = Maps.PreviewInfo.Dressrosa.PreviewImage,
    LayoutOrder = 10,

    Models = {
        Mythic = {
            [2] = {
                ViewportPosition = UDim2.fromScale(0.275, 0.5),
                LabelPosition = UDim2.fromScale(0.275, 0.6),
                CameraDistance = 13,
                CameraRotation = 0.5,
                CameraOffset = Vector3.new(0, 0.25, 0),
                ZIndex = 1,
                Index = 1
            },
            [1] = {
                LabelPosition = UDim2.fromScale(0.5, 0.7),
                CameraDistance = 12,
                CameraOffset = Vector3.new(0, 0.65, 0),
                ZIndex = 2,
                Index = 2
            },
            [3] = {
                ViewportPosition = UDim2.fromScale(0.725, 0.5),
                LabelPosition = UDim2.fromScale(0.725, 0.6),
                CameraDistance = 13,
                CameraRotation = -0.5,
                CameraOffset = Vector3.new(0, 0.25, 0),
                ZIndex = 1,
                Index = 3
            }
        },
        Secret = {
            [1] = {
                ViewportPosition = UDim2.fromScale(0.4, 0.5),
                CameraDistance = 11,
                CameraOffset = Vector3.new(0, -0.5, 0),
                Hidden = true,
                ZIndex = 0,
                Index = 4
            }
        }
    }
}

BannerStyling.Mini = {
    Name = "Mini",
    Description = "Refreshes frequently!",
    FullDescription = [[
Spend Gems to summon powerful units! Mini Banner units are changed every half an hour, hosting a new set of units to summon!
The Mini Banner also features a Pity system, guaranteeing Mythic units within a set amount summons! <font transparency='0.5'>(Pity is reset upon receiving a unit of its respective rarity, regardless of whether it was guaranteed by the Pity system or not.)</font>]],
    Gradient = Colors.Gradients.Green,
    Background = Maps.PreviewInfo.SchoolGrounds.PreviewImage,
    LayoutOrder = 20,

    Models = {
        Mythic = {
            [1] = {
                LabelPosition = UDim2.fromScale(0.5, 0.6),
                CameraDistance = 12,
                CameraOffset = Vector3.new(0, 0.25, 0),
                ZIndex = 2,
                Index = 1
            }
        },

        Legendary = {
            [1] = {
                ViewportPosition = UDim2.fromScale(0.275, 0.5),
                LabelPosition = UDim2.fromScale(0.275, 0.7),
                CameraDistance = 13,
                CameraRotation = 0.5,
                CameraOffset = Vector3.new(0, 0.65, 0),
                ZIndex = 1,
                Index = 2
            }
        },

        Epic = {
            [1] = {
                ViewportPosition = UDim2.fromScale(0.725, 0.5),
                LabelPosition = UDim2.fromScale(0.725, 0.7),
                CameraDistance = 12,
                CameraRotation = -0.5,
                CameraOffset = Vector3.new(0, 0.65, 0),
                ZIndex = 1,
                Index = 3
            }
        }
    }
}

BannerStyling.NewPlayerEvent = {
    Name = "Beginner's",
    Description = "Starter Event!",
    FullDescription = [[
Spend Gems earned from the Beginner event to summon powerful release units and build your first team! The Beginner Banner’s lineup is locked to a curated roster of launch units and does not rotate over time.

The Beginner Banner also features a special Pity system, guaranteeing a Mythic unit within a set number of summons, and the event quests grant enough currency to reach this Pity! <font transparency='0.5'>(Pity is reset upon receiving a unit of its respective rarity, regardless of whether it was guaranteed by the Pity system or not.)</font>]],
    Gradient = Colors.Gradients.Blue,
    Background = Maps.PreviewInfo.SchoolGrounds.PreviewImage,
    LayoutOrder = 0,

    Models = {
        Mythic = (function()
            local output = {}

            for index = 1, 4 do
                table.insert(output, {
                    ViewportPosition = UDim2.fromScale(0.0625 + 0.175 * index, 0.7),
                    LabelPosition = UDim2.fromScale(0.0625 + 0.175 * index, 0.7 + (index % 2) * 0.05),
                    CameraDistance = 15.5,
                    CameraOffset = Vector3.new(0, 0.25, 0),
                    ZIndex = 2,
                    Index = index + 4
                })
            end
            for index = 1, 4 do
                table.insert(output, {
                    ViewportPosition = UDim2.fromScale(0.125 + 0.15 * index, 0.5),
                    LabelPosition = UDim2.fromScale(0.125 + 0.15 * index, 0.2 + (index % 2) * 0.05),
                    CameraDistance = 15.5,
                    CameraOffset = Vector3.new(0, 0.25, 0),
                    ZIndex = 1,
                    Index = index
                })
            end

            return output
        end)()
    }
}

-- Boss Rush
local bossRushMaps = Maps:GetOrderedMaps("BossRush")
local previewImages = {
    BeniBossRush = Images.Thumbnails.FireForce
}
for _, mapName in bossRushMaps do
    local previewInfo = Maps.PreviewInfo[mapName]
    if not previewInfo then
        continue
    end

    local mapData = Maps:GetMapData("BossRush", mapName) or {}
    local mapPreviewInfo = mapData.PreviewInfo or {}

    BannerStyling[mapName .. "Banner"] = {
        Name = `{previewInfo.DisplayName} Secret`,
        Description = `Exchange ${mapName}Token to receive various rewards and potentially recruit $%s!`,
        FullDescription = [[
Spend currency earned from Boss Rush to obtain various rewards, with a chance for an exclusive Boss Rush Secret-rarity unit!

Boss Rush Banners also feature a Pity system, guaranteeing a Secret unit within a set number of summons! <font transparency='0.5'>(Pity is reset upon receiving a unit of its respective rarity, regardless of whether it was guaranteed by the Pity system or not.)</font>]],
        Gradient = mapPreviewInfo.GamemodeGradient or Constants.GamemodeGradients.BossRush,
        Background = previewImages[mapName] or previewInfo.PreviewImage,

        Models = {
            Secret = { [1] = {} }
        }
    }
end

return BannerStyling
