# Development Guide

Implementation reference, approved logic checks, and in-game diagnostic helpers for
[Out Loud](../README.md). See the main README for capabilities and project status.

## Client builds, versions, and distribution

There is one shared Core/UI implementation. `Clients/<client>/Config.lua` selects
the saved table and Talking Head presentation; the corresponding `VoiceMappings.lua`
contains only the verified export. No generator application was accessed or changed.

| Client | Authoritative version and TOC input | Packaged TOC | SavedVariables | Target interface |
| --- | --- | --- | --- | --- |
| Forever | `OutLoud_Forever.toc` | `OutLoud_Forever.toc` | `OutLoudDB` | `16001` (1.60.1) |
| Retail | `OutLoud_Mainline.toc` | `OutLoud_Mainline.toc` | `OutLoudRetailDB` | `120107` (12.1.7) |

Each TOC's `## Version` is its client's single authoritative addon version source;
both initial public versions are 0.1.0. Change only the selected TOC's version when
releasing that client. The packager reads that version for ZIP names, manifest
metadata, and the proposed tag; the installed TOC receives the same bytes with
normalized line endings. Versions are independent of the WoW game/interface version.
There are no release tags created by the build. Tag conventions are
`forever/v0.1.0` and `retail/v0.1.0`; later tags use the selected version.

Both authoritative TOCs live at the repository root. Junction each client's
`Interface/AddOns/OutLoud` to this same source directory. The explicit client TOCs
are `OutLoud_Forever.toc` for Forever and `OutLoud_Mainline.toc` for Retail. No build,
deployment, or file copying is required for development. Do not keep duplicate
TOCs under `Clients`.

The user reported Retail displaying the Forever description and an out-of-date
warning with the previous `OutLoud_Standard.toc` plus `OutLoud.toc` fallback layout.
Those two filenames have been removed in favor of the explicit client TOCs.
Each Out Loud TOC loads only its own client configuration and models,
with Namespace first and Init last. Packaging includes only the selected root TOC
and that client's files, preserving the same load order and SavedVariables as direct
development. Static checks cover this layout; actual client TOC selection has not
been verified in-game as part of this change.

From this repository with Python 3.10+ and no third-party build dependencies:

```sh
python tools/package.py
python tools/package.py --client Forever
python tools/package.py --client Retail
```

With both TOCs at 0.1.6, the default command produces
`dist/OutLoud-Forever-0.1.6.zip` and `dist/OutLoud-Retail-0.1.6.zip`, plus a
`.manifest.json` beside each ZIP. Every archive
contains only the `OutLoud/` directory with its selected TOC, required client files,
shared runtime/UI resources, diagnostics, README, MIT license, and `assets/OutLoud-64.png`.
Both TOCs reference this icon through `IconTexture`. Tests, development reference
exports, tools, Git files, and the other client's files are excluded. File selection
is an explicit TOC allowlist, with recursive XML Script/Include dependency handling
and an explicit binary icon entry.

The offline build validates metadata, client/settings agreement, exact load order,
required file existence, XML parsing, ZIP integrity, and installed bytes. Archives
use sorted names, UTF-8 text with LF line endings, unchanged binary asset bytes,
fixed timestamps and permissions,
and stored ZIP entries to avoid zlib-version differences. The same source produces
identical ZIP bytes; the build serializes twice and compares. Each external manifest
records archive/file SHA-256 hashes, version, proposed tag, TOC, and classification.
It is a local audit artifact, not an upload API request. `dist/` is Git-ignored.

