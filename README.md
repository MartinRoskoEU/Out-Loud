# Out Loud

Out Loud is an addon in development for World of Warcraft: Forever and Retail, reading quest
and NPC gossip text, books, letters, scrolls, and other readable items aloud with
configurable voices. Both clients use shared narration code with separate builds,
voice catalogs, saved settings, and release versions.

## Overview

Out Loud can use one narrator voice for all speech or choose a configured voice
from the speaker's family and runtime gender. A Blizzard-style Talking Head shows the speaker and dialogue
while speech is generated and played.

Manual Out Loud buttons connect current quest and gossip dialogue to the NPC's voice, or
selected Quest Log descriptions to the player's voice, Talking Head, and speech.
QuestFrame, NPC gossip and readable-item narration each have independent Auto Play
and Auto Close settings. Quest Log narration remains manual. By default, closing
a narration's source window stops its speech and closes Talking Head. Talking Head
also closes when narration ends, and the loading spinner clears when owned playback begins.

## Current Features

- Options UI with Single Voice and Multiple Voices assignment modes, plus saved
  Male and Female voice assignments for each Voice Family.
- Generated mappings from NPC model FileDataIDs to Voice Families.
- A runtime voice resolver that combines the model family with `UnitSex(unit)`
  and returns the configured voice.
- A custom Talking Head UI with speaker name, dialogue text, faction styling,
  opening/closing fades, a close button that stops narration, and a loading
  spinner. Uncheck **Show Portrait** in the **Talking Head** settings to use
  the text-only layout. The portrait layout is enabled by default.
- An optional **Speech Filter** with an editable comma-separated word list
  and a **Restore Defaults** button. Filtered expressions stay visible in the
  dialogue. **Replace Ellipses with Commas** can also be enabled independently
  for speech. Both options start disabled.
- A speech controller that accepts supplied text and a WoW TTS voice ID,
  streams sentences and can cancel narration. Bracketed directions follow the
  same sentence and paragraph boundaries as other text. Talking Head keeps the
  brackets in the display and speech omits them.
- Independent **Quest**, **Gossip**, and **Item Text** checkboxes for Auto Play
  (off by default) and Auto Close (on by default), with one shared Auto Play Delay.
  Manual buttons remain available.
- A manual **Out Loud** button for quest offer, progress, and reward dialogue.
  Single Voice shows the player portrait and quest title. Multiple Voices uses
  the NPC name and prepares the portrait when the quest dialogue opens, with the
  existing player fallback for voice resolution.
  Talking Head closes when narration finishes or stops.
  The button hides on quest greeting/list screens and when the quest window closes.
- A manual **Out Loud** button opposite **Back** in selected Quest Log details.
  It reads the description using the player's portrait, the selected quest title, and configured
  voice. Gameplay objectives are excluded.
- A manual **Out Loud** button beside **Goodbye** in the standard GossipFrame.
  It reads the current NPC greeting, excluding options and quest lists. Single
  Voice shows the player portrait with the NPC name; Multiple Voices uses the NPC
  portrait and family/gender voice, with the existing player narrator fallback.
  Auto Play reads newly opened gossip and subsequent text changes using the same button path.
- An **Out Loud** button near the bottom-right of readable item pages. It uses
  the player's configured voice and reads from the displayed page onward. Each
  page finishes before the addon turns to the next; manual Next/Prev navigation
  switches narration to the selected page. Closing an item always ends page
  advancement; captured speech can continue when its Auto Close setting is off.

## How Voice Selection Works

**Single Voice** offers two choices under **Narrator Voice**. **One Voice**
uses a shared narrator. **Male & Female** uses the NPC's gender for quest
dialogue and gossip. When the NPC is absent or its gender is unknown, it uses
your character's gender, just as it does for the Quest Log and readable items.
If the required gender remains unknown or its voice is unset, narration stops
with an error. Talking Head shows the quest title for quest sources
and the NPC name for gossip. Quest Log shows the quest title in either voice mode,
and readable items show the item title. When portraits are enabled, Single Voice, Quest Log and
readable items use the player model.

**Multiple Voices** is the default and preserves the existing resolution and
player fallback. The resolver reads two independent properties of the NPC:

```text
NPC visual model -> Model FileDataID -> Voice Family
NPC UnitSex      -> Male / Female
```

It combines the family and gender to choose the configured voice for that family.
Gender comes from the live NPC, rather than the model mapping.

If QuestFrame or GossipFrame cannot resolve a usable NPC voice, the player reads
the same dialogue using their configured race and gender voice.

Quest Log narration uses the player's race and runtime gender to select from the
same Voice Family assignments. Unmapped races and unset voices produce an error
instead of selecting a fallback voice.

Multiple model IDs can share one Voice Family and the same voice configuration.
For example, the two Skyborne model IDs in the Forever mapping both use
`SKYBORNE`, with separate Male and Female voice choices.

## Voice Configuration

The **Voices** section selects **Single Voice** or **Multiple Voices**.
The Narrator Voice controls and the existing family rows remain visible. Only the
active mode's selectors can be used; the other controls appear disabled.
Switching modes preserves both sets of assignments and leaves current playback running.

In Single Voice mode, **Voice Assignment** chooses **All Characters** (default)
or **Per Character**. Each narrator voice inherits its global setting until you
override it. **Reset to Global** removes only the current character's override
for that row. Switching between One Voice and Male & Female preserves all
selections. Forever and Retail save these settings
separately. Choosing **Not set** creates an empty personal override; use
**Reset to Global** to resume inheritance.

