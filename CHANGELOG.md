# Changelog

## 0.1.6 — Forever and Retail

See the [0.1.6 release notes](docs/releases/0.1.6.md) for the new Male & Female
narrator option and fixes for Talking Head windows that could get stuck after a cinematic.

## 0.1.5 — Forever and Retail

See the [0.1.5 release notes](docs/releases/0.1.5.md) for the optional
Text Only Talking Head, customizable Speech Filter, and scrolling updates.

## 0.1.4 — Forever and Retail

See the [0.1.4 release notes](docs/releases/0.1.4.md) for shared changes,
client targets, and verification status.

## 0.1.3 — Forever and Retail

See the [0.1.3 release notes](docs/releases/0.1.3.md) for voice sorting and
the playback-start timeout.

## 0.1.2 — Forever and Retail

- Voice assignments now follow voice names when IDs change. Missing or ambiguous voices become **Not set**.
- **After updating, select your voices again once.** Existing voice assignments reset to **Not set**; all other settings are preserved.

## 0.1.1 — Forever and Retail

- Combined consecutive short sentences into larger TTS chunks for more natural narration.
- Very short sentences now join adjacent speech where possible, preferring the following sentence.
- Preserved paragraph and line boundaries, including readable-item HTML structure, while keeping stage directions intact.
- Kept Talking Head text synchronized with the new speech chunks.
