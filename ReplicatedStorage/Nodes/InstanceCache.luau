local CollectionService = game:GetService("CollectionService")

local InstanceCache = {
    _masterStorage = {},
    _attachedStorage = {},
    _cleanerStorage = {},
    _masterTag = "MasterInstance",
    _attachedTag = "AttachedInstance",
    _signatureAttribute = "InstanceSignature",
    _initted = false
}
function InstanceCache:_init()
    CollectionService:GetInstanceRemovedSignal(self._masterTag):Connect(function(masterInstance: Instance)
        if self._masterStorage[masterInstance] == nil then
            return
        end

        for signature, attachedInstance in self._masterStorage[masterInstance] do
            attachedInstance:Destroy()
            self._masterStorage[masterInstance][signature] = nil
        end
        if self._cleanerStorage[masterInstance] then
            for _, t in self._cleanerStorage[masterInstance] do
                if typeof(t) == "thread" then
                    task.cancel(t)
                    continue
                end
                if typeof(t) == "function" then
                    task.spawn(t)
                    continue
                end
                if typeof(t) == "RBXScriptConnection" then
                    t:Disconnect()
                    continue
                end
                if type(t) == "table" then
                    if t.Disconnect then
                        t:Disconnect()
                        continue
                    end
                end
                t:Destroy()
            end
            self._cleanerStorage[masterInstance] = nil
        end
        self._masterStorage[masterInstance] = nil
    end)
    CollectionService:GetInstanceRemovedSignal(self._attachedTag):Connect(function(attachedInstance: Instance)
        local signature = attachedInstance:GetAttribute(self._signatureAttribute)
        if not signature then
            return
        end
        if self._masterStorage[self._attachedStorage[attachedInstance]] == nil then
            return
        end
        if self._masterStorage[self._attachedStorage[attachedInstance]][signature] == nil then
            return
        end
        self._masterStorage[self._attachedStorage[attachedInstance]][signature] = nil
        self._attachedStorage[attachedInstance] = nil
    end)
end
function InstanceCache:_getMasterStorage(masterInstance: Instance)
    if self._masterStorage[masterInstance] == nil then
        self._masterStorage[masterInstance] = {}
        masterInstance:AddTag(self._masterTag)
    end
    return self._masterStorage[masterInstance]
end
function InstanceCache:_getAttachedStorage(masterInstance: Instance, attachedInstance: Instance)
    if self._attachedStorage[attachedInstance] == nil then
        self._attachedStorage[attachedInstance] = masterInstance
        attachedInstance:AddTag(self._attachedTag)
    end
    return self._attachedStorage[attachedInstance]
end
function InstanceCache:_getCleanerStorage(masterInstance: Instance)
    if self._cleanerStorage[masterInstance] == nil then
        self._cleanerStorage[masterInstance] = {}
    end
    return self._cleanerStorage[masterInstance]
end
function InstanceCache:WithAttached(masterInstance: Instance, attachedInstance: Instance, signature: any)
    if not self._initted then
        self._initted = true
        self:_init()
    end
    if masterInstance == nil then
        return
    end
    local attachedObj = InstanceCache:Get(masterInstance, signature)
    if attachedObj == nil then
        attachedObj = attachedInstance:Clone()
        attachedObj.Parent = masterInstance
        InstanceCache:Assign(masterInstance, attachedObj, signature)
    end
    return attachedObj
end
function InstanceCache:AddCleanTask(masterInstance: Instance, t: RBXScriptConnection | Instance | () -> nil)
    if not self._initted then
        self._initted = true
        self:_init()
    end
    if masterInstance == nil then
        return
    end
    self:_getMasterStorage(masterInstance)
    table.insert(self:_getCleanerStorage(masterInstance), t)
end
function InstanceCache:Assign(masterInstance: Instance, attachedInstance: Instance, signature: any)
    if not self._initted then
        self._initted = true
        self:_init()
    end
    if masterInstance == nil then
        return
    end
    local masterStorage = self:_getMasterStorage(masterInstance)
    self:_getAttachedStorage(masterInstance, attachedInstance)

    if masterStorage[signature] == nil then
        attachedInstance:SetAttribute(self._signatureAttribute, signature)
        masterStorage[signature] = attachedInstance
    end
    return attachedInstance
end
function InstanceCache:Get(masterInstance: Instance, signature: any)
    if masterInstance == nil then
        return
    end
    if self._masterStorage[masterInstance] == nil then
        return
    end
    return self._masterStorage[masterInstance][signature]
end
return InstanceCache
