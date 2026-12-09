--!strict
-- The Postboy request composer and response viewer.
--
-- render(state) draws a block view from the host's draft and result:
--   state.method, state.url, state.headers, state.body  strings
--   state.busy    boolean, true while a request is pending
--   state.result  nil, or { status, headers, body, error } (all strings)
--   state.focus   "url" | "headers" | "body" | nil, the field with the caret
--   state.cursor  UTF-16 offset in the focused field (end of text when nil)
--   state.menu    boolean, the method select's menu is open
--
-- Events the view sends (ids in M.ids; the last id segment is the key):
--   { ev = "focus",  id = ids.url|headers|body }            click in an unfocused field
--   { ev = "edit",   id, from, to, text, cursor, len }      typing, paste or undo in a field
--   { ev = "change", id = ids.method, value = "POST" }      method picked
--   { ev = "toggle", id = ids.method, open = bool }         method menu opened or closed
--   { ev = "action", id = ids.send, act = "send" }          Send clicked; the button ignores clicks while busy

local ui = tern.ui

local M = {}

M.METHODS = { "GET", "POST", "PUT", "PATCH", "DELETE", "HEAD", "OPTIONS" }

-- Text fields in Tab order.
M.ORDER = { "url", "headers", "body" }

-- Node ids. Each id joins the node keys from main down to the control.
M.ids = {
	method = "main.request.line.method",
	url = "main.request.line.url",
	send = "main.request.line.send",
	headers = "main.request.headers_field.headers",
	body = "main.request.body_field.body",
}

local METHOD_DETAIL: { [string]: string } = {
	GET = "read",
	POST = "create",
	PUT = "replace",
	PATCH = "update",
	DELETE = "remove",
	HEAD = "headers only",
	OPTIONS = "capabilities",
}

local function str(v: any): string
	return if type(v) == "string" then v else ""
end

local function method_options(): { any }
	local options = {}
	for _, m in M.METHODS do
		table.insert(options, { value = m, label = m, detail = METHOD_DETAIL[m] })
	end
	return options
end

-- Returns the cursor for the focused field only; other fields get nil.
local function cursor_for(state: any, field: string): number?
	if state.focus == field then
		return if type(state.cursor) == "number" then state.cursor else nil
	end
	return nil
end

local function head_row(state: any): Node
	local meta: { any } = { ui.span("Postboy", "title") }
	local url = str(state.url)
	if state.busy then
		table.insert(meta, ui.span("  sending " .. str(state.method) .. " request…", "muted"))
	elseif url ~= "" then
		table.insert(meta, ui.span("  " .. str(state.method) .. " ", "muted"))
		table.insert(meta, ui.span(url, "muted mono"))
	else
		table.insert(meta, ui.span("  HTTP request composer", "muted"))
	end
	return ui.node("row", { key = "head", role = "postboy.head", gap = "md", align = "center", justify = "between" }, {
		ui.node("text", { key = "title", spans = meta, grow = 1 }),
	})
end

local function request_view(state: any): Node
	local busy = state.busy == true
	local headers = str(state.headers)
	local body = str(state.body)

	local line = ui.node("row", { key = "line", role = "postboy.line", gap = "sm", align = "center" }, {
		ui.node("select", {
			key = "method",
			value = str(state.method),
			open = state.menu == true,
			options = method_options(),
			label = "Method",
			aria = "HTTP method",
		}),
		ui.node("input", {
			key = "url",
			text = str(state.url),
			cursor = cursor_for(state, "url"),
			placeholder = "https://api.example.com/v1/resource",
			icon = "globe",
			mono = true,
			variant = "field",
			aria = "Request URL",
			grow = 1,
		}),
		ui.node("button", {
			key = "send",
			text = "Send",
			variant = "primary",
			icon = "send",
			keys = { "cmd", "enter" },
			busy = busy,
			disabled = if not busy and str(state.url) == "" then "Enter a URL first" else false,
			actions = { click = "send" },
		}),
	})

	local headers_field = ui.node("field", {
		key = "headers_field",
		label = "Headers",
		hint = "One header per line, as Name: value",
	}, {
		ui.node("editor", {
			key = "headers",
			text = headers,
			cursor = cursor_for(state, "headers"),
			placeholder = "Content-Type: application/json",
			variant = "field",
			nowrap = true,
			maxLines = 8,
			aria = "Request headers",
		}),
	})

	local method = str(state.method)
	local no_body = method == "GET" or method == "HEAD"
	local body_field = ui.node("field", {
		key = "body_field",
		label = "Body",
		hint = if no_body and body ~= "" then nil else "Sent unchanged. Set Content-Type in Headers.",
		warning = if no_body and body ~= "" then method .. " requests usually have no body" else nil,
	}, {
		ui.node("editor", {
			key = "body",
			text = body,
			cursor = cursor_for(state, "body"),
			placeholder = '{ "name": "value" }',
			variant = "field",
			maxLines = 14,
			aria = "Request body",
		}),
	})

	return ui.node("col", { key = "request", role = "postboy.request", gap = "md" }, {
		line,
		headers_field,
		body_field,
	})
end

local function response_view(state: any): Node
	local result = state.result
	local children: { Node }

	if state.busy then
		children = {
			ui.node("spinner", {
				key = "spinner",
				style = "dots",
				label = { ui.span("Waiting for " .. str(state.url), "muted") },
			}),
		}
	elseif type(result) ~= "table" then
		children = {
			ui.node("empty", {
				key = "empty",
				variant = "inline",
				frame = true,
				icon = "send",
				title = "No response yet",
				text = "Compose a request above and press Send.",
			}),
		}
	elseif str(result.error) ~= "" then
		children = {
			ui.node("empty", {
				key = "error",
				variant = "inline",
				frame = true,
				tone = "error",
				title = "Request failed",
				text = str(result.error),
			}, {
				ui.button("Retry", { variant = "quiet", size = "sm", icon = "repeat", actions = { click = "send" } }),
			}),
		}
	else
		local status = str(result.status)
		local status_row = ui.node("row", { key = "status", role = "postboy.status", gap = "md", align = "center" }, {
			ui.badge(if status ~= "" then status else "no status", "neutral"),
		})
		children = { status_row, ui.code(str(result.headers)), ui.code(str(result.body)) }
	end

	return ui.node("col", { key = "response", role = "postboy.response", gap = "md" }, {
		ui.rule("Response"),
		ui.node("col", { key = "content", gap = "md" }, children),
	})
end

function M.render(state: any): BlockView
	return {
		main = ui.node("col", { role = "postboy.main", gap = "lg" }, {
			head_row(state),
			request_view(state),
			response_view(state),
		}),
	}
end

return M
