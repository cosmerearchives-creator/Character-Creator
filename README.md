# Character Creator

An offline fantasy character creator for portrait Android phones. No combat or world simulation.

## Android alpha 7

Use Story for a name, alignment, optional motives and multiline backstory. Review offers Hero, Skills, Details and Story tabs. Edit any category or randomize one category. Finish & save is available once all required choices validate. Save still accepts incomplete drafts. Appearance remains a text placeholder.

The library supports search, draft and complete filters, editing, duplication, deletion with confirmation and randomized starter builds. Manage exports JSON or an offline HTML print sheet. Open HTML in a browser to print. Clipboard copy and paste are alternatives when the Android file picker cannot access a directory. Test these paths and keyboard behavior on physical devices.

core/heroes.gd creates, validates and restores schema 1 records with ruleset, version, id, status, modified timestamp and choices. Imports use new IDs. ui/profile.gd and ui/library.gd share the same sheet and printable data. Unsupported revisions remain on disk. Offline generation uses curated text and rules, without a network service.

## Android alpha 6

Scores, Skills, Traits, Spells and Gear share ui/choices.gd. Select an attribute and use minus or plus to swap with the next lower or higher standard array value. Randomize shuffles only ability scores. Reset restores the original array. Cards show base scores and the sidebar shows totals.

Green skills come from the background and do not consume class picks. Red entries can be removed after switching classes or changing spell eligibility. Wizard cantrips and prepared spells have separate limits. Gear cards change the displayed attack, damage and armor values. Icons and descriptions use the bundled SRD pack, stat_icons.svg and choices.svg. The character illustrations remain static for equipment changes.

## Getting started

Start with Create Character. Tap a choice to apply it, press Next to advance through Race, Origin and Class, and tap the stats panel for details. Save draft writes the active character. Open drafts or start fresh in Character Library. Save first to retain changes.

New characters start at level 1. Existing level 2 and 3 drafts retain their level. The 2014 starter supports human or hill dwarf, two backgrounds, fighter and wizard, fixed average HP, standard array swaps, class skills, preset gear and prepared spells from a fixed book. Appearance is text only. No persistent effects from active spells are assumed.

On Race, switch portraits to compare the options. Green numbers show racial bonuses included in each score. Tap a trait for details and press Next to advance. Other steps tint raised totals green and lowered totals red. Appearance is the last choice before review. Race, Background and Class keep the cards mounted while the selected traits update. Collections with more than two entries show page controls. The bundled backgrounds use the two painted scenes in ui/origins.png.

## Layout and scope

Character Creator is a profile builder. Treat abilities, feats and similar choices as descriptive tags. They can change the sheet text and relevant displayed values. Icons and selection cards can have individual artwork. No in-world graphics, casting animations, combat logic or executable powers are needed.

The portrait creator uses ui/frame.gd for the fixed stage list, central preview, stats and navigation. Choices scroll separately. Review and expanded statistics use the full reading area. The original generated 2D illustration atlas in ui/heroes.png has human and dwarf rows, fighter and wizard columns. This is placeholder art, independent of gear and ability choices.

## Setup

Open project.godot in Godot 4.5.1 with its Android templates, JDK 17 and Android SDK 35 configured. The single-column menu supports scrolling, display cutouts and Android Back. The editor preview uses 400 × 720 logical units. Only Android is configured for export.

Run from the project root with Godot on PATH. Create the build directory first.

```
godot --headless --import
godot --headless --script tests/run.gd
godot --headless --export-debug Android build/CharacterCreator.apk
```

The tests use temporary user data and exercise file replacement, path validation, catalog loading, pack dependencies, navigation and portrait layouts. Test touch, system bars and Back on a physical phone before distribution. The APK uses a local debug key. Keep release credentials outside Git.

## Data boundaries

- core/catalog.gd loads bundled content/*.json first, then user://profiles/packs/*.json. Built-ins win collisions. Pack IDs use dot-separated alphanumeric or underscore segments. Dependencies must load first. Cycles and missing dependencies appear in Content Editor.
- See content/srd.json for the version 1 manifest. Each pack has a positive integer version, name, id, requires (pack IDs), stages and entries. Stages have id and name. Entries also require kind. IDs must be unique across both lists in a pack. Empty stages allow add-on packs. The 2014 pack declares attributes, skill mappings and typed entries. core/five.gd calculates the derived statistics and validates draft compatibility. ui/creator.gd manages the active session. Spellbook order determines unlocks.
- core/storage.gd writes one JSON file per character under user://profiles/characters using a checked temporary file before replacement. Abbreviated example follows. For import use a full exported record. Keep IDs stable across edits. Missing rulesets do not delete drafts. App updates must preserve the application ID and signing key. Uninstalling can remove local data.

```json
{"schema":1,"id":"hero_1","name":"Aster","ruleset":"srd.2014","choices":{"level":1}}
```

## Remaining work

2. Expand classes, levels, spell descriptions, choices, previews and content validation.
3. Verify native Android storage, IME and print workflows on hardware.
4. Build the pack editor, reference validation and migrations.
5. Add modular 3D preview and appearance options.
6. Test on Android hardware, automate signed APK builds and implement optional GitHub release checks.

Includes material adapted from the System Reference Document 5.1 by Wizards of the Coast LLC, https://media.wizards.com/2023/downloads/dnd/SRD_CC_v5.1.pdf under CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ . Descriptions condensed and starter choices curated.
