--[[

UpdateScheduleHandler.legacy

Replicates optional update schedules from the shared config snapshot, including local
Studio overrides. Unparseable schedule times are omitted from the replicated values.

--]]

const ConfigProvider = require("@game/ServerStorage/Modules/ConfigProvider")
const ReplicaService = require("@game/ServerStorage/Modules/ReplicaServerBindings")
const config = ConfigProvider.getConfigAsync()
const replica = ReplicaService.New({
    Token = ReplicaService.Token("UpdateSchedule"),
    Data = {
        Updates = {}
    }
})
replica:Replicate()

const function parseTime(value: any)
    const success, result = pcall(os.time, value)
    if success then
        return result
    end
end

const function updateReplica()
    const updateSchedule = config:GetValue("UpdateSchedule") or {}
    const output = {}

    for update, schedule in updateSchedule do
        const parsedSchedule = {}

        for key, value in schedule do
            parsedSchedule[key] = parseTime(value)
        end
        output[update] = parsedSchedule
    end

    replica:Set({ "Updates" }, output)
end
config.UpdateAvailable:Connect(updateReplica)
updateReplica()
