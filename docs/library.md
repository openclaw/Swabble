---
title: Library
description: "Use Swabble as a SwiftPM library."
---

# Library

Swabble exposes the `Swabble` product for apps that want the Speech pipeline, config loader, hook runner, and transcript store without invoking the CLI.

```swift
// Package.swift
dependencies: [
    .package(url: "https://github.com/openclaw/swabble.git", from: "0.1.4"),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [.product(name: "Swabble", package: "swabble")]
    ),
]
```

Swabble supports Apple Silicon Macs running macOS 26 or later and uses Swift 6.2 language mode.

