# spot-nvim

A Neovim plugin to control Spotify through the Web API.

## Features

- Automated Auth: One command to authenticate in your browser.
- Playback Control: Play/Pause, Skip Next, Skip Previous.
- Auto-Refresh: Automatically refreshes access tokens.

## Installation

Use your favorite plugin manager. For example, with [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
    "your-username/spot-nvim",
    opts = {
        client_id = "YOUR_SPOTIFY_CLIENT_ID",
        client_secret = "YOUR_SPOTIFY_CLIENT_SECRET",
        -- "auto" (default) uses the browser flow locally and a manual
        -- copy-paste flow when Neovim is running over SSH.
        -- Set to "browser" or "manual" to force either flow.
        auth_method = "auto",
    }
}
```

## Setup

1. Create a Spotify App at the [Spotify Developer Dashboard](https://developer.spotify.com/dashboard).
2. Add http://127.0.0.1:8888/callback to your Redirect URIs.
3. Run :SpotifyAuth in Neovim to link your account.

## Commands

| Command | Description |
| :--- | :--- |
| :SpotifyAuth | Start the authentication flow |

## Authentication over SSH

When Neovim runs on a remote machine (e.g. via SSH), the browser can't open there,
so the plugin detects the SSH session and switches to a manual flow automatically:

1. Run `:SpotifyAuth`. It prints an authorize URL.
2. Open that URL in a browser on your **local** machine.
3. Authorize. The browser will be redirected to `http://127.0.0.1:8888/callback?code=...`
   and fail to load the page — this is expected, nothing is listening on that port locally.
4. Copy the full redirect URL (or just the `code=` value) from the browser's address bar
   and paste it into the prompt in Neovim. The token is exchanged and saved as usual.

## API

```lua
local spot = require("spot-nvim")

spot.toggle_play_pause()
spot.skip_next()
spot.skip_prev()
spot.get_current_playing()
```

