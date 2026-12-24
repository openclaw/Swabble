---
title: Development
description: "Format, lint, and test Swabble locally."
---

# Development

Install the same checksum-verified versions of SwiftFormat and SwiftLint as CI.

```bash
bash scripts/install-linters.sh
export PATH="$PWD/.build/linters:$PATH"
```

## Format

```bash
./scripts/format.sh
```

## Lint

```bash
./scripts/lint.sh
```

## Test

```bash
swift test
```

Run the docs-builder regression tests with Node 26:

```bash
node --test scripts/build-docs-site.test.mjs
```

The Pages workflow builds and uploads `dist/docs-site` in a read-only job.
The deployment job waits for that job to finish before looking up the artifact.

## Release build and smoke test

```bash
OUTPUT_DIR="$PWD/dist" scripts/build-release.sh
lipo -archs dist/swabble
dist/swabble health
dist/swabble --help
python3 scripts/test-cli.py dist/swabble
python3 scripts/test-service-install.py dist/swabble
```

Use Xcode 27 on Apple Silicon for the release build. The architecture check must print only `arm64`.

CI runs on `xcode-27` with the image's Xcode 27, runs the docs-builder regression tests with Node 26, installs SwiftFormat and SwiftLint, then runs formatting, linting, Swift tests, a release build, and CLI smoke checks. The deployment target remains macOS 26.

The service smoke check uses a temporary LaunchAgents directory and synthetic versioned binaries. It checks bare and relative invocations, symlink upgrades, and uninstall/status behavior without loading a launchd agent.

## Releases

See [Releasing](releasing.html) for the GitHub Actions signing, notarization, and publication workflow.
