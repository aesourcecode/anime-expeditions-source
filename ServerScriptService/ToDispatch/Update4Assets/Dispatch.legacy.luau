local ServerStorage = game:GetService("ServerStorage")
local Assets = ServerStorage:WaitForChild("Assets")

for _, assetFolder in script.Parent:GetChildren() do
    if not assetFolder:IsA("Folder") then
        continue
    end

    for _, asset in assetFolder:GetChildren() do
        if Assets[assetFolder.Name]:FindFirstChild(asset.Name) then
            continue
        end
        asset.Parent = Assets[assetFolder.Name]
    end
    assetFolder:Destroy()
end
