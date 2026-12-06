--!strict
local ui = tern.ui

tern.block.define("request", {
	init = function()
		return {}
	end,
	view = function()
		return { main = ui.text({ ui.span("Postboy") }) }
	end,
})
