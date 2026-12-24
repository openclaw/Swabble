# Swabble

![Swabble banner](docs/assets/readme-banner.jpg)

Swabble listens for a wake word on Apple Silicon Macs running macOS 26 or later and runs a command with the transcript. Apple's Speech framework transcribes audio on the Mac. macOS may download speech assets on first use. Your command controls what happens to the text.

## Install

Download the signed and notarized arm64 binary from [GitHub Releases](https://github.com/openclaw/Swabble/releases/latest) or [build from source](https://swabble.ai/install.html) with Swift 6.2 or later. For Intel Macs, use [Swabble 0.1.4](https://github.com/openclaw/Swabble/releases/tag/v0.1.4).

## Try a hook

```bash
swabble --version
swabble setup
```

Set `hook.command` in `~/.config/swabble/config.json` to `/bin/echo` for a local test. Setup leaves this field empty and only overwrites an existing file with `--force`.

```bash
swabble test-hook "hello world"
swabble serve
```

Say “Clawd” or “Claude” followed by at least 24 characters of speech. Swabble strips the wake word and calls your command with the configured arguments and a final argument containing the prefix and transcript. The [hook reference](https://swabble.ai/hooks.html) describes the environment, cooldown, and timeout. Use `serve --no-wake` to skip the wake requirement.

The daemon uses the system default input. Run `swabble doctor` to check authorization and `swabble status --json` for the wake settings and recent transcripts. Configuration and transcript files are owner-only. See [configuration](https://swabble.ai/configuration.html) for storage settings and [CLI commands](https://swabble.ai/cli.html) for launchd and other options.

## Transcribe a file

```bash
swabble transcribe recording.m4a --format srt --max-length 40 --output out.srt
```

Omit `--format` and `--output` to print plain text. Run `swabble <command> --help` for options.

## Development

```bash
swift build
swift test
swift run swabble --help
```

The [development guide](docs/development.md) covers pinned linters, docs tests, and CLI smoke checks. The [library guide](docs/library.md) shows how to use the Swabble SwiftPM product for speech recognition, configuration, hooks, and transcript storage.
