---
title: Spec
description: "How Swabble processes live audio, file transcription, and hooks."
---

# How Swabble processes audio

## Microphone input

`serve` loads the [JSON config](configuration.md) and starts `SpeechPipeline`. It requests Speech authorization, checks locale support, and installs any required speech assets. It copies each audio buffer before the engine tap returns. `BufferConverter` converts the copy to the format requested by `SpeechAnalyzer`.

`SpeechTranscriber` produces partial and final results. Swabble looks for the configured wake word and aliases anywhere in each result, ignoring case. `--no-wake` skips that check. The daemon removes wake terms before passing the trimmed text to [HookRunner](hooks.md).

## Transcript storage

When a hook succeeds and transcript storage is enabled, Swabble retains up to `transcripts.maxEntries` entries as JSON lines in `~/Library/Application Support/swabble/transcripts.log`. The default is 50. `status` and `tail-log` read recent entries from this file.

## File transcription

`transcribe` reads a media file with `AVAudioFile`. It requests audio time ranges only for SRT output. Subtitles use the first and last timed runs in each cue. Plain text includes the full transcript without timestamps.
