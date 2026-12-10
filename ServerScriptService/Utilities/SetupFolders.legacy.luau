local Folders = {
    ["Enemies"] = game.Workspace,
    ["Units"] = game.Workspace,
    ["Summons"] = game.Workspace,
    ["Filter"] = game.Workspace,
    ["Portals"] = game.Workspace
}

for folderName, parent in Folders do
    local folder = Instance.new("Folder", parent)
    folder.Name = folderName
end
