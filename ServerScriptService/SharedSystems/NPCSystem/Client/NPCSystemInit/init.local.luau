-- fix the load order... the load order has been broken for EVER seemingly. i did not full
-- fix the entire game either. i only dealt with expedition fix was cache being created
-- but not given out to others, NOW it gives out the cache, not just the newly added
-- information. only truly fixed for the files underneith this script though

require(script.ClientNPCReplica) -- OnNew first
require(script.ClientNPCModel) -- create + listen
require(script.ClientExpeditionsNPC) -- weld
require(script.ClientDialogueRequests)
