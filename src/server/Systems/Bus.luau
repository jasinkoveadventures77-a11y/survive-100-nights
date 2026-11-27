-- A simple event bus: systems can notify each other
-- without needing to know about each other directly.
local Bus = {}

local listeners: { [string]: { (...any) -> () } } = {}

function Bus.on(name: string, fn: (...any) -> ())
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], fn)
end

function Bus.fire(name: string, ...: any)
	local list = listeners[name]
	if not list then
		return
	end
	for _, fn in list do
		task.spawn(fn, ...)
	end
end

return Bus
