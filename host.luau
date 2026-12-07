--!strict
local ui = tern.ui
local transport = require("./transport")

tern.block.define("request", {
	init = function(_cx, args)
		return { url = args[1] or "", output = "", busy = false }
	end,
	view = function(state)
		return { main = ui.col({
			ui.text({ ui.span("GET " .. state.url) }),
			ui.text({ ui.span(if state.busy then "Sending..." elseif state.output ~= "" then state.output else "Paste a URL and press Enter.") }),
		}) }
	end,
	key = function(state, key, cx)
		if state.busy then return false end
		if key.name == "paste" then
			state.url = key.text or ""
		elseif key.name == "enter" then
			state.busy = true
			transport.send("GET", state.url, "", "", function(response)
				state.busy = false
				state.output = if response.error ~= "" then response.error else response.status .. "\n" .. response.body
				cx:render()
			end)
		else
			return false
		end
		return true
	end,
})
