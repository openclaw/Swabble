# Changelog

## Unreleased

- Intel Macs are no longer supported. 0.1.4 is the last version that runs on them.
- Give routine Swift and GitHub Actions dependency releases seven days before Dependabot proposes updates.

## 0.1.4 - 2026-12-22

**Highlights:** A blank launch-agent directory can no longer target your default agent, and `status` now reports errors in the config file you specify.

- Reject blank CLI values and launch-agent directory overrides, and report invalid explicit config files in `status`.
- Show subcommand help even when arguments are present, preserving literal `--help` after `--`.

## 0.1.3 - 2026-12-21

**Highlights:** SRT subtitles keep their punctuation and exact timing, invalid `mic set` commands leave your saved preference intact, and documentation builds use a security-patched Node.js release.

- Count spaces and punctuation when splitting SRT cues, keep punctuation at line breaks, and preserve exact millisecond timestamps.
- Reject missing or malformed `mic set` indices without changing the saved preference. Require an input file for `transcribe` and report invalid `--max-length` values before opening it.
- Use Node.js 26.15.1 for documentation tests and builds to address CVE-2026-143945. (#28, thanks @joshavant)
- Update Commander to 0.3.1, SwiftFormat to 0.64.8, and the GitHub Actions used to build the docs.

## 0.1.2 - 2026-11-15

**Highlights:** Keeps launchd services working across bare or relative invocations and upgrades while preserving macOS 26 compatibility.

- Stored an absolute executable path in the launchd agent for bare and relative invocations while preserving stable symlinks across upgrades. (#15, thanks @SebTardif)
- Pin CI and local lint tooling to checksum-verified SwiftFormat 0.63.1 and SwiftLint 0.65.1 so upstream rule changes cannot break unchanged code.
- Build and verify CI and release artifacts with Xcode 27 on macOS 27, retaining the macOS 26 minimum and verifying the x86_64 release under Rosetta.
- Use the shared Swift CLI release workflow for macOS-only signed releases and no-publish rehearsals, replacing the duplicated release pipeline.
- Updated the pinned CI formatter to SwiftFormat 0.63.1.

## 0.1.1 - 2026-10-06

**Highlights:** Updates Commander to 0.3.0, keeping Swabble on the same command-line parser as Peekaboo 4.9 and OpenClaw.

- Updated Commander to 0.3.0, whose parser fails closed on ambiguous or malformed invocations and requires non-optional options.
- Kept `swabble` commands routable under Commander 0.3.0 by resolving the argument tail from the `swabble` root command; the previous full-argv resolution would have reported every command as unknown.

## 0.1.0 - 2026-09-14

**Highlights:** First public release of Swabble brings on-device speech transcription, wake-word hooks, and safer config handling on macOS 26.

- Added supported-locale validation and first-use installation for Apple Speech framework assets.
- Fixed installed and `swift run` CLI routing, added built-in command help, and restored documented option binding for custom config and transcript output paths.
- Protected config and transcript files with private permissions, atomic writes, configured transcript retention, and newline-safe JSONL persistence.
- Copied microphone tap buffers before asynchronous processing and surfaced speech-stream failures instead of silently ending the daemon.
- Honored task cancellation during hook termination cleanup, including when the child exits between polls, by killing surviving hooks and reporting cancellation instead of a timeout. (#12, thanks @SebTardif)
- Fixed hook timeouts being reported as ordinary process exits when termination and process-wait completion raced.
- Stopped `swabble serve` from replacing an existing unreadable config with defaults. Only a missing file is treated as first-run. (#10, thanks @SebTardif)
- Surfaced launchd plist removal errors from `service uninstall` instead of printing bootout after a failed delete. (#9, thanks @SebTardif)
- Enforced hook minimum length, cooldown, timeout, exit-status, and reserved-environment guardrails while preventing partial transcripts from recreating the cooldown state.
- Kept `test-hook` as an explicit wiring probe by bypassing daemon-only minimum-length and cooldown gating.
- Added release-build CLI smoke coverage and regression tests for hook and local-data behavior.
- Added docs-builder regression tests to pull-request CI using Node 26, matching the Pages build runtime. (#5, thanks @vincentkoc)
- Updated Commander to 0.2.4, moved the docs build to Node 26, and refreshed the pinned checkout and Node setup actions.
- Updated the pinned Pages deployment action to 5.0.1 for bounded deployment-status polling with backoff and jitter.
- Pinned SwiftFormat 0.62.1 in CI and applied its conditional-body formatting rules.
- Pinned GitHub Actions dependencies to current immutable release commits.
- Added version reporting and locally signed, notarized universal macOS releases with independent GitHub Actions verification.
