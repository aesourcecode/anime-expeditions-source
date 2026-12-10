const AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local Zlib128 = require("./Zlib128")

local MeshLoader = {}
MeshLoader.__index = MeshLoader

type Vertex = {
    EMVertexIDs: { number },
    VA_Position: Vector3,
    VertexNormals: { Vector3 },
    VertexUV: Vector2
}
export type SaveData = {
    Triangles: { { EMVertexIDs: { number } } },
    Vertices: { Vertex }
}
export type Class = {
    CreateEditableMesh: (Class) -> EditableMesh?,
    Destroy: (Class) -> (),
    EM: EditableMesh?,
    MeshPart: MeshPart,
    MeshSaveFile: SaveData,
    VA_Offset: Vector3,
    _destroyed: boolean,
    _temporaryPart: MeshPart?
}

function MeshLoader.new(MeshPart: MeshPart, MeshSaveFile: SaveData?): Class?
    if MeshSaveFile then
        const newMeshLoader = setmetatable({
            MeshPart = MeshPart,
            MeshSaveFile = MeshSaveFile,
            VA_Offset = if MeshPart.MeshSize ~= Vector3.zero then MeshPart.Size / MeshPart.MeshSize else MeshPart.Size,
            _destroyed = false
        }, MeshLoader)
        return newMeshLoader :: Class
    end
    return nil
end

function MeshLoader.LoadMeshSaveFile(MeshPart: MeshPart): SaveData?
    local MeshSaveFile = MeshPart:FindFirstChild("MeshSaveFile")

    if MeshSaveFile then
        local EncodedSaveData = MeshSaveFile:GetAttributes()

        if EncodedSaveData.Version == "v0.2.5" or EncodedSaveData.Version == "v0.2.6" then
            if EncodedSaveData.Vertices and EncodedSaveData.Triangles then
                local SaveData = {
                    Vertices = HttpService:JSONDecode(Zlib128.decompress(EncodedSaveData.Vertices)),
                    Triangles = HttpService:JSONDecode(Zlib128.decompress(EncodedSaveData.Triangles))
                }

                for _, Vertex in SaveData.Vertices do
                    Vertex.VertexUV = Vector2.new(Vertex.VertexUV[1], Vertex.VertexUV[2])
                    Vertex.VA_Position =
                        Vector3.new(Vertex.VA_Position[1], Vertex.VA_Position[2], Vertex.VA_Position[3])

                    for index, vertexNormal: {} in Vertex.VertexNormals do
                        Vertex.VertexNormals[index] = Vector3.new(vertexNormal[1], vertexNormal[2], vertexNormal[3])
                    end
                end

                return SaveData
            end
        else
            if EncodedSaveData.Vertices and EncodedSaveData.Triangles then
                local SaveData = {
                    Vertices = HttpService:JSONDecode(Zlib128.decompress(EncodedSaveData.Vertices)),
                    Triangles = HttpService:JSONDecode(Zlib128.decompress(EncodedSaveData.Triangles))
                }

                for _, Vertex in SaveData.Vertices do
                    Vertex.EMVertexIDs = { Vertex.ID }
                    Vertex.VertexUV = Vector2.new(Vertex.VertexUV[1], Vertex.VertexUV[2])
                    Vertex.VA_Position =
                        Vector3.new(Vertex.VA_Position[1], Vertex.VA_Position[2], Vertex.VA_Position[3])
                    Vertex.VertexNormals =
                        { Vector3.new(Vertex.VA_Normal[1], Vertex.VA_Normal[2], Vertex.VA_Normal[3]) }
                end

                for _, Triangle in SaveData.Triangles do
                    Triangle.EMVertexIDs = Triangle.VertexIDs
                end

                return SaveData
            end
        end
    end
    return nil
end

function MeshLoader.Destroy(self: Class)
    if self._destroyed then
        return
    end
    self._destroyed = true
    if self._temporaryPart then
        self._temporaryPart:Destroy()
        self._temporaryPart = nil
    end
    if self.EM then
        self.EM:Destroy()
        self.EM = nil
    end
end

function MeshLoader.CreateEditableMesh(self: Class): EditableMesh?
    if self._destroyed or self.EM then
        return self.EM
    end
    if #self.MeshSaveFile.Vertices == 0 and #self.MeshSaveFile.Triangles == 0 then
        return nil
    end

    const success, failure = pcall(function()
        const mesh = AssetService:CreateEditableMesh()
        assert(mesh, "Cannot allocate EditableMesh. Enable Mesh / Image APIs and check the editable memory budget.")
        self.EM = mesh
        const vertices: { [number]: number } = {}
        const normals: { [number]: number } = {}
        const uvs: { [number]: number } = {}

        for i, Vertex in self.MeshSaveFile.Vertices do
            const position = Vertex.VA_Position / self.VA_Offset
            for index, oldId in Vertex.EMVertexIDs do
                const normal =
                    assert(Vertex.VertexNormals[index], "A saved vertex is missing its corresponding normal.")
                vertices[oldId] = mesh:AddVertex(position)
                normals[oldId] = mesh:AddNormal(normal)
                uvs[oldId] = mesh:AddUV(Vertex.VertexUV)
            end
            if i % 100 == 0 then
                task.wait(0.01)
                if self._destroyed then
                    return
                end
            end
        end

        for i, Triangle in self.MeshSaveFile.Triangles do
            const ids = Triangle.EMVertexIDs
            assert(#ids == 3, "Saved mesh faces must contain three vertex IDs.")
            const faceVertices: { number } = {}
            const faceNormals: { number } = {}
            const faceUVs: { number } = {}
            for _, oldId in ids do
                const vertex = assert(vertices[oldId], "A saved triangle references a missing vertex.")
                const normal = assert(normals[oldId], "A saved triangle references a missing normal.")
                const uv = assert(uvs[oldId], "A saved triangle references a missing UV.")
                table.insert(faceVertices, vertex)
                table.insert(faceNormals, normal)
                table.insert(faceUVs, uv)
            end
            const face = mesh:AddTriangle(faceVertices[1], faceVertices[2], faceVertices[3])
            mesh:SetFaceNormals(face, faceNormals)
            mesh:SetFaceUVs(face, faceUVs)
            if i % 100 == 0 then
                task.wait(0.01)
                if self._destroyed then
                    return
                end
            end
        end

        const part = AssetService:CreateMeshPartAsync(Content.fromObject(mesh), {
            CollisionFidelity = self.MeshPart.CollisionFidelity,
            FluidFidelity = self.MeshPart.FluidFidelity,
            RenderFidelity = self.MeshPart.RenderFidelity
        })
        if self._destroyed then
            part:Destroy()
            return
        end
        self._temporaryPart = part
        -- ApplyMesh also copies texture content; keep the target's current texture.
        part.TextureContent = self.MeshPart.TextureContent
        const displayScale = if self.MeshPart.MeshSize ~= Vector3.zero
            then self.MeshPart.Size / self.MeshPart.MeshSize
            else self.MeshPart.Size
        self.MeshPart:ApplyMesh(part)
        -- ApplyMesh replaces MeshSize; retain the visual scale, not the old bounds.
        self.MeshPart.Size = self.MeshPart.MeshSize * displayScale
        part:Destroy()
        self._temporaryPart = nil
    end)
    if not success then
        self:Destroy()
        error(failure, 0)
    end
    return self.EM
end

return MeshLoader
