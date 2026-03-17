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
| :SpotifyAuth | Start the automated authentication flow |

## API

```lua
local spot = require("spot-nvim")

spot.toggle_play_pause()
spot.skip_next()
spot.skip_prev()
spot.get_current_playing()
```

## License

MIT
