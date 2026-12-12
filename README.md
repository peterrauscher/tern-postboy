# Postboy

Postboy is a Tern plugin for sending HTTP requests. You write the request in a block beside the focused pane, Postboy sends it with curl, and the response shows up below the request.

## Install

Install it from GitHub:

```sh
tern plugin install github.com/peterrauscher/tern-postboy
```

To work on the plugin, clone it and link the checkout so Tern reloads your edits:

```sh
git clone https://github.com/peterrauscher/tern-postboy.git
cd tern-postboy
tern plugin link .
```

Postboy runs curl on the host that runs your panes. To send requests from a remote host, install Postboy there too. It looks for `curl` on the daemon's `PATH` first, then in `/usr/bin`, `/opt/homebrew/opt/curl/bin`, `/opt/homebrew/bin` and `/usr/local/bin`.

## Send a request

Choose **New Postboy request** in the command palette. Tern opens a block beside the focused pane. Each block keeps its own draft and last response.

| Field | What to enter |
| --- | --- |
| Method | Choose an HTTP method from the menu. |
| URL | Enter the full URL, such as `https://example.com/api`. |
| Headers | Enter one `Name: value` pair per line. Postboy skips blank lines. |
| Body | Enter the text to send. Set `Content-Type` in the headers if the server needs it. |

Click **Send** to see the HTTP status, response headers and body. Postboy disables Send until the request finishes. If the URL is invalid or the connection fails, Postboy shows the error and a **Retry** button.

Postboy colors the status badge by its class (2xx, 3xx, 4xx or 5xx). It highlights JSON, HTML, XML, JavaScript, CSS and YAML bodies based on the `Content-Type` header. When the header names none of those, a body that starts with `{` or `[` shows as JSON and one that starts with `<` shows as HTML. Postboy shows the first 256 KB of a longer body, and only the size of a binary one.

Postboy shows redirect responses without following them. Requests time out after 30 seconds. The response body limit is 8 MiB.

## Paste a curl command

Paste a curl command into any field to fill the method, URL, headers and body. Postboy never runs the command. If the paste contains a shell variable, reads a file, or uses a flag Postboy doesn't know, Postboy inserts it as plain text.

Postboy reads `-X`, `-H`, `-d` and the other `--data` flags, `--json`, `-G`, `-I`, `-b`, `-A`, `-e`, `-u` and `--oauth2-bearer`. It skips flags that don't change the request, such as `-s`, `-L` and `-k`. A `$` prompt copied in front of `curl` is fine.

## Keyboard shortcuts

| Key | Action |
| --- | --- |
| Tab or Shift+Tab | Move forward or back through the URL, headers and body fields. |
| Enter in the URL field | Send the request. |
| Command+Enter or Control+Enter | Send the request from any field. |
| Option+Up or Option+Down | Select the previous or next method. |
| Up or Down | Move one line. At the first or last line, move to the adjacent field. |
| Home or End | Jump to the start or end of the line. |
| Escape | Close the method menu. |

To replace selected text, turn on **Native composer editing** under **Settings > Terminal**. Select text with the mouse or hold Shift and use the arrow keys, then paste.

## Privacy

Postboy keeps drafts and responses in memory and saves no request history. Reloading the plugin or restarting the Tern daemon clears each block.

## Open a request from another plugin

Call `cx:new_block` in the plugin's window code. The URL and method are both optional. Postboy uses `GET` if it does not recognize the method.

```luau
cx:new_block("tern-postboy.request", { "https://example.com/api", "POST" })
```

## Files

| File | What it does |
| --- | --- |
| `plugin.toml` | Plugin manifest. Declares the `request` block. |
| `window.luau` | Adds **New Postboy request** to the command palette. |
| `host.luau` | Holds each block's draft and response, and handles keys and edits. |
| `view.luau` | Draws the request form and the response. |
| `transport.luau` | Checks the request and runs curl without a shell. |
| `curl.luau` | Turns a pasted curl command into a draft. |
| `postboy.css` | Sets field widths, fonts and scrolling. |
