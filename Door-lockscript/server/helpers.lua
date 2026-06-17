ServerHelpers = {}

function ServerHelpers.notifyClient(target, message)
    TriggerClientEvent('doorlock:notify', target, message)
end