On 2026-12-05, the installed EU client metadata listed Forever
`1.60.1.71309` and Retail `12.1.7.71319`. The current
[Interface version reference](https://warcraft.wiki.gg/wiki/GetBuildInfo)
matches the TOC values in the table above.

On the same date, CurseForge listed **Forever / 1.60.1** on
[ForeverForge](https://www.curseforge.com/wow/addons/foreverforge/files/all) and
**Retail / 12.1.7** on
[DBM - Warlords of Draenor](https://www.curseforge.com/wow/addons/deadly-boss-mods-wod/files/all).
The [DBM-Core file catalog](https://www.curseforge.com/wow/addons/deadly-boss-mods/files/all)
contains both client flavors on a single project. Upload each ZIP independently
to the Out Loud project with its matching flavor and game version. Recheck the
catalog before future uploads. These are display classifications for manual uploads.
No upload, publication, tag, deployment, or SAPI registration is automated.

For an approved GitHub release, use the matching client-specific annotated tag
and attach that client's ZIP and SHA-256 manifest. The changelog source is in
`docs/releases/`.

Files added for the dual-client implementation:

- `Clients/Forever/Config.lua`, `Clients/Forever/VoiceMappings.lua`.
- `Clients/Retail/Config.lua`, `Clients/Retail/VoiceMappings.lua`,
  `OutLoud_Forever.toc`, `OutLoud_Mainline.toc`.
- `Core/Client.lua`, `tools/package.py`, `Tests/Clients.lua`, `Tests/Build.py`.

Files modified: `Core/Database.lua`, `Core/Init.lua`, `Core/VoiceSelection.lua`,
`UI/TalkingHead.lua`, `UI/TalkingHead.xml`, `UI/QuestIntegration.lua`,
`UI/QuestLogIntegration.lua`, `UI/ItemTextIntegration.lua`,
`Tests/VoiceSelection.lua`, `.gitignore`, `README.md`, `AGENTS.md`, and this guide.
The superseded `Data/VoiceMappings.lua` was removed after moving the data contract
to the two client exports. `Core/TTS.lua`, `Core/Narration.lua`, diagnostics, and
Settings components were preserved; neither native TTS nor generator code changed.

## Client compatibility evidence and limits

Retail source inspection uses Blizzard UI code mirrored at Gethe/wow-ui-source,
commit `18c6d677b605b312f3d813d498404631fb941977`, whose
[version.txt](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/version.txt)
identifies **12.1.5.70391**. References below use that immutable revision:

- [TalkingHeadUI.xml](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_FrameXML/TalkingHeadUI.xml)
  and its adjacent Lua show the same portrait/text/background child structure,
  TalkingHeads atlases, Fancy22Font, close button, entrance effects, and one-second
  closing fades used by our independent visual template. Both client configurations
  use TOP/-60 through the shared Talking Head initializer. Retail retains scale 1
  and HIGH strata; Forever keeps scale 1.05 and BACKGROUND strata. The previous
  Retail BOTTOM/96 configuration caused its bottom placement. This positioning
  change was checked statically only; it was not verified in-game. Our scrollable
  sentence display, fade callbacks, STOP,
  and native LoadingSpinnerTemplate remain shared. Blizzard's live TalkingHeadFrame,
  C_TalkingHead, Edit Mode registration, and managed alert/event behavior are not
  inherited. This is Out Loud's independent presentation, not an Edit Mode element.
- [Mainline QuestFrame.lua](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/QuestFrame.lua)
  and XML expose the same detail/progress/reward panels, text getters, questnpc
  portrait token, and QUEST_DETAIL/PROGRESS/COMPLETE handlers. No Retail-specific
  alternate extraction or event-delay path was needed. Actual event ordering and
  model availability remain client checks.
- [QuestMapFrame.lua](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua)
  and XML retain DetailsFrame.BackFrame.BackButton, ScrollFrame, questID, show/close
  helpers, selected quest APIs, and GetQuestLogQuestText(logIndex). Quest Log keeps
  its player narrator, description-only extraction, and header button. Missing
  APIs/frames defer integration instead of hooking an incomplete UI.
- Adjacent [ItemTextFrame.lua](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ItemTextFrame.lua)
  and [GossipFrame.lua](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/GossipFrame.lua)
  retain the item text/page functions and native navigation buttons, and the gossip
  GreetingPanel.GoodbyeButton/Update path. Shared hooks remain after Blizzard's
  handlers. Item integration also checks required functions before installation.
- [Blizzard_SettingControls.xml](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_Settings_Shared/Blizzard_SettingControls.xml)
  and adjacent Lua confirm the shared section headers, native checkbox with
  HoverBackground, dropdown with steppers, and slider usage. Rows derive from the
  active Families catalog and content height follows the final row. No separate
  Retail Settings UI or new preferences are needed.
- [VoiceChatDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_APIDocumentationGenerated/VoiceChatDocumentation.lua)
  documents the same GetTtsVoices, SpeakText(voiceID, text, rate, volume, overlap),
  StopSpeakingText, ownership bookmark event arguments, and playback events.
  TTSSettingsDocumentation retains the separator boolean setting. The existing TTS
  controller is unchanged. Retail startup explicitly reports missing required TTS,
  texture, or Settings APIs and leaves Loaded false instead of starting partially.

Voice data validation checks every exported family/model pair, not just counts:
Forever **12/26**, Retail **27/60**. HUMAN/GILNEAN remain Retail Settings identities
with no NPC models. IDs 1000764/1011653 remain unmapped there and use the existing
Quest/Gossip player fallback. Human player narration still resolves via UnitRace.
The new verified Forever export replaces the older catalog: NAGA replaces DRAENEI,
TROLL gains 118798/232863, and obsolete mappings such as Human 1793470 are removed.
Old assignments are retained as inactive values; the exact requested catalog is not
expanded with legacy fallback rows. Multiple Voices on a Forever Draenei player
therefore has no active family in this export. No settings reset or schema migration
is performed for family mappings. Missing or ambiguous voice selections become
`Not set`; see the voice identity migration below.

Retail player-family extensions are in its Config.lua. Shared-family allied race
tokens use their existing exported family; gender still comes only from UnitSex.
There is no speculative Dracthyr-to-VISAGE player alias or Skyborne player token.
An unmapped player race cannot supply the Multiple Voices fallback; select Single
Voice for that character. Gilnean's selector is retained for catalog completeness
without assigning an ambiguous Human model to it. Custom/third-party quest and
gossip windows are outside the standard Blizzard integrations.

**Standalone verification passed; in-game verification was not performed.**
Approved checks for this task covered production Lua 5.1 syntax; the existing
VoiceSelection, TTS, Narration, ItemText, and Debug logic suites; new dual-client
catalog/settings/fallback-forwarding checks; and static release tests. The latter
validate exact exports, client file selection/order, shared bytes, rejected invalid
TOCs, independent version changes and saved tables, ZIP contents, and deterministic
serialization. Existing API doubles exercise addon logic, never authoritative
client queues, rendering, event ordering, or audio. No new simulated WoW client
environment was built.

Re-run only with task-specific approval:

```sh
python Tests/Build.py
lua Tests/Clients.lua
lua Tests/VoiceSelection.lua
lua Tests/TTS.lua
lua Tests/Narration.lua
lua Tests/ItemText.lua
lua Tests/Debug.lua
```

Lua checks require Lua 5.1 and run from the addon root. During this task the installed
`lupa.lua51.LuaRuntime` ran these same files because no lua executable was on PATH;
no dependencies were installed. Python's packaging tests need only the standard library.

Before either public release, manually verify in its actual game client:

1. Addon loading, independent saved settings through reload, voice enumeration,
   all family rows (including Retail Human/Gilnean), disabled controls, and scrolling.
2. Quest offer/progress/reward narration, hidden greeting controls, Auto Play and
   delay cancellation, questnpc UnitSex/model readiness, and fallback for ambiguous
   models or unresolved gender. Check the Retail player race token for each
   playable race used, particularly Earthen/Haranir.
3. Quest Log description selection and button positioning, gossip updates, and
   item next/previous navigation, page continuation, empty pages, and closing.
4. Native portrait loading, factions/atlases/fonts, spinner, client placement,
   long sentence scrolling, sentence fades, and coexistence with Blizzard UI.
5. Audible speech, bookmark timing, one-sentence prefetch, rapid replacement,
   STOP during opening/playback/closing, and reload/logout cancellation. Retail's
   native TTS API documentation supports Windows XML bookmarks; native behavior
   on other platforms is unverified.

Retail's unit documentation also marks identity values as secret when restricted.
This port does not claim combat/restricted-data support or change the established
speech controller to interpret secret payloads. Verify normal quest/gossip contexts
outside combat first. Source inspection and standalone tests cannot establish
runtime permissions, voice availability, rendering, audio, or native cancellation.

## Runtime modules and initialization

Runtime services use singleton tables in the `OutLoud` namespace. Each client's TOC
loads the namespace, client configuration, generated data, Core services, UI
components, and initialization in order.
On addon load, initialization prepares the database, Options, Talking Head UI,
and QuestFrame/Quest Log/GossipFrame integrations. `Core/Narration.lua` shares
presentation ownership and TTS callbacks between these UI entry points.
`Core/NPCInspection.lua` owns one lazy, persistent inspection PlayerModel shared
by quest and gossip narration, independently of Blizzard UI initialization.
The speech event frame is created on the first valid speech request.
VoiceSelection creates a separate voice-list update observer during addon loading.
The addon initialization frame unregisters `ADDON_LOADED` and releases its handler
after setup. UI integrations each create at most one deferred-load observer;
it unregisters and clears its handler when the required Blizzard UI globals exist.

## Voice data, resolution, and saved settings

- `OutLoudDB.voices[family][sex]` stores voice assignments. Families are stable
  string identities, rather than numeric DB2 RaceIDs. Runtime `UnitSex` values
  are `2` for Male and `3` for Female.
- `OutLoudDB.voiceMode` is `"single"` or `"raceGender"`; missing/invalid values
  default to `"raceGender"`. `OutLoudDB.singleVoice` stores the optional narrator
  assignment using the same `{ name, voiceID }` record as family assignments.
  The name is authoritative; the numeric ID is only a current-list cache.
  Switching modes preserves both settings and never calls TTS start/stop.
- Each client's global `singleVoiceAssignment` is `"allCharacters"` (default,
  including invalid values) or `"perCharacter"`. The assignment choice is shared
  across that client's characters; it applies only to Single Voice narration.
  The client-wide `narratorByGender` flag defaults to false (One Voice).
  Male & Female uses `maleNarratorVoice` and `femaleNarratorVoice` independently
  of `singleVoice`. All three use the same name-based records and scope rules.
  Forever declares `OutLoudCharacterDB` and Retail declares
  `OutLoudRetailCharacterDB` in `SavedVariablesPerCharacter`; their configurations
  select the same names. WoW provides the current character's table, so no character
  names, GUID registry, deletion tracking, or cleanup are needed.
  An explicit dropdown selection writes the corresponding character key in Per
  Character mode. `Database:GetSingleVoice(sex)` returns that override when present,
  otherwise the current global voice, without saving an inherited value. Voice ID
  zero is a valid current ID. `SetSingleVoice()` writes the selected scope only;
  switching scope writes no voice values. `ResetCharacterSingleVoice(sex)` removes
  the override and resumes inheritance. Choosing "Not set" in Per Character mode
  stores `false`, an explicit empty override. A missing/ambiguous personal voice
  also becomes `false`, so it cannot silently fall back to the global narrator.
- `Clients/Forever/VoiceMappings.lua` and `Clients/Retail/VoiceMappings.lua` contain
  client-specific `VoiceMappings.Families` and direct
  `VoiceMappings.Models[FileDataID]` family mappings. It can be replaced with
  generator output and contains no gender data or addon runtime helpers.
- Options derives its rows from unique `VoiceMappings.Families` values, including
  families without model entries. Display labels convert keys such as `NIGHT_ELF`
  into readable names such as "Night Elf".
- In Multiple Voices mode, `OutLoud.VoiceSelection:Resolve(unit, model)` accepts a PlayerModel already
  loaded for that unit and returns the configured voice ID plus inspection
  details. Unknown models, unavailable models/units, unknown sex, and unset voices
  return no voice, with a reason in the details. The resolver does not start speech.
- In Multiple Voices mode, `OutLoud.VoiceSelection:ResolvePlayer()` uses the locale-stable token from
  `UnitRace("player")`, checks its explicit mapping against `VoiceMappings.Families`,
  and combines that family with `UnitSex("player")` and the existing database.
  Retail adds player race tokens through its configuration without changing
  Forever's token table. It requires no inspection model. Unknown race tokens, unknown sex, and unset
  voices return no voice, with a reason; there is no fallback for custom races.

Both resolvers select the assignment mode inside `VoiceSelection`. Single Voice
uses `Database:GetSingleVoice(sex)` without requiring a model or family.
One Voice passes nil and skips gender lookup. Male & Female uses `UnitSex`
on `questnpc` or `npc`. An absent NPC or unresolved NPC gender uses the
player's gender, as do Quest Log and item pages. An unresolved player gender
returns `unknown-sex`. An unset, missing or ambiguous required voice returns
`single-voice-not-set` without switching to another narrator.
Presentation is selected separately:
Single Voice QuestFrame narration always shows the player model and captured quest
title. Multiple Voices keeps NPC model/name presentation and player fallback.
Quest Log always shows the player model and captured quest title in both modes.
Gossip Single Voice shows the player model and captured NPC name. Multiple Voices
shows the NPC model/name when resolution succeeds; player fallback retains the
captured NPC name while using the player's model and configured voice.

Both assignment modes resolve saved names against the same cached API list.
A missing/ambiguous family assignment is cleared and returns `voice-not-set`;
the existing QuestFrame player fallback still applies. A missing Single Voice
never changes mode or chooses a replacement narrator.

`VoiceSelection:RefreshVoices()` is the centralized refresh entry point. It calls
`TTS:RefreshVoices()`, updates the existing UI options table in place, and refreshes
selected/disabled presentation without restarting narration or rebuilding rows.
Refresh occurs on `VOICE_CHAT_TTS_VOICES_UPDATE` and Settings opening, with no
polling or enumeration per streamed sentence. Native enumeration exceptions retain
the last known list and release the reentrancy guard; the error is reported.
The documented getter and update event support refreshing the addon's snapshot,
but the local export does not guarantee native re-discovery of Windows voices
installed or removed while the client is running. A client restart may be needed.

Voice metadata exposes only `voiceID` and display `name`; no stable SAPI token is
available in the local API export. Selection stores `{ name, voiceID }` using the
exact API name, independently of engine/vendor. Resolution requires exactly one
matching name and updates the cached ID. Missing or duplicate names clear the
assignment to `Not set`; duplicate-name entries are omitted from the selectors
because they cannot be identified safely across enumerations. Renaming a voice
requires selecting it again. A different voice reusing the exact same unique name
cannot be distinguished with this API metadata.

Legacy numeric family assignments are moved once into the same client's
`legacyVoiceIDs[family][sex]` for inspection, and legacy global/character narrator
IDs into their respective `legacySingleVoiceID`. They are never used for playback
or mapped to names automatically: their IDs may already identify different voices.
Users must select voices once after upgrading. A retired character override becomes
explicit `Not set`; other characters migrate when their saved table is loaded.
Existing backup values are not overwritten, and selecting a new voice is never
replaced by migration. Clients retain independent saved tables.

Reconciliation runs on refresh for every family, global narrator and loaded
character override, including inactive modes/scopes. Getters also resolve against
the cached list. Before the first successful enumeration, named records are kept;
enumeration exceptions retain the previous list and do not infer removals. A
successful empty list clears selections. Native list readiness and update-event
ordering still require in-game verification.

The Voices section's Single/Multiple Voice group and the Single Voice assignment
scope group use the existing `UIRadioButtonTemplate`. Scope controls are disabled
in Multiple Voices mode. The narrator mode shows either one shared dropdown
or separate male and female dropdowns. Each refreshes after a scope change,
selection, or reset. The
Reset to Global button is enabled only in Single Voice / Per Character mode with
an override (including explicit `Not set`). Family voice controls keep their layout.
Both configuration areas stay visible. `ComboBox:SetEnabled()` delegates to
the native `SettingsDropdownWithButtonsTemplate` mixin, disabling the dropdown
and both steppers; disabled callbacks are also guarded and open menus close.
Labels use native disabled fonts. Mode clicks and Settings reopening refresh
checked/enabled states and selected text. All selectors share `GetVoiceOptions()`.
Selectors display only a resolved voice or `Not set`. Refresh closes open menus
before regenerating them, retiring choices from the previous voice list.
The native `SetEnabled`, `SetSelectionText`, `GenerateMenu`, and `CloseMenu`
behavior was inspected in the local Forever export's setting controls, shared
panel templates, and menu code. Native styling and interaction require a manual
client check; no simulated Settings environment is maintained.

Targeted narrator validation (run from the addon root with Lua 5.1):

```sh
lua Tests/Narrator.lua
lua Tests/VoiceSelection.lua
lua Tests/Clients.lua
python Tests/Build.py ReleaseChecks.test_direct_development_tocs
```

The existing tests below predate the name-based voice identity fix and have not
been updated or rerun for it. Their historical results do not validate this fix;
numeric fixtures need explicitly scoped updates before reuse.

`Tests/Narrator.lua` exercises production database and resolver modules with supplied
saved tables for two characters in each client. It checks dynamic inheritance,
overrides (including zero and unavailable IDs), scope switching, reset, preservation
of global/family settings, character/client isolation, and module reloads against
retained saved tables. UI callback wiring, one-dropdown reuse, and TOC persistence
declarations are checked statically. These tests do not simulate frames or native
SavedVariables serialization. Logic/static validation passed; actual saving across
logout/reload, character switching, and native Settings interaction have not been
tested in-game for this feature.

NPC and player resolution share gender naming and configured-voice lookup;
their model/race lookups and failure reasons remain distinct. Missing or malformed
family settings return no voice. Selecting a voice repairs that family's table
without replacing other assignments. Initialization removes the obsolete
`OutLoudDB.readingMode` preference and preserves other saved settings. Narration
always uses Split Text. Voice settings use only the current family-keyed schema;
the development addon does not migrate earlier numeric race settings.

## Speech controller API

Callers supply text and an already-resolved voice ID to the `OutLoud.TTS` singleton:

- `SpeakStreaming(text, voiceID)` normalizes whitespace and uses the tested
  `.`, `!`, `?` sentence splitter. Complete balanced `<...>` passages are kept
  intact when punctuation inside them would otherwise end a segment, including
  passages containing multiple sentences. The first segment is submitted immediately;
  each valid sentence ownership bookmark submits only the next sentence. Duplicate bookmarks
  cannot queue a sentence twice. No timers or artificial delays are used inside
  this controller path. Narration calls it immediately when Talking Head opening begins.
- `Speak(text, voiceID)` forwards to `SpeakStreaming`, including callbacks and
  the optional diagnostic source. Split Text is the only supported reading mode.
- `Stop()` cancels active Out Loud speech. Calling it while idle leaves other
  TTS alone.

`TTS:SanitizeSpeechText(text)` replaces `/`, `\`, `|`, `_`, `~`, `<`, and `>` with spaces,
also replaces forbidden XML ASCII controls (`0x00`-`0x08`, `0x0B`, `0x0C`,
`0x0E`-`0x1F`) with spaces, collapses whitespace, and trims it. Tab, LF, and CR
continue through whitespace normalization. Punctuation and UTF-8 bytes are
preserved. This is a control-byte filter, not a general UTF-8 validity parser.
Each sentence uses this helper before payload construction. Speech is then
escaped for XML text (`&`, `<`, `>`) before the unchanged ownership bookmark is
prepended, so user text and pre-encoded entities cannot introduce markup.
The controller previously appended raw text; it had no escaping helper.

**Speech Filter** is a shared Settings section. **Enable Speech Filter** defaults
to off. **Filtered Words** accepts a comma-separated list that can span multiple
lines. Edits are saved in the current client's account-wide SavedVariables.
**Restore Defaults** restores the shipped list and leaves the checkbox as set.
A blank custom list filters nothing.

The shipped list has 41 entries.

```text
ah, ahh, ahhh, ahhhh, aha, ahem,
hm, hmm, hmmm, hmmmm, hmmmmm,
hrm, hmph, hmmph, hrmph,
um, umm, erm, er,
uh, uhh, huh, eh, ehh,
bah, ha, hah, heh, hehe,
oh, ooh, oooh, aww,
ugh, argh, grr, grrr,
pfft, phew, whew, bleh
```

When enabled, `SpeakStreaming` builds the case-insensitive lookup once per
narration and passes it into `SanitizeSpeechText` after `BuildSpeechChunks`.
Empty entries and duplicate matches have no effect. Matching uses literal
tokens and preserves apostrophized and hyphenated words. Punctuation after
a matched word, a standalone asterisk-wrapped expression, or a standalone block
can authorize filtering. Whitespace alone between the matched word and the
next word leaves it intact. The filter accepts optional whitespace before commas,
periods, exclamation marks, question marks, and regular, spaced, or Unicode
ellipses. It drops punctuation exclusive to a removed expression and keeps
punctuation separating the surrounding speech. Changes apply to the next
narration, once its speakable chunks are built.

**Replace Ellipses with Commas** is a separate saved checkbox in the Speech
Filter section and defaults to off. It runs after any word filtering and
converts adjacent, spaced, and Unicode ellipses into comma pauses in speech.
Adjacent commas and ellipses combine into one comma. For example,
`but. . . can` is synthesized as `but, can`. Ordinary sentence periods and
the original displayed chunks are preserved.

The controller keeps the splitter's original normalized sentences and indexes alongside
sanitized speech sentences. Empty speech sentences are skipped without queuing a
request or accepting a bookmark for that index. Completion follows the last
nonempty speech sentence, including when a trailing separator-only sentence was
skipped. Entirely empty sanitized input returns `false, "invalid-text"` before
starting a session, preserving the existing invalid-input cancellation policy.
Talking Head and TTS use the same `BuildSpeechChunks` output. Within a paragraph,
a run of sentences of 15 UTF-8 characters or fewer attaches to the next sentence,
even when the run itself exceeds 15. A trailing run joins the preceding unit
when possible. These short-utterance joins can exceed the normal limit. Normal
packing accepts original sentences of at most 120 characters and joins units up
to 150 characters, including spaces and brackets. Punctuation and explicit line
breaks inside angle brackets follow the same rules as the surrounding dialogue.
Long individual sentences stay whole.

The shared narration coordinator clears the current presentation through normal
STOP when submission is rejected or raises a Lua error. A failed submission
can close only the request and presentation transition that started it.
The controller adds no synthetic progress bookmarks or
speech timers; Narration submits immediately at Talking Head opening start.

The controller's existing event frame also handles `PLAYER_LOGOUT`, including
UI teardown for `/reload`, by calling `Stop()` before the Lua state is discarded.
This cancels the active session and stops native playback. The shutdown event and
actual audio interruption still require verification in WoW: Forever.
Native stop errors are caught and printed in red, with the synchronous-event
guard released and the session-end callback still notified. A native engine that
rejects stopping may continue audio; Lua cleanup cannot guarantee native recovery.

Both speech entry points accept an optional third argument, `onSessionEnded`.
The controller calls `onSessionEnded(reason, sessionID)` when that session ends:
`"finished"` after the final owned utterance, `"cancelled"` on stop/replacement,
or `"failed"` on a native call error or owned playback failure. Callback errors
are caught and diagnosed. Invalid input creates no session and invokes no callback.

An optional fourth argument, `onPlaybackStarted`, receives the session ID once,
at the first valid ownership bookmark for the current session. Duplicate and
later bookmarks do not notify again. Submission return and unowned playback-start
events do not invoke this callback. Callback errors are caught silently.

An optional fifth argument, `onTextProgress(text, chunk, offset, sessionID)`,
receives the normalized active sentence and its index. An ownership bookmark sends offset
0 once per active text. Callback errors are caught and printed in red.
Speech payloads always retain the existing ownership-only format, including when
the display callback is supplied.
`TTS:SplitSentences(text)` supplies punctuation boundaries to the shared chunk
builder. A closing `>` immediately after sentence punctuation stays with that
sentence. Delimiter-only lines attach to nearby display text without producing
a separate spoken chunk. Talking Head prepares the first chunk before entrance.
Each speech copy is sanitized separately, so a bracketed passage can span chunks
while each display chunk keeps its original delimiters. A long individual
sentence uses the existing scrollable display.
Standalone long-text checks do not establish native TTS size limits or playback.

Word-level `OUTLOUD:PROGRESS` bookmarks were removed after the user reported
degraded speech quality. The controller adds only the original ownership bookmark
at the start of each streamed sentence. It ignores the removed UI markers and
prefetches one sentence ahead. A display callback cannot alter the generation text.

Speak methods return `true` when submission succeeds, or `false` plus a reason:
`invalid-text`, `invalid-voice`, `no-sentences`, or `speech-failed`. A supplied
voice ID must be a nonnegative integer; `0` is valid. Rate comes from
`Database:GetSpeechRate()` on each request (default `0`), volume comes from
`TTS:GetSpeechVolume()` on each submission, and overlap is `false`. The volume
helper reads `C_TTSSettings.GetSpeechVolume()` directly; a missing getter or an
invalid native value retains the previous `100` submission fallback.
Initialization creates the event frame once without changing
WoW's global TTS settings.

## Sessions, cancellation, and known limitations

Narration uses cancellation and monotonically increasing session IDs. Starting
valid new speech cancels the active session before submitting immediately.
Sessions record `state` (`active`, `completed`, `failed`, `cancelled`), creation/end
times, stop reason, and replacement ID. A request identity is reserved before
replacement callbacks run, so narration requested by a callback cannot be
overwritten by the enclosing request. A superseded Speak call returns
`false, "session-replaced"`. TTS callbacks report session end, owned playback start
and text progress. Narration guards those callbacks with request/presentation
ownership. `Narration:Speak(unit, text, voiceID, displayTitle, diagnosticSource,
modelFileID)` captures content; `TalkingHead:Show(speaker, text, onOpening)` reports
opening start with its transition identity. Opening completion only updates visual state.

Split's authoritative records live in `CurrentSession.sentenceStates[index]`:

- `state`: `planned`, `skipped`, `submitted`, `playback-confirmed`, `completed`,
  `failed`, `cancelled`, or `closed-unresolved`.
- Session ID, original sentence index, submission state, ownership bookmark,
  primary native utterance ID, playback confirmation, and logical cancellation.
- `attempts`: submission attempts identified by session ID, sentence index, and
  attempt ordinal. Currently only attempt 1 is submitted; there is no retry path.
  Future retries would also need distinct wire bookmarks before being enabled.

An attempt records `submissionState` (`calling`, `returned`, `error`), submission
time, submitted voice/rate, ownership and native-event evidence, and global-stop
exposure (count, last stop ID/time/result). A returned call is not proof of queue
acceptance. `nativeState` is `waiting-unconfirmed`, `bookmark-observed`,
`finished-reported`, `failed-reported`, or `unknown-after-stop`. Terminal evidence
and logical cancellation are independent: a cancelled sentence can later produce
owned playback or terminal events without reactivating narration. A terminal
emitted during stop is marked `duringStop`; it does not prove all text was spoken.
Failed unfinished requests also lose playback authorization while retaining their
`failed` logical outcome; a submission exception does not prove native removal.

The first ownership bookmark authorizes the existing one-sentence-ahead prefetch.
Repeated bookmarks and secondary native utterances never authorize additional
progression. At most two native utterance observations are retained per attempt;
further IDs set `evidenceOverflow` and leave its native disposition unresolved.
Conflicting ownership of a reused utterance ID is treated as ambiguous. Events
with ambiguous ownership cannot complete/fail narration. Additional native IDs
are duplicate candidates, not proof that audible speech happened twice.

Final-chunk finish retains the existing session-end behavior. Earlier chunks with
no confirmed terminal become `closed-unresolved`, not implicitly completed.
That logical label records their disposition at session end; later native evidence
can resolve an attempt without reopening the retired session.
Empty sanitized sentences remain indexed as `skipped` and never get attempts.
Split submission/progression decisions use sentence/attempt records. `queued` is
a compatibility view with test readers and no production readers. It remains
unchanged pending separate controller review. `completedUtterances` still guards
pending terminal retention. Sentence/attempt records reject duplicate progression.

Ended Split sessions release display/speech text, callbacks, bindings, and pending
event buffers. `TTS.SplitHistory` keeps compact metadata for at most eight sessions
and 128 submitted attempts, without text, callbacks or completed session objects.
Metadata eviction is loss of correlation evidence, never proof of native removal.
Historical known utterances can still receive observations. Unowned event buffers
are reset between controller epochs; they never carry a cached terminal into a
new session.

`Stop()` retains the existing `TTS.CancelledSession` stop-authorization summary:
only the latest cancellation, with at most 128 submitted unfinished tokens that
were not identified at cancellation, preferring the most recent submissions.
This is independent of historical observation
metadata. `GetSplitRecoveryEligibility(attempt)` exposes `idleStopEligible`,
`emergencyStopEligible`, `retryEligible`, and the decision reason. Active newer
narration can receive the experimental recovery below. Native uncertainty alone
never authorizes resubmission, and retries remain disabled.

Emergency STOP is considered only on a fresh, exact ownership bookmark of a
retained, previously submitted Split attempt from a logically cancelled session.
The attempt must have returned from submission and an earlier addon stop call,
have no ownership at cancellation, and have no terminal, ambiguous or excess
native-utterance evidence. The newer session must be active, with no ownership
evidence at all and no previous emergency recovery attempt.

STARTED alone is not ownership. Its native ID is correlated when a matching
bookmark arrives. Unidentified STARTED and BOOKMARK records block recovery until
ownership is resolved or FINISHED/FAILED is observed for that ID. A terminal removes
that record from the unresolved count without attributing it to a submitted request.
Terminal metadata remains available for diagnostics, and the separate event caches
still require an exact ownership bookmark before changing narration state. Delayed
or duplicate events do not reopen a retained terminal ID. This does not establish
native ID reuse rules or exclusive native audio ownership.
Up to 128 unidentified records are retained, preferring eviction of terminal
metadata. Unresolved evidence is never evicted to permit recovery; overflow keeps
the existing evidence-loss guard. Records carry through logical replacement/stop.
Ownership correlation clears a matching ID, but a returned global stop call does
not resolve unidentified evidence. Ambiguity and evidence-loss guards remain.

An eligible stale bookmark requests exactly one additional native
`StopSpeakingText()` for that newer session. Its budget is consumed before native
code executes, even if the call raises an error. This never calls logical `Stop()`
on the newer session and never resubmits its pending sentence. Existing records,
callbacks and normal ownership-driven prefetching remain in place. Both old and
new unresolved attempts record exposure to that global stop. Performed/skipped
decisions and reasons are recorded by the optional diagnostic observer.

The existing single idle follow-up stop is preserved for an eligible, newly owned
cancelled request with unresolved native disposition. Its stop-authorization token
is consumed even during active replacement narration, preventing a later repeat
from stopping audio while idle. Already identified, completed, unsubmitted,
nonnumeric and forgotten tokens cannot authorize that follow-up. Older retained
cancellations can also supply evidence for the guarded emergency recovery.
This native recovery policy adds no automatic retry, timeout, timer, or artificial
delay. Narration submits immediately when the next Talking Head starts opening.

Only owned utterances can finish or fail a session. Native call errors are caught
and printed in red regardless of the diagnostic flag. Bookmarks establish ownership. An
asynchronous failure before the first ownership bookmark cannot immediately be
distinguished from unrelated TTS and does not change session state.
Each controller epoch retains up to 128 recent terminal-event records by utterance ID,
discarding the oldest records when full. An exact current-session ownership
bookmark is required before a retained failure or finish can be applied.
Duplicate events within the current session do not duplicate cleanup. A late finish is applied without
restarting playback notifications, scrolling, or text transitions. A recovered
intermediate finish submits only the next sentence; completed chunk
and utterance guards prevent repeated progression or resurrection.
Split also retains at most 128 unowned STARTED records, which can be associated
after an exact issued bookmark arrives. STARTED alone cannot establish ownership.
During an ordinary native stop, Split evidence is recorded passively. During an
emergency stop, up to 128 synchronous playback events are deferred, then dispatched
after the native call returns so valid newer ownership/terminals are not consumed
without their normal Lua state transitions, callbacks and prefetching. Deferred
events do not advance narration inside the stop call. Overflow is reported as
evidence loss, never treated as native silence or retry permission. Unowned
evidence from an ended controller epoch cannot claim a subsequent replacement.
Unowned records are evidence to correlate later, never ownership by themselves.
STARTED/terminal buffers do not survive session replacement; only unidentified-ID
metadata is carried for conservative recovery eligibility. A discarded/evicted
terminal cannot be recovered without another terminal event.

The local `VoiceChatDocumentation.lua` documents no return value for `SpeakText`.
`STARTED`, `FAILED`, `FINISHED`, and `VOICE_CHAT_TTS_SPEAK_TEXT_UPDATE` carry an
utterance ID/status but no addon caller or submitted request token. The latter
event is not used to infer ownership. `SynchronousEvent` metadata does not
establish event order or correlate an event with a particular Lua call.
Consequently, a failed request that never delivers its bookmark remains unresolved.
Missing bookmarks also prevent reliable completion and split progression.
No watchdog or timeout is added: there is no established safe generation/playback
deadline for Pocket TTS or other engines, and a global stop could interrupt valid
long-running narration or unrelated audio. Close Talking Head, call `TTS:Stop()`,
or start replacement narration to release the session explicitly.

The local Blizzard TTS implementation notes that purged utterances do not emit
`FINISHED`. No documented purge notification or per-utterance cancellation API
is exposed. Arbitrary external purges therefore remain undetectable; Lua cleanup
cannot guarantee native silence after a failed global stop. The idle follow-up is
still global and can interrupt unrelated TTS; the API cannot establish exclusive
audio ownership or selectively cancel an old utterance. If old audio survives
cancellation while newer narration is active, a guarded experimental global stop
may interrupt it. That stop can also purge newer or unrelated requests; Lua has no
selective cancellation or queue inspection. A purged newer request may never emit
a terminal and remains unresolved without resubmission. Received FINISHED events
report a native terminal, not proof that the full sentence was audibly spoken.
In Split, stale evidence and performed/skipped recovery decisions are recorded.
Only the newest cancellation
can authorize the idle follow-up. Tokens beyond retention limits, or delayed output
after that follow-up, receive no further stop requests.
These limits preserve bounded state and avoid speculative synchronization.
Early-event buffering, current-session ownership, completed-sentence guards,
sanitization/escaping, Speech Rate and one-sentence-ahead prefetch remain unchanged.
Retained controller checks exercise Lua state, recovery predicates, supplied event
handling and bounded metadata. They do not verify native queue contents, event
ordering, audible cancellation, or survival of newer speech. The user verified
the earlier idle-stop protection in-game, and independently reported successful
native ALPHA/BRAVO/CHARLIE cancellation/replacement with Pocket TTS at 2- and
8-second delays. The current snapshot-based Talking Head lifecycle has since been
manually tested successfully by the user. These reports do not establish exhaustive
native cancellation correctness.
Speech methods do not
extract quest text, resolve voices, or control Talking Head behavior.

For the Emergency STOP investigation, the user confirmed audible old prefetched
playback in Forever: replacement/initial stop at 2101.680, cancelled chunk 3's
bookmark at 2102.177, its FINISHED at 2104.268, then newer playback. Earlier Toolbox
experiments with replacement delays 0.0, 0.2 and 1.0 seconds interrupted stale audio
using another STOP without resubmission; at 5.0 seconds the initial stop sufficed.
Resubmission produced duplicates. These observations motivate the experiment;
they do not establish queue-removal or newer-request-survival guarantees.

The retained controller harness records calls and accepts explicit event inputs;
it has no native queue or automatic stop acknowledgements. The observed trace
checks only addon reactions. Deferral checks manipulate the Lua stop guard rather
than asserting that native STOP emits a particular sequence. Exception/reentrancy
inputs check defensive Lua behavior, not native event ordering or playback timing.

### Lifecycle diagnostics and retention

`Core/TTSDiagnostics.lua` is a retained observer loaded immediately before TTS.
Keep it and its TOC entry unless the user explicitly approves removal. Successful
lifecycle testing does not retire the ongoing native TTS investigation.
It records the latest 200 timestamped events in a ring buffer only while debug
logging is enabled, and formats bounded current/retired state snapshots. Both the
TTS/Narration observer calls and the recorder itself return immediately when
`OutLoud.DebugEnabled` is false. Disabling debug stops new recording and chat
messages; already recorded events remain available until reload. Runtime attempt,
ownership, cancellation and history state remain active because playback safeguards
use them independently of diagnostic logging. The recorder uses IDs and decisions, never quest
text or callbacks, and prints nothing. Times use the client `GetTime()` timebase.
Unidentified snapshots include idle controller state, native IDs, first/last events
and times, observed terminal/status, and the controller session/source at first
observation. That observation context is not ownership of the native utterance.
Each `other-unidentified-playback` skip records the exact unresolved IDs and their
states as `emergency-stop-blocker` events, subject to the same 200-event limit.
Quest, Quest Log, and Gossip supply diagnostic source labels; Talking Head close
supplies a cancellation trigger while preserving the normal `manual` stop reason.
Replacement records identify the incoming source. Speech methods accept an optional
diagnostic source after the existing callbacks, `Narration:Speak` accepts it after
the display title, and `Stop` accepts an optional diagnostic trigger after the
replacement ID. These labels are metadata only and never drive playback decisions.
Presentation requests also record `narration-requested`, `narration-cancelled`,
`narration-opening-started`, and `narration-submitting` with request IDs and sources.
Request IDs are separate
from TTS session IDs: cancelling for replacement now happens before the new TTS
session exists. Its outgoing `stopTrigger` identifies the incoming source; a
presentation replacement therefore has no numeric `replacedBy` session ID at
cancellation. Direct TTS replacements retain their existing session linkage.
Recorder errors are isolated from playback decisions. Controller checks cover
absence/failure of the optional observer as a dependency-boundary check, without
authorizing its removal. Controller-owned evidence and native safeguards remain
separate from diagnostic formatting and must be preserved.

`_G.OutLoud.GetTTSReport()` returns the complete report as one string. In Toolbox
Console, run:

```lua
return _G.OutLoud.GetTTSReport()
```

Click **EXPORT TEXT** and press **Ctrl+C**. Toolbox selects the full export
automatically. The **SELECT ALL** button restores the selection if needed.

For manual verification after `/reload`, use Pocket TTS in Split with at least
three sentences. Check normal sentence transitions and completion, close while B
plays and C is prefetched, replace that narration with another quest, and repeat
several rapid replacements. Capture the report promptly after stale audio or an
unexpected spinner/completion. Confirm newer requests are submitted once and
stale bookmarks do not advance presentation. On a qualifying stale bookmark,
check for one `emergency-stop-performed` record and listen for interruption of old
audio followed by the original newer request playing once. Check skipped recovery
when newer ownership is already known, another native ID is unidentified, or that
session has already used its recovery budget. A reported successful stop is not
proof that the newer request survived; capture unresolved cases without retrying.
Also verify replacement and completion/cancel through QuestFrame, Quest Log and Gossip. Native stopping,
silently purged requests, audible duplicates, event timing and UI rendering still
require targeted WoW: Forever checks. The user has manually validated the current
snapshot lifecycle; exhaustive native TTS edge cases are not established.

The user previously reported successful Pocket TTS and Microsoft Zira Desktop
narration with sentence streaming. The current snapshot
lifecycle also has user-reported manual WoW validation. Controller checks and
source review do not establish every native recovery or voice-refresh case.
For manual regression checks, use each voice with Split Text through manual
and automatic QuestFrame narration and Quest Log. Verify spinner removal, original
displayed text, sentence transitions/prefetch, completion, close/cancel, rapid
replacement, and `/reload`. Open Settings again to refresh voices and confirm
name-preserved selections after ID changes and `Not set` after removal/ambiguity.
Check both clients, family assignments, global/personal narrator, explicit personal
`Not set`, reset-to-global and reload. Whether Windows voice changes cause
the documented update event/native list refresh remains an in-game check; perform
any voice installation/removal separately and manually. This addon never registers
or unregisters SAPI engines.

## Development testing

Do not create or execute tests automatically. Explicit user approval is required
for either action. When tests have not been requested, use source inspection and
logical code review. Do not build a simulated WoW environment as a substitute for
the real client, or treat mocked APIs/events/frames/animations/native TTS as
runtime evidence.

Standalone Lua 5.1 checks under `Tests/` include:

- `Tests/Debug.lua` checks native registration table values, command parsing,
  chat/recorder gating, error visibility and session-only initialization using
  supplied tables and print capture. It does not simulate native slash dispatch.
- `Tests/VoiceSelection.lua` retains existing generated-catalog, resolver and
  saved-value checks. Small supplied unit/model/voice inputs isolate selection
  decisions. It loads no UI, creates no frames, delivers no events, and does not
  verify model loading, native voice availability or WoW SavedVariables persistence.
- `Tests/Gossip.lua` checks automatic activation, deduplication, cancellation, quest
  suppression, and speech forwarding in both clients with supplied dialogue data
  and recorded timer callbacks. Hook wiring is static; no native UI/events run.
- `Tests/ItemText.lua` checks page identity, readiness predicates, manual navigation,
  sequential continuation, shared automatic activation scheduling/cancellation and
  markup normalization with supplied scalar
  page data and call-recording doubles. It does not initialize native UI or simulate
  page loading, events, timers, or audio.
- `Tests/Narration.lua` checks immediate opening-callback submission, duplicate
  protection, presentation ownership predicates and callback isolation using supplied
  coordinator state and call-recording doubles. It does not load Talking Head or
  simulate native frames, animations, timing, audio or events.
- `Tests/SourceClosure.lua` checks source-owned closure, delayed Auto Play,
  pending presentation cancellation, cross-source replacement, Gossip navigation,
  Item Text page changes and manual STOP isolation under both client configs.
  It exercises production controllers with supplied visibility/page predicates
  and call recorders; hook wiring is static, with no native UI/events/audio.
- `Tests/TTS.lua` checks splitting/sanitization, speech forwarding, controller predicates,
  session state, stale/duplicate supplied events, bounded metadata, callback guards,
  error handling and diagnostic isolation. Its API doubles record calls; they do
  not model a native queue, STOP acknowledgements or authoritative event ordering.
  A counted STOP call is not proof of audio interruption or newer-request survival.

The retired lifecycle/integration suites and simulated Settings controls have been
removed. No client simulation or automated test runner replaces them. These
retained files are isolated Lua logic checks, not Talking Head or WoW integration
verification.

If execution is explicitly approved, run only the requested file from the addon
root, for example `lua Tests/VoiceSelection.lua`, `lua Tests/TTS.lua`, or
`lua Tests/Narration.lua`, `lua Tests/ItemText.lua`, or `lua Tests/Debug.lua`. Do not add
replacement tests to maintain counts or coverage. A logic-check result must be
reported separately from actual in-game verification.

Actual event delivery/ordering, frames/templates, animations, model readiness,
Settings interaction, audio, bookmark timing and native cancellation require the
real WoW: Forever client. The user has manually tested the current snapshot-based
Talking Head lifecycle successfully before the current immediate-submission and
scrollbar-fading changes. Those changes require targeted in-game checks, and the
earlier report does not establish exhaustive native TTS correctness.

## Quest narration

`OutLoud.UI.QuestIntegration` creates one unnamed `UIPanelButtonTemplate` button
parented to `QuestFrame` and retains the shared inspection `PlayerModel` as
`QuestIntegration.Model`. `OutLoud.NPCInspection:GetModel()` creates it once using
`CreateFrame("PlayerModel")` without a parent or explicit `Hide()`, matching the
user's working in-game inspection script. The button
is 100 by 22, labelled **Out Loud**, and anchored with
a separate gap frame between the current panel's native left and right action
buttons. If only one action button is shown, Out Loud sits beside it; if neither
is shown, Out Loud hides. Blizzard controls are not moved or resized; placement
still needs a client check.

`UpdateButtonVisibility()` centralizes visibility. It requires an open
`QuestFrame`, exactly one shown dialogue panel, a usable text API, and nonempty
dialogue. A shown `QuestFrameGreetingPanel` always hides the button, including
transitions where an older panel may still be shown. No panel or ambiguous panels
also hide it. Each click re-reads the panel and text instead of caching event state.

| Shown panel | Dialogue source |
| --- | --- |
| `QuestFrameDetailPanel` | `GetQuestText()` |
| `QuestFrameProgressPanel` | `GetProgressText()` |
| `QuestFrameRewardPanel` | `GetRewardText()` |
| `QuestFrameGreetingPanel` | None; button hidden |

Initialization adds `HookScript` callbacks after Blizzard's handlers:

- `QuestFrame`: `OnEvent`, `OnShow`, and `OnHide`.
- All four panels above: `OnShow` and `OnHide`.
- Available native action buttons: `OnShow` and `OnHide`.

The `OnEvent` hook refreshes after the frame's existing registered events, including
`QUEST_GREETING`, `QUEST_DETAIL`, `QUEST_PROGRESS`, `QUEST_COMPLETE`,
`QUEST_FINISHED`, and item/text refreshes. The module does not register quest events
on a second frame or maintain a separate quest state machine. If required frame
globals are absent, one temporary observer retries initialization on
`ADDON_LOADED`; it unregisters and releases its callback after setup succeeds.
Initialization and show/hide hooks never start speech. The single `OnEvent`
hook can also request narration for the three opt-in events described below.

On click, the module obtains current dialogue and tries the NPC first. When
`questnpc` and the inspection model are available, it clears the previous model,
calls `SetUnit("questnpc")`, then calls
`OutLoud.VoiceSelection:Resolve("questnpc", model)`. A nonnegative integer voice
ID, including `0`, keeps the NPC as speaker. Missing NPC/model, unresolved model
or family, unsupported gender, and missing or invalid configured voice instead
fall back once to the existing `VoiceSelection:ResolvePlayer()` used by Quest Log.
Those family/gender failure rules apply in Multiple Voices mode. Single Voice
overrides the displayed unit to `"player"` after the existing voice resolution,
and captures `GetTitleText()` alongside the dialogue at narration start.
The chosen model unit, title, and unchanged dialogue enter the same presentation lifecycle:

```lua
local accepted = OutLoud.Narration:Speak(speakerUnit, text, voiceID, displayTitle)
```

The Talking Head singleton is `OutLoud.UI.TalkingHead`.
`Narration:Speak(unit, text, voiceID, displayTitle, diagnosticSource, modelFileID,
onRequestEnded, sourceOwner, automatic, portrait)` uses the dialogue's prepared
portrait for NPC requests. When no portrait is supplied, it captures the
speaker name and faction at acceptance. The optional source owner is the integration singleton,
independent of the diagnostic label and the request/presentation ownership token.
Quest/Gossip pass the speaking UnitToken and resolved model FileDataID. The
prepared portrait is bound to the NPC at dialogue capture. FileDataID supplies
voice-resolution metadata and checks the prepared model before reuse.
`TalkingHead:Show(speaker, text, onOpening)` uses the captured data and prepares
the first shared speech chunk.
Quest narration passes an empty override if its title is missing, which displays
`"Quest"` instead of a previous title or a unit name. The title is set once per
request; loading, opening, sentence transitions and submission never reread quest UI state.
The title getters were checked against the local Forever export's `QuestInfo.lua`,
`QuestFrame.lua`, and `QuestLogDocumentation.lua`; their live results across
all Detail/Progress/Reward and Quest Log cases are not established by the general
lifecycle report and need targeted client checks.
The TTS entry point always streams sentences; quest integration never splits
sentences itself. `Narration:Speak()`
returns presentation-request acceptance, not native submission success. Native
submission occurs immediately when opening begins; rejection is reported through
the existing error logger and closes the presentation. Direct TTS methods retain
their synchronous return values. Speech rate retains its existing per-submission behavior.

The spinner turns on before speech submission. The shared `OutLoud.Narration`
controller supplies a session-end callback that hides Talking Head and clears
the spinner on completion,
stop, or failure. Each narration request gets a new presentation ownership token before speech
is submitted, so cancellation of the previous session cannot hide the new display.
The callback also handles completion during the native submission call. A
playback-start callback clears loading at the first valid current session
bookmark, once per session, and checks the same presentation
ownership token. The spinner stays on while speech is generating; submission
return and unowned playback-start events do not clear it. TTS does not depend on
the UI.
Changing quest stages updates button visibility and may cancel an automatic
activation that has not yet captured a narration request. Whole-window closure
calls `Narration:CloseSource(owner, reason)`, cancelling that source's delayed
activation. With its Auto Close enabled, `StopSource` stops only its accepted
request through the existing `Stop()` path, including requests waiting for an
earlier presentation's closing animation. With Auto Close disabled, accepted
speech remains captured. Quest Log continues to use unconditional `StopSource`.
A close from another source does not stop the current owner. Accepted snapshots
remain captured during navigation within a visible source. The Talking Head close button calls `Narration:Stop()` to
clear active/pending presentation ownership and scheduled automatic narration,
then starts closing, which immediately calls `TTS:Stop()`.

### Talking Head narration lifecycle

The visual singleton owns `State`: `Closed`, `Opening`, `Opened`, `Closing`.
`Narration.Narration` holds only the latest accepted request. Text, resolved voice,
speaker name/faction/model asset and source form its immutable
content. Submission bookkeeping is separate mutable request state. Accepted
text/title/voice are not reread or revalidated against live quest/gossip UI during
closing, opening or submission. Request-time integration guards remain required.

1. Replacement establishes the new owner and stops current TTS immediately,
   before any exit animation work.
2. While `Closing`, new requests replace the pending request without restarting
   the exit. `MainFrame.Close.OnFinished` sets `Closed` and hides the old root.
3. `Narration:OnClosed()` opens only the latest captured request. `Show()`
   accepts only `Closed`; it cannot interrupt an exit or replace visible content.
4. After starting the existing opening groups, `Show()` invokes `onOpening`.
   Narration submits immediately in that callback. Submission requires the same
   request owner and presentation transition, a shown frame in `Opening` or
   `Opened`, and no prior submission. It never queries quest selection, description,
   gossip, unit availability or voice configuration. There is no submission timer.
5. `MainFrame.TalkingHeadsInAnim.OnFinished` only sets `Opened` and applies the
   latest text progress received during opening. The main group ends at
   1.00 second. The exit takes 0.50 seconds. Opening start still submits TTS.

Each entrance/exit callback captures a transition identity and checks its phase.
Consumed/interrupted callbacks are cleared; even retained obsolete callbacks
cannot submit speech or finish a newer exit. Sentence exits also capture
presentation/fade identities, so an old
completion cannot consume a newer presentation's pending sentence. They preserve
the existing latest-pending-sentence behavior within the same active fade. TTS
callbacks and immediate submission check request ownership and transition identity.
The submitted flag is set before entering TTS to prevent duplicates under
reentrancy. Automatic activation and text-scroll timers remain separate. No
native-queue retry, polling or resubmission is added.

`Narration:Stop()` works before any TTS session exists and cancels pending work
while allowing the exit to finish. An optional `TTS.onStopRequested` observer is
called before session lookup/native STOP, including an idle Stop. Narration uses
it to invalidate pending presentation work for direct Stop/direct TTS replacement.
Its own cancellation and submission are guarded to avoid recursive native stops
or cancelling its incoming request. A pre-stop notification is needed so an older
stop cannot invalidate newer work requested reentrantly during native STOP.
The TTS controller has no quest or UI dependency; its existing session, bookmark,
prefetch, stale-playback and Emergency STOP decisions are unchanged.

Quest, Quest Log and Gossip validate/read their source only when activation
captures a request. Their UI refresh hooks no longer cancel accepted content.
Quest Log still rejects a click when selected quest and displayed details disagree,
or required UI/text/index data is unavailable; rejection leaves the current owner
alone. Navigation itself never creates a new narration request.

#### Shared NPC portrait rendering

Previously, Quest and Gossip bound the inspection model at activation and
Talking Head bound a single portrait model at presentation opening. A delay or
an outgoing animation could outlast the original NPC token.

Quest captures `questnpc` in the matching QuestFrame event post-hook, including
with Auto Play off. It associates the unit, name, faction and prepared model with
the quest ID, stage and text. Gossip captures `npc` when its existing refresh
hooks observe readable dialogue and associates the preparation with that
dialogue's text and speaker name.

With **Show Portrait** enabled, Talking Head lazily creates and reuses two
PlayerModels. The spare stays shown at zero alpha under
`UIParent` and binds immediately with `SetUnit(unit)`. At manual or automatic
activation, the separate NPC inspection path still resolves the voice using
`GetModelFileID()` and `UnitSex(unit)`. The source forwards its prepared portrait
when the dialogue, name and model ID still match. Single Voice and player fallback
continue to use `SetUnit("player")` at opening.

The visible slot stays attached to the original portrait area until exit ends.
It then returns to zero alpha. At the next opening, the current request can
promote its prepared slot by reparenting it to the portrait area, with the
existing idle pose and zoom. Opening does not look up or bind an NPC token.
An invalidated, absent or unready prepared model leaves the portrait area blank.
TTS starts with opening and does not wait for the model. A newer capture can
reuse the spare while an older narration is queued for opening, in which case
the older narration can proceed with a blank portrait.

The dialogue releases its ownership on replacement or source closure. Accepted
narration holds its own reference until STOP, replacement or completion. With
Auto Close off, an accepted portrait can survive source closure as long as
the client retains its model and the slot is still owned by that request.

With **Show Portrait** disabled, Quest and Gossip skip portrait capture and
confirmation, and opening skips slot promotion and the player portrait bind.
The independent NPC inspection path still resolves model-based voices.
Disabling clears staged models and invalidates their receipts without cancelling
the dialogue or its accepted narration. A portrait already on screen stays
attached until its presentation hides, then its slot is cleared. Re-enabling
allows a new read of a still-current Quest or Gossip dialogue to capture and
validate a fresh portrait before request acceptance. A queued request uses the
preference at opening; if its receipt was invalidated, the portrait area can be
blank. Opening never rebinds an NPC to replace a lost receipt.

Earlier user checks in Forever and Retail showed that `SetUnit("npc")` renders
the complete appearance and binding under a hidden parent can defer loading.
FileDataID is a metadata check and cannot reconstruct appearance. The local
Blizzard reference includes `SetKeepModelOnHide` and `OnModelLoaded`. It does
not establish that a unit-bound appearance survives token loss, or that a native
load notification identifies the binding that requested it. The shared path
keeps the staged models shown and uses neither API. Lua ownership prevents an old
capture from promoting a reused slot. Native retention, late loads and token
rebinding to the same FileDataID still require checks in both clients. Gossip
refresh can distinguish a new frame lifetime, text or name, but cannot distinguish
different NPCs with the same name and text inside one uninterrupted frame lifetime.

`Tests/TalkingHead.lua` checks source contracts and slot ownership with call
recorders. Run from the addon root:

```sh
lua Tests/TalkingHead.lua
python Tests/Build.py ReleaseChecks.test_talking_head_layouts
```

Also check preparation while the presentation root is hidden, the portrait's
position and opacity after reparenting, and repeated swaps during a running exit
animation. Standalone checks exercise addon ownership and do not establish native
rendering or retention.

Logical source walkthrough for this revision (not executed tests):

| Scenario | Ownership and state result |
| --- | --- |
| First narration from Closed | Capture, install owner, stop any direct TTS, open immediately and submit speech at opening start. |
| Replacement while Opened | Install new owner, cancel outgoing speech immediately, finish Closing, then open and submit the latest snapshot. |
| Replacement during Opening | Cancel active speech, invalidate its transition, finish Closing, then open latest. |
| Multiple replacements during Closing | Each accepted request replaces ownership; the same closing transition keeps running and drains only latest. |
| Rapid A → B → A Quest Log navigation | Successful Out Loud activations replace ownership in order; invalid/not-ready clicks are rejected. Navigation alone does not replace/cancel accepted snapshots. |
| Change selection after capture | Captured text/title/voice remain; neither opening nor submission reads the new selection. |
| Manual close during Opening | Clear owner, stop controller and finish Closing; stale opening/progress callbacks cannot submit or alter the display. |
| Manual close during active TTS | Clear owner, native Stop immediately, continue Closing; old TTS callbacks fail ownership checks. |
| Stale animation/TTS callbacks | Submitted flag, transition identity, owner and phase guards prevent changes to newer presentation/speech. |
| Repeated clicks on same quest | Each valid click creates a fresh owner and snapshot; only latest reopens/submits after the existing exit. |

The user manually tested the earlier snapshot-based lifecycle successfully in WoW.
Immediate opening-start submission and synchronized scrollbar fades require new
client checks. The table records source-level reasoning, not a claim that every
scenario has an individual recorded client test.
Native queue removal, stale playback, newer-speech survival after Emergency STOP,
all timer/event edge cases and every NPC appearance are not exhaustively verified.

### Readable-item narration

`UI/ItemTextIntegration.lua` uses the existing ItemTextFrame and the player's
`VoiceSelection:ResolvePlayer()` configuration, including Single Voice mode.
It registers in the TOC and `Core/Init.lua`, with the existing ADDON_LOADED retry
pattern if Blizzard's UI is not available yet. Its 100 by 22 `UIPanelButtonTemplate`
button anchors to the bottom-right of `ItemTextScrollFrame`, outside the scrolling
content. The native frame's OnEvent post-hook captures text after Blizzard handles
`ITEM_TEXT_READY`. BEGIN establishes a fresh item identity, even for identical
titles. Whole-window closure invalidates that identity and page continuation;
Auto Close controls whether it also stops the owned speech request. OnHide while
waiting for a requested page is treated as navigation; ITEM_TEXT_CLOSED confirms
closure even during that wait. A closure notification while the frame is shown
is ignored, preserving a reopened/current page.

The user verified `ItemTextGetItem`, `ItemTextGetPage`, `ItemTextGetText`,
`ItemTextHasNextPage`, `ItemTextNextPage`, and `ITEM_TEXT_READY` in Forever.
Tainted Scroll and Hallowed Sigil returned title/text; an eight-page test of
The Old Gods and the Ordering of Azeroth retrieved all 2,570 characters without
skips in about 1.94 seconds. That test collected pages asynchronously; production
never preloads a book and does not use its `_G.OutLoudBookPageTest.fullText` result.

Readable-item Auto Play uses `Database:GetAutoPlay("itemText")`, independently
of quests and gossip. Automatic items wait for `Database:GetAutoNarrationDelay()` after the
first displayed page becomes ready, before opening Talking Head. Quest and item
activation share `Narration:ScheduleAutoNarration(owner, request, isCurrent, start)`
and `CancelAutoNarration(owner)`, extracted from the existing quest timer path.
Each owner retains `PendingAutoNarration`; only the shared helper creates/cancels
the activation timer. The callback requires the same pending request, Auto Play
still enabled, and the integration's current-page/quest predicate before starting.
A zero delay activates immediately. Manual Out Loud activation and manual page
navigation cancel pending automatic activation and remain immediate once text is
ready. Page continuation does not add an activation delay between pages, and
sentence prefetch remains timer-free.

With Auto Play off, navigation remains silent until the player activates Out Loud.
After activation, both manual and automatic reads continue through remaining pages.
Disabling Auto Play, STOP, closing, changing items/pages or another narration
source cancels pending activation; stale callbacks cannot open Talking Head. An
accepted reading session still uses the existing STOP and page lifecycle.

Each page is a separate shared Narration request, with the item title and player
portrait. `Narration:Speak` accepts an optional seventh argument,
`onRequestEnded(reason, requestID)`. It is called once, with callback ownership
cleared before invocation. Natural completion begins Talking Head closing before
calling it; cancellation, failed submission, and replacement also notify pending
requests that never acquired a TTS session. A reentrant replacement callback cannot
make the superseded request stop a newer one.

Only `reason == "finished"` authorizes the next page. This comes from the existing
Split Text final owned utterance completion, never submission return, a start
bookmark, a timer or an estimated duration. The integration then checks the current
item/page identity and `ItemTextHasNextPage`, records the expected next page before
calling `ItemTextNextPage`, and waits for matching `ITEM_TEXT_READY`. There is no
page queue or native speech retry. The existing close-then-open sequence and TTS
queue/STOP safeguards remain in their own modules.

Native Next/Prev buttons use PreClick hooks, so active page narration stops before
Blizzard's OnClick runs. Optional gamepad page buttons receive the same hooks.
Automatic turns call the verified page API directly and do not trigger those input
hooks. The latest expected page replaces older pending navigation. Readiness also
detects a changed displayed page reached outside those buttons. Duplicate ready
notifications and old completion callbacks cannot repeat a submission or page turn.
On a stopped read, later readiness updates the button but does not reactivate it.
STOP or replacement before initial readiness also cancels the pending Auto Play
activation; it does not require a TTS session to exist.
Hooks on shared Narration and direct TTS entry/stop paths invalidate pending page
continuations when another source takes ownership, including between pages when
no TTS session exists. Own startup is recognized both during the immediate
`StartPage` call and during a later `Narration.Submit`: the coordinator's live
`Submitting` request must own the current page's request-end callback. This keeps
`Stop("replaced")` and `StartSession` notifications from cancelling continuation
when manual navigation waits for Talking Head to finish closing. Explicit STOP
still cancels, including while a page is submitting or awaiting readiness.
Closing ItemTextFrame always clears its continuation state. With Item Text Auto
Close enabled it also stops only its owned request, leaving unrelated narration
alone. With it disabled, captured speech may finish, but its detached completion
callback cannot turn pages or consume later readiness. A page request already sent
to Blizzard cannot be withdrawn; cancellation invalidates its narration continuation.

SimpleHTML layout tags are removed from the page payload and common named HTML
entities are decoded. The original API text is retained only for current-page
identity checks. Empty pages or unavailable player voices stop without guessing
speech completion or automatically skipping unread content.

Standalone checks cover addon state and supplied API values only. The user's API
tests do not establish this integration's hooks, event ordering, UI placement or
audible completion behavior. Verify in Forever:

- Single-page scrolls/letters and the eight-page book, with Auto Play both on and off.
- Configured delays 0, 2 and 5: Talking Head opens only after automatic activation;
  STOP, close, manual activation and navigation during the wait prevent duplicates.
- Activation from a middle page; no page advance until the last spoken segment ends.
- Next/Prev during playback, repeated navigation while waiting, and fitting versus
  overflowing item layouts, including ParchmentLarge.
- STOP/close and another narration source during speech, Closing and pending page
  loading; delayed READY must not revive a cancelled read.
- Switching items, including equal titles; reopening, reload, voice failure, and
  any gamepad navigation/binding paths in use. PreClick/event behavior and actual
  native audio cancellation still need client verification.

### Source Auto Play, Auto Close, and quest activation

`Database:GetAutoPlay(source)` / `SetAutoPlay(source, enabled)` and
`GetAutoClose(source)` / `SetAutoClose(source, enabled)` use `quest`, `gossip`, and
`itemText` identities. They store booleans in `autoPlay[source]` and
`autoClose[source]` within the existing client profile: `OutLoudDB` for Forever,
`OutLoudRetailDB` for Retail. No master switches or source-specific delays exist.
`HasAutoPlay()` determines whether the shared delay slider is enabled.

On initialization, each missing Auto Play value inherits the legacy
`autoNarrateQuests == true` preference (absent/false means off). Existing source
values, including false, take precedence. The legacy key is then retired. Each
missing Auto Close value defaults to true. Reinitialization/reload preserves
source values and table identities; voices and unrelated settings are retained.
Migration never reads or copies the other client's profile.

Each integration owns `SettingsSource` and its existing activation predicate.
Disabling a source cancels only its pending timer, pre-readiness activation, and
accepted automatic request that has not submitted TTS yet. The coordinator marks
initial automatic requests explicitly; it relinquishes an unsubmitted one through
its existing request-cancellation helper without a global STOP that could cancel
another source's delay. Manual requests and submitted speech remain active.
Gossip's observed-dialogue identity is retained so disabling/repeated refreshes
cannot replay the same response. Item Text distinguishes pending activation from
an ongoing reading: disabling Auto Play suppresses an unstarted navigation read,
but ongoing manual/automatic readings still continue between pages.

`Narration:CloseSource` always cancels that source's delay. Its Auto Close flag
controls whether the existing owner-checked `StopSource` is invoked. False leaves
accepted requests intact, including ones awaiting the previous closing animation.
NPC quest dialogues and Quest Log narration share the `quest` Auto Close flag,
while retaining distinct request owners. Explicit STOP and Talking Head closure
are unchanged, as are presentation animations. Quest Log remains manual.

Item Text uses the existing waiting/expected-page state to preserve transient
hides during both narrated and silent Next/Previous navigation. Silent navigation
updates the ready page without starting speech. Confirmed ITEM_TEXT_CLOSED while
the frame is hidden detaches continuation regardless of Auto Close. Item completion
also requires the captured page to remain current and the frame to be shown.
No closure timers, new Blizzard APIs, event frames, or duplicate hooks were added.

Targeted standalone logic/static validation passed (Lua 5.1 via the installed
`lupa.lua51.LuaRuntime`, plus Python):

```sh
lua Tests/SourceSettings.lua
lua Tests/SourceClosure.lua
lua Tests/ItemText.lua
lua Tests/Gossip.lua
lua Tests/Narration.lua
lua Tests/Narrator.lua
python Tests/Settings.py
```

These cover both clients' settings migration/isolation, source activation and
closure flags, manual playback, Gossip changes/deduplication, item manual and
automatic navigation, hidden deferred readiness, actual-close inputs during pending
activation/page loading, accepted requests awaiting presentation, STOP, stale
callbacks, and source replacement. Changed Lua files also compile under Lua 5.1.
No frames are constructed or native events/queues/audio simulated by these checks.
No in-game testing was performed. Native Settings layout, event ordering and audio
remain unverified for this change. In particular, distinguishing a transient item
hide from closure while waiting relies on the existing ITEM_TEXT_CLOSED path;
source inspection and supplied logic inputs do not prove its native ordering.

`OutLoudDB.autoNarrationDelay` stores seconds, defaulting to `2`. Database access
uses `GetAutoNarrationDelay()` and `SetAutoNarrationDelay(delay)`. Initialization
and the setter clamp numeric values to 0–5 and round to the nearest 0.5-second
step; invalid values use the default. Valid existing values are preserved.
`Database.AutoNarrationDelay` supplies the shared default, bounds, and step.

The Settings page shows **Auto Play** with Quest, Gossip and Item Text
checkboxes, the shared **Auto Play Delay**, then **Auto Close** with the same
three checkboxes. Speech Rate, TTS Separator Sound and TTS Volume follow. There is no
reading-mode selector. A shared checkbox helper reuses the existing artwork,
label hit area and hover behavior for all these controls. The helper uses
`SettingsCheckboxTemplate`, `SettingsCheckboxMixin:Init()`, and its
`OnValueChanged` callback from the local Forever export's
`Blizzard_Settings_Shared/Blizzard_SettingControls.xml` and `.lua`. Its tooltip
handlers and large hover highlight are disabled; interaction covers only the
checkbox and label. The visible description shares the existing description
font/wrapping and is included in the page's scroll height.

**TTS Separator Sound** uses the same checkbox styling in Forever and Retail.
It reads `C_TTSSettings.GetSetting(Enum.TtsBoolSetting.PlaySoundSeparatingChatLineBreaks)`
when created and whenever the checkbox is shown. A user toggle immediately calls
`C_TTSSettings.SetSetting` with the same enum and the checkbox's boolean value:
checked enables the sound, unchecked disables it. Its description identifies the
effect on WoW's global TTS behavior. There is no addon default, initialization
write, or SavedVariables copy of this setting.
The API boolean signatures are source-inspected in Blizzard's
[Forever TTS settings documentation](https://github.com/Gethe/wow-ui-source/blob/15666a6e67938a1ab5caf041406464251db111ca/Interface/AddOns/Blizzard_APIDocumentationGenerated/TTSSettingsDocumentation.lua)
and [Retail TTS settings documentation](https://github.com/Gethe/wow-ui-source/blob/18c6d677b605b312f3d813d498404631fb941977/Interface/AddOns/Blizzard_APIDocumentationGenerated/TTSSettingsDocumentation.lua).

Targeted static checks: `python Tests/Settings.py`. These inspect source wiring,
both TOCs, and scroll layout without constructing frames or calling WoW APIs.
Lua 5.1 compilation also passed for changed Lua files. No in-game testing was
performed for this control; native rendering and sound behavior remain unverified.

**TTS Volume** follows TTS Separator Sound in the shared Forever/Retail Settings
page. It uses `MinimalSliderWithSteppersTemplate` with 100 steps across 0-100,
displays an integer percentage, and includes its description in scroll sizing.
Creation and `OnShow` read the native setting. Programmatic refresh callbacks are
guarded against writes; only a user change calls `C_TTSSettings.SetSpeechVolume()`,
then refreshes from native readback. There is no addon SavedVariable, startup
override, reset button, or migration. Native changes made elsewhere appear when
the control is next shown; no continuous settings-change listener is installed.
The description explicitly identifies that changing volume also changes WoW's
Text-to-Speech volume setting.

The slider is disabled when either native volume accessor is unavailable or the
getter returns a nonnumeric, nonfinite, or out-of-range value. Playback still uses
a valid getter value when only the setter is missing. If no valid native value is
available, playback retains the previous volume of 100 without writing it back.
Each sentence reads volume immediately before submission; changing volume does
not restart or stop narration, and already submitted parameters remain unchanged.
Native effects on playing or prefetched speech require in-game verification.
Existing opt-in debug logging includes requested slider values, native readback,
and each `SpeakText` submission's voice ID, rate, volume and native/fallback source.
Current and retired attempt snapshots retain the same submitted parameters, even
when debug event recording is disabled. These values identify the addon-to-native
API boundary; they do not prove the selected voice engine applied audible gain.

Focused checks: `python Tests/Settings.py`, `lua Tests/SettingsVolume.lua`, and
`lua Tests/TTS.lua` (standalone Lua 5.1, or `lupa.lua51.LuaRuntime` when no Lua
executable is available). Static checks cover both TOCs, native slider wiring,
description/layout integration, and setter ownership. Logic checks exercise
production refresh/change callbacks with supplied value/enabled receivers and
native-setting inputs; they construct no frames. Controller checks cover fresh
per-sentence volume reads, 0/100 endpoints, unavailable/invalid values, and the
absence of resubmission or STOP during a volume change. These are standalone
checks only; native rendering, widget interaction, persistence and audible volume
remain unverified in both clients.

Below the Auto Play checkboxes, **Auto Play Delay** uses `MinimalSliderWithSteppersTemplate`
from `Blizzard_SharedXML/Shared/Slider/MinimalSlider.xml` and `.lua`, the same
control used by native Settings sliders. `Init(value, min, max, steps, formatters)`
receives 10 steps across 0–5 seconds. The right-label formatter displays values
such as `0 s`, `0.5 s`, and `2 s`; `OnValueChanged` saves changes. `SetEnabled()`
disables both the slider and its stepper buttons when all three Auto Play settings are off.
Checkbox changes and opening the controls refresh the saved value and enabled
state, with programmatic refreshes excluded from saving.

**Speech Rate** follows the Auto Close section and reuses
`MinimalSliderWithSteppersTemplate`, with 20 steps across -10 to +10. The local
Forever export's `Blizzard_ChatFrame/Shared/TextToSpeechCommands.lua` defines
`TEXTTOSPEECH_RATE_MIN = -10` and `TEXTTOSPEECH_RATE_MAX = 10`;
`VoiceChatDocumentation.lua` confirms the numeric `SpeakText` rate argument.
The slider displays the integer value, prefixes positive values with `+`, and
labels its endpoints Slower/Faster. A native `UIPanelButtonTemplate` button
resets it to 0. Both controls remain enabled independently of automatic narration.

`OutLoudDB.speechRate` defaults to `0`. `Database.SpeechRate` supplies the shared
bounds and step; initialization, `GetSpeechRate()`, and `SetSpeechRate(rate)`
validate values. Out-of-range integers are clamped; missing, nonnumeric,
fractional, or nonfinite values fall back to 0. Existing settings are retained.
The TTS submission reads this setting for every sentence request. Changing it does
not restart playback; an already prefetched sentence
retains its submitted rate. No global Blizzard speech-rate setting is modified.

Retained Lua logic checks cover rate validation, saved-value handling and
sentence submission parameters. They do not cover native slider behavior or
WoW persistence. In-game verification is required for slider rendering,
stepper/drag interaction, `/reload` persistence, and audible speed at -10, 0,
and +10 with Split Text. Check rate changes during split playback and
confirm subsequent submissions adopt the new rate without interrupting audio.

For quest dialogue, only the existing `QuestFrame` `OnEvent` post-hook schedules
automatic narration, after Blizzard handles the event and Out Loud refreshes
button visibility:

| Event | Current dialogue source |
| --- | --- |
| `QUEST_DETAIL` | `GetQuestText()` |
| `QUEST_PROGRESS` | `GetProgressText()` |
| `QUEST_COMPLETE` | `GetRewardText()` |

These events were verified in-game by the user. The local shared
`Mainline/QuestFrame.lua` registers them and shows their corresponding panels;
the panels' `OnShow` handlers hide the previous panels before the post-hook runs.
The event hook calls `ScheduleAutoNarration(event)` to capture the dialogue and
prepare the portrait, including with Auto Play off. When Auto Play is enabled, a zero delay
calls `StartCurrentNarration()` immediately; other values create one cancellable
`C_Timer.NewTimer()` through the shared Narration activation helper, with the
request still held in `QuestIntegration.PendingAutoNarration`. The request
captures `GetQuestID()`, the current text, and its source. Before reading, the
callback checks that this is still the pending request, automatic narration is
enabled, and the same quest/page/text is still available. It then calls the same
`StartCurrentNarration()` wrapper as the manual button, which invokes
`SpeakCurrentText()` with existing error handling, text validation, NPC-to-player
fallback, and shared narration lifecycle.

Replacing the automatic event, closing QuestFrame, changing the quest/page/text,
disabling automatic narration, or starting manual QuestFrame narration cancels
and clears the pending timer. Existing frame lifecycle hooks check context;
a post-hook on `Database:SetAutoPlay()` handles disabling the matching source.
Post-hooks on `Narration:Speak()` and `Narration:Stop()` cancel the scheduled timer
when a shared presentation request is accepted or manually cancelled, before TTS
submission exists. The `TTS:StartSession()` hook remains necessary for direct TTS
calls. Disabling Quest Auto Play cancels its activation timer and any accepted
automatic request still awaiting submission. Manual requests and submitted speech
remain owned until replaced, stopped or completed.
Cancelled callbacks cannot revive an old quest request. The quest path adds no
event frames, polling, or show/hide narration triggers; the timer only schedules the
automatic path, without changing TTS generation or streaming.

The manual button's visibility and placement are independent of these settings.
Manual QuestFrame narration cancels any pending automatic activation and captures
its request immediately. Quest Log also captures on explicit click and skips the
configurable activation delay. Both use the same closing/opening lifecycle and
submit speech immediately when opening begins.

Check the default-off state, slider layout and disabled state, 0.5-second steps,
seconds formatting, default delay and persistence after reload in-game. Verify
all three automatic page reads with zero and nonzero delays in both voice assignment modes,
NPC/player fallback, cancellation on close/page change/disable/replacement, and
manual QuestFrame and Quest Log activation without the configurable delay or a
later duplicate. Confirm submission begins with opening, without an additional gate.

### Quest Log player narration

`OutLoud.UI.QuestLogIntegration` uses the actual shared layout loaded for
Forever/Camelot by `Blizzard_UIPanels_Game.toc`: `Mainline/QuestMapFrame.xml`
and `.lua`, with `Camelot/QuestMapFrameOverrides.lua` and
`Camelot/QuestMapFrameUtils.lua`. These files are under
`DevResources/BlizzardInterfaceCode/Interface/AddOns/Blizzard_UIPanels_Game/`.
`Blizzard_WorldMap/QuestLogOwnerMixin.lua` supplies the parent map/log lifecycle.

The frame is `QuestMapFrame`, whose `DetailsFrame` aliases
`QuestMapFrame.QuestsFrame.DetailsFrame`. `DetailsFrame.BackFrame.BackButton`
is Blizzard's **Back** control in both inspected clients. Out Loud creates a
sibling button in `BackFrame`, anchors its `LEFT` to Back's `RIGHT` with an
8-unit gap and zero vertical offset, and uses Back's button size. This follows
the native Back placement and leaves the right side for the Warband completion
indicator. The placement change was checked statically only, not in-game.
Neither the native button nor the quest description scroll child is modified.

Visibility requires the log and description detail viewport to be visible,
a positive selected quest ID matching `DetailsFrame.questID`, a valid log index,
and a nonempty description. `HookScript` follows the existing frame events and
show/hide handlers. Post-hooks on `QuestMapFrame_ShowQuestDetails` and
`QuestMapFrame_CloseQuestDetails` also cover quest switching and returning Back.
Initialization waits on `ADDON_LOADED` if the native UI has not loaded;
there is no polling or forced Blizzard addon loading.

Every click rereads `C_QuestLog.GetSelectedQuest()`, resolves its log index with
`C_QuestLog.GetLogIndexForQuestID()`, then obtains only the first return value of
`GetQuestLogQuestText(questIndex)`. Objectives are never submitted. It resolves
the player's configured voice with `VoiceSelection:ResolvePlayer()` and captures
`C_QuestLog.GetTitleForQuestID(questID)` using the same validated ID as the description.
It calls `OutLoud.Narration:Speak("player", description, voiceID, displayTitle)`.
Later selection changes cannot replace the active narration's title.

Explicit player token mappings are:

| Race token | Voice Family |
| --- | --- |
| `Human` | `HUMAN` |
| `Orc` | `ORC` |
| `Dwarf` | `DWARF` |
| `NightElf` | `NIGHT_ELF` |
| `Scourge` | `UNDEAD` |
| `Tauren` | `TAUREN` |
| `Gnome` | `GNOME` |
| `Troll` | `TROLL` |
| `BloodElf` | `BLOOD_ELF` |
| `Draenei` | `DRAENEI` (Retail catalog only) |
| `Goblin` | `GOBLIN` |

No speculative Forever/custom race aliases, including a player token for
`SKYBORNE`, are added. Gender remains `UnitSex("player")`: 2 Male, 3 Female.

Both entry points share one presentation ownership token in `OutLoud.Narration`.
It forwards the existing end, playback-start, and text-progress callbacks from
`TTS:Speak()` to the same Talking Head. New narration replaces ownership before
TTS cancels the previous session, so a stale callback cannot hide the new speaker.
Sentence streaming, loading, sentence fades, paged scrolling, and close/cancel
behavior remain in their existing services. With Auto Close > Quest enabled,
closing the Quest Log or returning Back from its detail viewport stops its owned
narration and closes Talking Head. With it disabled, accepted narration continues,
including requests awaiting presentation. Late closure from another source cannot
stop it, and Quest Log closure cannot stop another source's narration.
Selection changes inside a visible detail viewport preserve accepted snapshots.

`Tests/SourceClosure.lua` passed for both clients with Quest Auto Close on/off,
active and pending Quest Log requests, Back/detail closure, stale source closes,
natural completion, manual STOP, and Talking Head close. `Tests/SourceSettings.lua`,
`Tests/Narration.lua`, `Tests/Clients.lua`, `python Tests/Settings.py`, and Lua 5.1
compilation of changed Lua files also passed. This is standalone logic/static
validation only; no in-game testing was performed for this Auto Close change.

The general lifecycle validation does not establish every Quest Log button
placement/visibility case, player appearance/voice token, or description-only read
with Split Text. Use targeted client checks for affected cases and cross-source replacement.

### Gossip narration

`OutLoud.UI.GossipIntegration` adds one persistent 100 by 22
`UIPanelButtonTemplate` button parented to the standard `GossipFrame`. Its anchor
is `RIGHT` to `GossipFrame.GreetingPanel.GoodbyeButton`, `LEFT`, offset `-8, 0`.
The native Goodbye button, scroll box, gossip options and quest lists are unchanged.
The Out Loud button hides when the frame/greeting panel closes, Goodbye is hidden,
or the current gossip text is empty, invalid or unavailable.

The local Forever export loads `Shared/GossipFrameShared.lua` and
`Mainline/GossipFrame.lua`/`.xml` through `Blizzard_UIPanels_Game.toc`.
`GossipFrameSharedMixin:Update()` inserts `C_GossipInfo.GetText()` as the greeting
before inserting separate quest and option entries. `GossipInfoDocumentation.lua`
also declares this API. Out Loud reads only `C_GossipInfo.GetText()` for manual
and automatic activation; it never extracts option labels, player responses or
quest-list text.

`Mainline/CustomGossipFrameBase.lua` routes `GOSSIP_SHOW` and `GOSSIP_CLOSED`
through `CustomGossipFrameManager` to the standard frame's `HandleShow()` and
`HandleHide()`. `HandleShow()` calls `Update()`. Out Loud installs a post-hook on
the frame's `Update()` method, plus show/hide hooks on the frame, greeting panel
and Goodbye. These existing hooks now refresh visibility and observe readable
text/name changes, including pages updated while the frame remains open. Root
hiding explicitly clears pending activation and the observed dialogue. No second
GOSSIP_SHOW/CLOSED registration, polling, or model-loading timer is added.
Initialization uses one guarded `ADDON_LOADED` observer if the native layout is
absent, without force-loading UI.

`Core/NPCInspection.lua` retains one unparented, unhidden PlayerModel.
`GetModel()` creates it once; `LoadUnit(unit)` clears the previous model and calls
`SetUnit(unit)` before returning it. Gossip can initialize and read before
QuestFrame exists. QuestIntegration retains an alias to this same frame and uses
the same load helper for `"questnpc"`; gossip uses `"npc"`. Talking Head's portrait
model remains separate. A failed/unready model uses the existing player fallback,
without guessing a previous model or delaying speech.

On manual or automatic activation, gossip captures current text and the NPC name. Single Voice
uses `VoiceSelection:Resolve("npc")` for Male & Female when the NPC exists
and `VoiceSelection:ResolvePlayer()` otherwise. It displays the player model and NPC
name. Multiple Voices loads `"npc"` and calls `VoiceSelection:Resolve("npc", model)`:
FileDataID selects the generated Voice Family and `UnitSex("npc")` selects gender.
It never calls `UnitRace("npc")`. Failed NPC resolution uses the player's model
and configured voice while retaining the captured NPC name. A missing NPC name
uses `Unknown`; an unusable player/narrator voice stops the request.

`Narration:Speak()` receives the original text and captured title, so later gossip
pages cannot change an active display. The TTS controller handles sentence
streaming, rate, sanitization, XML escaping, ownership and replacement.
Closing GossipFrame hides its button and cancels its automatic activation. It
stops owned narration only when Gossip Auto Close is enabled. Greeting/options refreshes within the visible whole frame
do not count as closure. Subsequent reads recapture identity/text
and clear the shared inspection model before loading. Starting gossip speech
cancels a pending automatic quest request when the shared narration request is
accepted, before its opening completes. Updating visible gossip does not cancel
accepted snapshots. Auto Play can replace them through the normal narration path
when the next readable gossip text is activated.

Gossip Auto Play uses `Database:GetAutoPlay("gossip")` and the shared
`GetAutoNarrationDelay()` without client-specific logic.
`Refresh()` retains the last observed text and NPC name before invoking
`Narration:ScheduleAutoNarration()`. Repeated UI refreshes with unchanged data
neither restart a pending delay nor replay text after activation or cancellation.
Text/name changes cancel the old timer and schedule the new dialogue. Returning
to earlier text after a different response, or reopening the frame, can read it
again. Empty text, hidden greeting/Goodbye controls, or a visible native QuestFrame
suppress Gossip Auto Play. The quest integration remains responsible for quest
pages; it is not modified.

A delayed request checks its observed-dialogue identity, current text/name,
readability, quest visibility and the enabled setting before calling the existing
`StartCurrentNarration()` wrapper. Zero delay uses that same wrapper immediately.
`SpeakCurrentText()` cancels a pending automatic activation and records the
manually/automatically selected dialogue, then uses the existing voice resolver
and `Narration:Speak()` once. The snapshot used during the delay is a predicate,
not the accepted text/voice request.

Post-hooks on `Narration:Speak/Stop`, `TTS:Stop/StartSession`, and disabling the
Gossip Auto Play setting cancel pending Gossip Auto Play. The
observed dialogue is retained so repeated refreshes cannot undo STOP, another
source's interruption, or a manual click. `TTS:Stop("finished")` is excluded:
normal completion of the previous response must not cancel the next response's
pending delay. Enabling Auto Play while the same
already-observed dialogue remains open does not rearm it; opening or a text/name
change is the trigger. Accepted narration continues under the existing shared
lifecycle until replaced, stopped, or finished.

Targeted validation passed with Lua 5.1 (`lupa.lua51.LuaRuntime`):

```sh
lua Tests/Gossip.lua
lua Tests/Clients.lua
lua Tests/ItemText.lua
lua Tests/Narration.lua
```

`Tests/Gossip.lua` exercises the production shared scheduler, Gossip controller,
database and voice resolver with supplied text/name/visibility inputs and explicit
recorded timer callbacks. Both client configurations cover disabled/manual reads,
delays 0/2/5, repeated refreshes, text/name changes, close/reopen, stale callbacks,
manual/STOP cancellation, quest overlap, Single Voice and Multiple Voices/fallback,
natural-completion versus interruption, zero-delay reentrancy, and unavailable
voices. Cancellation-hook wiring and shared
TOC loading are checked statically. No frames are constructed, UI events dispatched,
native timer timing simulated, or speech submitted. Static/logic checks do not prove
native event ordering, token readiness, actual model rendering or audible behavior.

No in-game testing was performed for this extension. Existing source inspection
establishes the hook paths, while runtime timing remains unverified in both clients.
Text/name deduplication cannot distinguish different NPCs with identical names and
text if the UI never exposes a close/change. Custom gossip windows remain outside
the standard GossipFrame integration.

Source inspection establishes the API/layout and routed lifecycle above. The user
reported in-game `"npc"` availability, name, sex, `SetUnit("npc")` and a valid model
ID for Daniel (`1011653`, `HUMAN`). The successful lifecycle report does not
exhaustively establish greeting retrieval, button placement, actual hook/event
order, immediate readiness across NPC switches, portrait/title appearance,
audio/bookmark edge cases or scrolling.
Check both voice assignment modes, empty greeting/options-only pages,
repeated clicks, NPC/page changes, close/reopen, fallback, and Gossip-before-QuestFrame
loading. For Gossip Auto Play, verify zero/nonzero delay, repeated native updates,
subsequent response text, manual override, STOP, close/reopen, and transition into
quest pages without duplicate narration in each client.

### Talking Head visual animations

`UI/TalkingHead.xml` defines an independent `OutLoudTalkingHeadTemplate`, using
the hierarchy, fonts, decorative atlases, and native animation definitions from
the local export at
`DevResources/BlizzardInterfaceCode/Interface/AddOns/Blizzard_FrameXML/TalkingHeadUI.xml`
and sequencing from the adjacent `TalkingHeadUI.lua`. Out Loud does not instantiate
Blizzard's live `TalkingHeadFrame` or attach its conversation/model mixins.
Both roots measure 570 by 155 UI units before client scaling. The independent
`OutLoudTextOnlyTalkingHeadTemplate` uses the faction parchment atlas at its
native dimensions. The visible parchment edge is 14 units inside the atlas.
The Text Only viewport has 20 units of padding from the visible parchment on
the left, right and bottom. The name starts 29 units below the frame top.
Dialogue shares its left edge and starts 6 units below it. The left, right
and bottom frame insets are 34 units, yielding a 502-unit viewport. The portrait
viewport uses 28-unit right and bottom frame insets, yielding a 392-unit
viewport. Both layouts hide the native scrollbar and use
its controller for mouse-wheel steps. Both layouts are
centered horizontally at `UIParent`'s top with a Y offset of -60, using scale
1.05 in Forever and 1 in Retail. Both client configs use `BACKGROUND` strata.
The layouts share the XML components for name, dialogue and background plus the
Lua controller for spinner, scrolling, sentence progress and transitions.
Faction atlases and name colors use captured speaker data. Player portraits keep
`SetUnit("player")`; NPC portraits on both clients use the supplied NPC UnitToken
through the shared `SetUnit` path described above.

The root stays at alpha 1. The common text/scrollbar parent resets to alpha 0.
Other animated regions reset to alpha 0.01. The portrait backdrop belongs to
the animated portrait container, which hosts the active PlayerModel.
`Fadein` and `TalkingHeadsInAnim` use these timings in seconds:

| Element | Start delay | Fade duration |
| --- | --- | --- |
| Portrait frame, model, model backdrop | 0 | 0.428571 |
| Text background | 0.228571 | 0.428571 |
| Name | 0.285714 | 0.142857 |
| Dialogue text and scrollbar | 0.428571 | 0.142857 |
| Close button | 0.428571 | 0.428571 |

Entrance timings use the original order and a common factor of 4/7. The name
and text offsets remain native animation delays, so stopping a group cancels its
pending fades.
All animations use order 1 and retain Blizzard's `setToFinalAlpha` behavior.
Decorative alpha peaks at 0.7 and returns to 0. The timings below are start
delay plus duration, in seconds.

| Effect | Fade in | Fade out | Other tracks |
| --- | --- | --- | --- |
| Top glow | 0.085714 + 0.142857 | 0.228571 + 0.285714 | Scale 0.085714 + 0.142857 |
| Left glow | 0.20 + 0.142857 | 0.485714 + 0.142857 | Translation 0.20 + 0.457143, scale 0.20 + 0.40 |
| Right glow | 0.20 + 0.142857 | 0.542857 + 0.142857 | Translation 0.20 + 0.457143, scale 0.20 + 0.40 |
| Name sheen | 0.285714 + 0.285714 | 0.571429 + 0.285714 | Scale 0.285714 + 0.142857 |
| Text sheen | 0.428571 + 0.285714 | 0.714286 + 0.285714 | Scale 0.428571 + 0.142857 |

The text-only entrance keeps the background, name, text, close button and two
sheen tracks at their original timings. Each sheen spans its own anchor region
plus 8 units at each side and retains its original height and vertical offset.
The portrait fade and its top and side glows belong to the portrait layout.
The text sheen still finishes at 1.0 seconds in both layouts. The shared sentence
transitions fade out and in for 0.08 seconds each.

`Hide()` stops entrance effects and runs the selected layout's `Close` groups
over 0.50 seconds. The text/scrollbar exit starts from its current opacity,
including when opening or a sentence fade is interrupted. The main close group's completion hides the root.
Repeated Hide calls keep the running exit. Show only runs in `Closed`, resets
alpha and animation transforms, promotes the prepared portrait, prepares the text,
and starts a fresh entrance.
Opening start submits speech immediately; entrance completion only changes
visual state and applies any buffered text progress.
**Show Portrait** is stored in each client's existing account-wide
SavedVariables table and defaults to true for new and existing profiles. The
controller selects the layout when opening a request. Changing the option
during playback or exit leaves the current layout in place through close.
Unused name/text `Fadeout` groups have been removed; Out Loud does not perform
Blizzard's automatic conversation-line transitions.
Conversation timers, sound playback, and model animation kits requiring
`C_TalkingHead` are deliberately excluded.

The spinner stays outside these animation groups and remains controlled by
`SetLoading()`. The close button requests cancellation immediately. Opening start
submits speech immediately; closing completion releases the latest pending request.
Targeted in-game checks are required for native XML/template
loading, fonts/atlases, model/backdrop opacity, movement, and interrupted reuse.

### Speaker model idle pose

The shared Talking Head uses `PlayerModel:SetAnimation(0, 0)` after loading either
the NPC or player, and on playback finish/cancellation and close. Playback does
not start model gestures or animation timers. The randomized conversation
controller, its completion callbacks, and its state have been removed.
Blizzard-style frame animations, sentence transitions, scrolling, and loading
remain independent and unchanged. Verify the default idle pose on NPC/player
models in-game.

### Playback-following text viewport

`TextFrame.Scroll` clips a scroll-child FontString inside the original dialogue
bounds, with the existing font and color and a narrow scrollbar gutter. The
Blizzard text-fit mixin is omitted here so overflow scrolls at the existing font
size instead of shrinking the text. The dialogue entrance/exit groups target
the common `TextFrame` parent, including the scrollbar. The FontString keeps
local alpha 1 and the common parent resets to 0 before opening, avoiding compounded
opacity. The text sheen anchors to
the fixed viewport, so it does not move with the scroll content.

Talking Head prepares the first chunk using `TTS:BuildSpeechChunks()` before
the entrance.
The shared Narration coordinator forwards the fifth TTS callback only while its
request and presentation transition still own the display. Talking Head buffers
the latest progress during Opening and applies it when opening completes.
Sentence ownership notifications change the display; prefetch submissions do not.
Later changes use native `SentenceOut` and `SentenceIn` alpha groups, each lasting 0.08 seconds and targeting `TextFrame`
so text and scrollbar share opacity. An interrupted sentence entrance is sampled
before stopping it; the next exit starts from that alpha instead of flashing to 1.
The new sentence replaces the old text between them and resets scrolling. These groups do not animate the
portrait, name, background, close button, or spinner. A rapid new sentence replaces
the pending display rather than starting an obsolete transition.

The existing current-session ownership callback starts UI auto-scroll for each
active sentence after its fade swaps the text.
In `UI/TalkingHead.lua`, `INITIAL_SCROLL_DELAY = 10` waits ten seconds before the
first page moves. `SCROLL_PAGE_FACTOR = 1.0` sets each page distance to one viewport
height, and `SCROLL_SPEED = 18` moves it at eighteen UI pixels per second. Between
pages, `SCROLL_PAUSE = 10` waits another ten seconds. A cancellable timer owns
each wait; its callback checks timer identity and current display state before
starting movement. One `OnUpdate` handler advances the native vertical scroll
offset only while a page is moving. Scrollbar updates disable native interpolation
so it does not introduce a second movement controller. There is no text Translation
animation or compensating FontString-anchor movement. Motion stops at the bottom
or when playback ends, text changes, or Talking Head hides. This fixed UI speed
does not estimate audio duration or follow individual words; no word-level or
intra-sentence UI bookmarks are inserted into speech.

Blizzard's native `MinimalScrollBar` sits beside the clipped viewport, clear of
the close button and spinner, and hides when text fits. Its ends are inset from
the dialogue bounds and its native track has compact arrow gaps suitable for this
short viewport. Its visible extent and
scroll percentage follow the text layout and viewport position. Thumb dragging,
native scrollbar controls, and mouse-wheel input over the viewport pause auto-scroll
for the current text. A new narration or split sentence enables it again.
Programmatic scrollbar updates are guarded because native `SetScrollPercentage`
also emits `OnScroll`; they cannot be mistaken for manual input or recurse.
All scroll positions are clamped to the measured vertical overflow.
Closing disables mouse input on the track, thumb and arrows, and disables wheel
input on both the viewport and scrollbar before calling native STOP. Existing
drag/repeat updates are cancelled. Input is restored on the next opening. This
does not change `SetHideIfUnscrollable(true)`; layout still owns overflow visibility,
and newly shown scrollbar artwork inherits the current text opacity.
For client verification, check overflowing and fitting sentences, rapid sentence
changes, close during entrance or a sentence fade, held-drag/arrow cancellation,
replacement and reopening. No standalone check proves native alpha interpolation.

New narration and displayed sentences reset to the top. Finish stops text motion
and retains the final text at its current position during the existing closing
sequence.
Cancellation stops pending fades/motion and resets to the top. A normal finish
retains the last scroll position during the exit and resets when the root hides.
Replacement waits for that exit before Show prepares the new content. Narration
still closes Talking Head when speech ends. Scrollbar placement/dragging,
scrolling speed, text clipping, sentence
transitions, and cancellation/reuse need visual in-game verification.

Missing text produces no new Talking Head presentation or speech. In Multiple Voices mode, NPC resolution
failure uses the player's configured voice and `"player"` Talking Head model/name;
there is no generic default voice. If player resolution also fails, a red error
is shown and no new narration starts. The inspection model is cleared before
each NPC load to prevent reuse of the previous NPC's FileDataID. An asynchronous
load returning `model-unavailable` immediately takes the player fallback;
there is no model-loading retry timer or fallback loop. Normal NPC narration,
item/no-NPC quests and failed player resolution require
in-game verification.

For voice assignment verification in-game, open Options and switch between
Single Voice and Multiple Voices. Confirm the selected radio, disabled dropdowns
and steppers, retained selections, and scroll layout after reopening and `/reload`.
In Single Voice, try a mapped NPC, an unmapped NPC with a usable model, an item
quest without an NPC, and Quest Log narration. Check portrait/name independently
of voice with Split Text, including automatic narration with its
configured delay. In Male & Female, assign distinct voices and compare NPC
dialogue with Quest Log, readable items and quests without a gendered NPC.
Switch back to One Voice and confirm the shared selection was retained.
Clear the required voice and confirm a graceful error without speech.
Changing mode during playback should leave that session running.

### Narration diagnostics

Initial speech submission starts a 30-second playback-start timer. The first
owned playback bookmark cancels it. Session termination (including STOP,
replacement, failure, and completion) also cancels it. The callback checks session
ownership and active state before stopping an unconfirmed session through the
existing STOP path and printing:

`TTS playback did not start within 30 seconds. Please try again. If the problem persists, check your TTS engine.`

This does not inspect an engine, process, or file, delay submission, retry speech,
or limit playback duration after its first owned bookmark. Missing progress later
in playback is outside this timeout's scope. Native timer, bookmark, cancellation,
and Talking Head behavior still require in-game verification for both clients.

Normal narration is silent in chat. Failed reads, caught button errors, native
`SpeakText` errors, owned playback failures, and session-end callback errors use
`OutLoud:Error(...)` to print a red `[Out Loud]` message. Stopping or finishing
narration normally does not print an error. Unidentified playback failures do
not produce an error message because they may belong to unrelated TTS.

Debug logging defaults to disabled at each login or `/reload`. Use the native
slash command handler:

```text
/outloud debug on
/outloud debug off
/outloud debug
```

The first two commands enable/disable debug and print a short confirmation; the
last reports the current state without changing it. Unknown arguments show only
`/outloud debug [on|off]` usage. `Core/Namespace.lua` registers the required
`SLASH_OUTLOUD1 = "/outloud"` alias and `SlashCmdList.OUTLOUD` handler through
`RegisterSlashCommands()`, called first in the addon's ADDON_LOADED initialization.
The commands use the existing `OutLoud:Debug(...)` flag and add no SavedVariables.
Status/usage replies and normal red error reporting remain visible when debug is off.

Enabled diagnostics include voice resolution, submission, bookmarks, and session
state. Enable debug before reproducing an issue to populate the diagnostic event
buffer; reports can still show controller state independently of recorded events.
Standalone checks validate command parsing, gating, initialization and recorder
bounds. Actual chat slash dispatch and client reload behavior require in-game
verification and have not been exercised by these checks.

### Blizzard source reference and verification limits

Implementation was checked against the exported `forever` branch at commit
`15666a6e67938a1ab5caf041406464251db111ca`, labelled **1.60.1 (70245)**:

- [Vanilla QuestFrame.xml](https://github.com/Gethe/wow-ui-source/blob/15666a6e67938a1ab5caf041406464251db111ca/Interface/AddOns/Blizzard_UIPanels_Game/Vanilla/QuestFrame.xml)
  declares the four panels, native button template, and action-button anchors.
- [QuestFrame handlers in the export](https://github.com/Gethe/wow-ui-source/blob/15666a6e67938a1ab5caf041406464251db111ca/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/QuestFrame.lua)
  show the event/panel transitions and `GetProgressText()` source.
- [Vanilla QuestInfo.lua](https://github.com/Gethe/wow-ui-source/blob/15666a6e67938a1ab5caf041406464251db111ca/Interface/AddOns/Blizzard_UIPanels_Game/Vanilla/QuestInfo.lua)
  uses `GetQuestText()` for live dialogue and `GetRewardText()` for rewards.
- [SimpleModel API export](https://github.com/Gethe/wow-ui-source/blob/15666a6e67938a1ab5caf041406464251db111ca/Interface/AddOns/Blizzard_APIDocumentationGenerated/SimpleModelAPIDocumentation.lua)
  includes `ClearModel()` and `GetModelFileID()`.

The user subsequently verified all three text sources directly in WoW: Forever:
`GetQuestText()` returned the visible offer dialogue for Shadow Priest Sarvis;
`GetProgressText()` and `GetRewardText()` returned the visible progress and final
reward dialogue. The existing resolver was also verified for Junior Apothecary
Holland: model `959310`, family `UNDEAD`, `UnitSex = 2`, configured voice `1`.
These user-reported checks establish the API choices, not the full integration.

The source export remains the reference for frame names and hooks. The current
snapshot-based lifecycle has subsequently been manually tested successfully by
the user in WoW: Forever. This is user-reported runtime evidence, not agent-run
client testing. It does not establish every panel/template layout, immediate model
readiness, NPC appearance, voice combination or native cancellation edge case.

### In-game QuestFrame checklist

Select Multiple Voices and configure the NPC's family/gender voice first, then:

1. Open an NPC quest greeting/list: button hidden.
2. Select a quest offer/detail: button visible without overlapping native controls.
3. Click Out Loud: current offer dialogue uses the configured NPC voice and
   sentence streaming. Talking Head shows the NPC portrait/name and current sentence
   from `GetQuestText()`, with loading on before submission. Click again to
   check presentation update and narration restart.
4. Return to an incomplete/in-progress quest with dialogue: button visible;
   clicking displays and narrates the exact `GetProgressText()` result.
5. Turn in a completed quest: button visible for concrete progress/turn-in text.
6. Advance to completion/reward: button visible; clicking displays and narrates
   the exact `GetRewardText()` result.
7. Close QuestFrame: button disappears.
8. Return to greeting/list: button hidden again.

Repeat the three dialogue-page click checks with Split Text. Talking Head should
display the current sentence using the configured voice and speaker. It closes
and clears its spinner after the final streamed sentence finishes.
Click again during narration to check that restarting keeps the new presentation
visible. Closing Talking Head stops narration; calling `OutLoud.TTS:Stop()` also
closes the presentation. With an unset NPC voice or an unavailable/unmapped model,
clicking should use the configured player voice and player portrait/name for the
same dialogue. Check an item quest with no `questnpc` as well. If player resolution
also fails, no new presentation or speech should start and a red error should
explain the failure.

For the quest-title presentation change, repeat Detail, Progress, and Reward with
Single Voice and confirm the player model plus current quest title for manual and
automatic narration. Check Quest Log in both assignment modes. With Split Text,
verify the title through loading, sentence transitions, and completion; switch quest
selection during playback and confirm it stays captured. Check long titles for
clipping and missing titles for the generic `"Quest"` fallback. These remain
targeted visual checks beyond the user's general successful lifecycle report.

### Inspect the current quest NPC

With a quest dialog open, run this Lua command in Toolbox Console. It uses a
separate model and prints once after a short loading delay. If the reason is
`model-unavailable`, rerun after the model loads. The delay belongs only to this
inspection command, not the speech controller.

```lua
local model = CreateFrame("PlayerModel")
model:SetUnit("questnpc")
C_Timer.After(0.5, function()
    local voice, info = OutLoud.VoiceSelection:Resolve("questnpc", model)
    print("NPC:", tostring(info.name), "ModelFileID:", tostring(info.modelFileID),
        "Family:", tostring(info.family), "UnitSex:", tostring(info.sex),
        "Gender:", info.gender or "UNKNOWN", "Voice:", tostring(voice),
        "Reason:", info.reason or "resolved")
end)
```

### Test speech directly

Run one Toolbox Console line at a time, replacing `voiceID` with your supplied
numeric WoW TTS voice ID:

```lua
OutLoud.TTS:SpeakStreaming("First sentence. Second sentence. Third sentence.", voiceID)
OutLoud.TTS:Speak("First sentence. Second sentence. Third sentence.", voiceID)
OutLoud.TTS:Stop()
```
