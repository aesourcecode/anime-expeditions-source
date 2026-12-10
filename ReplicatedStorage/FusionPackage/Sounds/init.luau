local SoundService = game:GetService("SoundService")

local soundDirectory = SoundService.SFX
local storedSounds = {}

for _, child: Sound in script:GetChildren() do
    child.Playing = false
end

return setmetatable({}, {
    __index = function(self, key: string)
        local source = script:FindFirstChild(key) or soundDirectory:FindFirstChild(key, true)
        if not source then
            return
        end

        local newSound: Sound = source:Clone()
        newSound.Archivable = false
        newSound.Played:Once(function()
            newSound.Ended:Once(function()
                newSound:Destroy()
            end)
        end)
        return newSound
    end
}) :: typeof(script)