Each family row provides separate Male and Female selectors. All selectors use
the game's TTS voice list, across engines, and include a **Not set** option.
Selections follow the exact voice name when its numeric ID changes. Missing
voices become **Not set**. Duplicate names cannot be safely distinguished and
are omitted from the selectors. Existing numeric-only assignments require a
one-time reselection after upgrading.

Available families come from generated mapping data. Each unique family appears
once, regardless of how many models use it. Assignments are saved between sessions.

Forever provides 12 families and 26 model mappings. Retail provides 27 families
and 60 model mappings. Retail's Human and Gilnean selectors remain available even
though the verified export has no unambiguous NPC models for them. Unresolved NPCs
follow the existing player narrator fallback; player Humans can use their Human
voice assignment independently of NPC models.

## Narration

**Split Text** is the only supported reading mode. It reads sentence by sentence,
submitting the first sentence as Talking Head starts opening and
prefetching one sentence ahead as playback begins.

Talking Head displays the currently spoken sentence. Sentence changes use a brief
fade shared by the text and its scrollbar.
Overflowing text scrolls gently once playback begins and has a scrollbar for
manual reading. Scrolling manually pauses automatic movement for that text.

All Out Loud narration buttons use Split Text. Each valid request captures its
dialogue and voice; later quest navigation does not cancel it. Speech is submitted
immediately when Talking Head starts opening. Clicking again stops speech
immediately, finishes closing, then opens the latest requested dialogue.

Enable **Quest**, **Gossip**, or **Item Text** under **Auto Play** to start
narration independently for those sources. Quest includes offer, progress and reward
pages; Gossip also reads subsequent text changes. New profiles default to off;
existing global Auto Play preferences are preserved for all three sources. Quest
Log remains manual. **Auto Play Delay** is shared across the three sources and
starts when text is ready. It defaults to 2 seconds, adjustable from 0 to 5 seconds
in 0.5-second steps. Manual playback and item page continuation skip this delay.
Disabling a source cancels its pending automatic playback.

**Auto Close** provides the same three source checkboxes, enabled by default.
Disabling one lets captured speech continue when that source window closes.
Closed items never advance pages. Quest stage changes, Gossip submenus, and item
page navigation keep their existing narration flow. Manual STOP and the Talking
Head close button always stop narration; Quest Log keeps its existing lifecycle.

**Speech Rate** adjusts narration speed from -10 (Slower) to +10 (Faster) in
integer steps. The default is 0 (Normal), restored with **Reset to 0**. It is
available regardless of automatic narration and affects subsequent speech
requests without restarting current playback.

## Project Status

Both client builds are at version 0.1.6 and are independently versioned. Forever
targets 1.60.1 and Retail targets 12.1.7. Both clients use the same Talking Head
assets, top anchor, and offset. See the [0.1.6 release notes](docs/releases/0.1.6.md)
for narrator options and Talking Head fixes.

The mappings, saved voice configuration, voice resolver, Talking Head UI, TTS
controller, manual QuestFrame, Quest Log and GossipFrame narration, and optional automatic
QuestFrame/GossipFrame narration are implemented. Gossip Auto Play has static/logic
validation only; its native UI timing still requires in-game verification. Readable-item narration is also integrated;
its button placement, native navigation hooks, and page-to-page audio lifecycle
still require in-game verification. The underlying ItemText APIs have been
verified by the user with single-page items and an eight-page book.
The user confirmed the 0.1.4 native release checklist in both clients.
Version 0.1.5 was checked with standalone Lua, static validation, and archive
verification. Its new Talking Head layouts and Speech Filter still require
in-game checks.

## Architecture

The addon separates voice resolution, speech, and presentation:

- Generated Voice Family mappings connect NPC visual models to configurable families.
- `VoiceSelection` selects the configured narrator in Single Voice mode, or
  resolves an NPC model or player race to a family and uses `UnitSex` gender
  detection in Multiple Voices mode.
- The TTS controller streams supplied text sentence by sentence with a supplied voice.
- Talking Head provides the optional speaker portrait, dialogue display, and loading state.
- Quest and gossip integrations supply live dialogue and choose the displayed model and title
  independently of voice resolution. A shared narration controller coordinates
  Talking Head with the TTS lifecycle.
- One reusable NPC inspection model serves both quest and gossip voice resolution.

## Development

For direct development, junction each client's `Interface/AddOns/OutLoud` to this
same source directory. The explicit root TOCs are `OutLoud_Forever.toc` for Forever
and `OutLoud_Mainline.toc` for Retail. No deployment or copying is needed.

Build both installable packages with Python 3.10 or later:

```sh
python tools/package.py
```

The ZIP files in `dist/` each contain an `OutLoud` directory. Install the matching
client package in that client's `Interface/AddOns` folder. Forever keeps its
existing `OutLoudDB` preferences; Retail saves to `OutLoudRetailDB`. Existing
assignments for families outside the active catalog are retained.

Debug logging is off by default and resets after login or `/reload`. Use
`/outloud debug on`, `/outloud debug off`, or `/outloud debug` to enable, disable,
or check it for the current session. Normal errors remain visible.

Implementation details, the explicit-approval testing policy, and in-game
diagnostic helpers are documented in [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).
