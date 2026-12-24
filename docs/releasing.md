---
title: Releasing
description: "Build, sign, notarize and publish Swabble through GitHub Actions."
---

# Releasing

`.github/workflows/release.yml` owns official releases. It builds the arm64 macOS CLI, signs with **OpenClaw Foundation (FWJYW4S8P8)**, notarizes the exact ZIP, verifies the retained assets on fresh runners, and then publishes GitHub Releases. Local scripts do not publish or sign official releases.

The caller pins `openclaw/release-workflows/.github/workflows/release-swift-cli.yml` to a commit that supports `macos-arm64-only: true`. Keep that pin until the shared `v1` tag includes this option. The helper dylib, Linux archive and resource-bundle requirement are disabled. Swabble supplies metadata validation and an arm64 build adapter. The shared workflow freezes the source and handles signing, notarization, independent verification and publication. There is no npm package or Sparkle feed.

## Prepare a release

Finalize one dated `## X.Y.Z - YYYY-MM-DD` section in `CHANGELOG.md`, preserving contributor credit. Keep an empty `## Unreleased` heading above it in the same PR. Actions cannot open a follow-up PR in this repository. Synchronize `Sources/swabble/Version.swift` and versioned documentation. Land the preparation PR and wait for successful **push CI on that exact main commit**.

Only after release authorization, push a signed annotated `vX.Y.Z` tag at a commit reachable from protected main. The signature must verify against `.github/release-allowed-signers`. The pipeline never creates or moves tags and refuses any existing GitHub Release, including a draft. After a partial publish failure, inspect and resolve the existing draft explicitly; a rerun cannot overwrite it.

## Rehearse without publishing

Run from protected main after its push CI is green:

```sh
gh workflow run release.yml --repo openclaw/Swabble --ref main \
  -f version=0.1.4 -F dry_run=true
```

Dispatch defaults to `dry_run: true`; a live dispatch is refused. Rehearsals use the exact current main commit even when the version already has a tag. They validate the dated notes and metadata, build the arm64 CLI, import an ephemeral signing keychain, sign and notarize, check the exact archive/inventory/checksum, and run native CLI smoke tests. They upload only Actions artifacts and never create tags, drafts, releases, or Homebrew changes. Notarization does submit the candidate ZIP to Apple.

The signer never checks out or executes source. Build and verification jobs receive no signing secrets or release-write token. Run-scoped immutable Actions artifacts bind frozen notes, raw binaries, signed outputs, and both verifier attestations. Publication checks every retained asset against the verifier digest records, redownloads the draft, compares all bytes, and only then makes it public. Signing keychains and App Store Connect files are removed even after failure.

## Channels and verification

The shared GitHub release contains `swabble-macos.zip`, `SHA256SUMS`, `ASSET-INVENTORY.json`, `SIGNING-MANIFEST.json`, and `RELEASE-NOTES.md`. The ZIP contains only `swabble`. The inventory records the `darwin_arm64` target, repository, frozen commit, version tag, dry-run status, archive size, and SHA-256; the signing manifest records the stable identifier `com.steipete.swabble`, architectures, and Foundation Team ID. The checksum manifest covers every other release asset. Historical releases retain their original inventories.

The arm64 binary must pass strict signature, stable identity, architecture, and online notarization checks. The signer applies hardened runtime and secure timestamps; source metadata validation checks the embedded version inputs, and execution checks the CLI version and help. The frozen microphone entitlement is applied while signing; `minimum-macos-version: 26` preserves the supported OS floor. The release adapter uses Xcode 27 with an explicit macOS 26 deployment target. The `xcode-27` runners execute the CLI natively. Run `scripts/check-macos-artifact.sh swabble-macos.zip` to check that the executable contains only arm64. Standalone Mach-O files cannot be stapled; online `codesign --check-notarization -R=notarized` is the ticket check. CLI version/help smoke does not request microphone or Speech permissions.

There is no Homebrew formula to update.

Host tests do not replace a natural-download Gatekeeper and real microphone/Speech permission check.

## Repository secrets

Set `MACOS_SIGNING_P12`, `MACOS_SIGNING_P12_PASSWORD`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `ASC_PRIVATE_KEY_P8` from the release credentials in Molty. No tap credential is needed. Never commit private signing keys or credential locators. `.github/release-allowed-signers` contains only the public tag-signing key.

Keep local read-only metadata, artifact, and historical-release verification helpers for diagnosis. The former self-contained source validator, CI verifier, keychain tests, and workflow-specific architecture tests have been removed; the shared archetype tests those boundaries. `scripts/test-release-caller.py` checks the thin caller and its metadata/build contracts. The schema-1 verifier accepts the original binaries for 0.1.0 and 0.1.1 by exact SHA-256 and checks the signatures of all their slices. The schema-1 helpers do not validate the shared workflow inventory.

After a successful authorized release, compare GitHub notes and checksums with the finalized changelog and confirm that `Unreleased` is still present. Infrastructure migrations do not add product changelog entries.
