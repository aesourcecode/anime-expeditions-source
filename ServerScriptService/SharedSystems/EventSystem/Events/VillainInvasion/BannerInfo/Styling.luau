local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FusionPackage = ReplicatedStorage:WaitForChild("FusionPackage")
local Colors = require(FusionPackage:WaitForChild("Colors"))
local Images = require(FusionPackage:WaitForChild("Images"))

return {
    Name = "Villain",
    Description = "Limited villain units!",
    FullDescription = [[
Spend event currency to summon powerful units & skins! Villain Banner units are changed every hour, hosting a new set of units to summon!
The Villain Banner also features a Pity system, guaranteeing Mythic and Secret units within a set amount summons! <font transparency='0.5'>(Pity is reset upon receiving a unit of its respective rarity, regardless of whether it was guaranteed by the Pity system or not.)</font>]],
    Gradient = Colors.Gradients.BrightRed,
    Background = Images.Thumbnails.Itachi,
    LayoutOrder = 5,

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
