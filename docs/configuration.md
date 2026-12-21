---
title: Configuration
description: "The JSON config fields Swabble reads at runtime."
---

# Configuration

Swabble reads `~/.config/swabble/config.json`. Use `--config /path/to/config.json` on commands that accept an alternate path.
`swabble setup` creates the file with owner-only permissions and refuses to replace it unless passed `--force`.
`swabble serve` writes defaults only when the file is missing. A corrupt or unreadable config is left in place and surfaced as an error.

```json
{
  "audio": {"deviceName": "", "deviceIndex": -1, "sampleRate": 16000, "channels": 1},
  "wake": {"enabled": true, "word": "clawd", "aliases": ["claude"]},
  "hook": {
    "command": "",
    "args": [],
    "prefix": "Voice swabble from ${hostname}: ",
    "cooldownSeconds": 1,
    "minCharacters": 24,
    "timeoutSeconds": 5,
    "env": {}
  },
  "logging": {"level": "info", "format": "text"},
  "transcripts": {"enabled": true, "maxEntries": 50},
  "speech": {"localeIdentifier": "en_US", "etiquetteReplacements": false}
}
```

The sample uses `en_US`. Setup uses the current system locale for `speech.localeIdentifier`.

## Audio

`deviceIndex` and `deviceName` reserve the preferred input selection. Live selection is not wired yet; `serve` currently uses the system default input.

## Wake

`enabled` controls wake-gating. The default wake word is `clawd`, with `claude` as an alias. Use `swabble serve --no-wake` to bypass the wake requirement for one session.

## Hook

`command` is the executable path. Setup leaves it empty. Set it before starting the daemon, for example to `/bin/echo` for a local test. `args` are passed before the final rendered transcript argument. `${hostname}` in `prefix` is replaced before execution.

`cooldownSeconds`, `minCharacters`, and `timeoutSeconds` keep noisy partial transcripts from spamming the hook.
