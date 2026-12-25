# Character Creator

An offline fantasy character creator for portrait Android phones. No combat or world simulation.

## Android alpha 13

core/updater.gd reads the GitHub release list when the app opens, prereleases included. It can be turned off under Check for Updates. A newer version adds a button to Home. Downloads start on request, are checked against the SHA-256 digest from GitHub and are then passed to the Android installer, which asks for approval. No character data is sent.

A release is offered only when its tag looks like v0.12.0-alpha.13, the number is higher than the installed config/version and it has one APK. Keep the package ID and signing certificate, and raise version/code each time. Everything else in the app works offline.

## Android alpha 9

Adds levels 1 to 20, illustrated race, background and class cards, three paths per class, feats, level-based class choices and character tags. See Local progression preview and Paths, feats and class choices below. Path cards use icons.

## Android alpha 8

Use Body style on the portrait for practical or fantasy male and female builds. Appearance > Layers holds fitted garments. Use − and + above the stats to adjust level, or Review > Level for progression details. Outfit offers class-compatible clothing and armor and a toggle for the signature class weapon. Colors adjusts hair and cloth. Head includes skin tone. Visual choices never grant equipment bonuses. The nine races use standard, broad, stocky or small proportions. The twelve classes use one signature weapon each, independent of gear and subclass.

The four generated outfit atlases contain 16 fitted costume illustrations including limbs. ui/sets.gd defines crop bounds, neck and grip anchors, class limits and race scaling. ui/avatar.gd combines them with heads, dyes and a separate weapon layer. Fit and suit IDs are optional under choices.look. Missing choices use defaults. The original Leather and Phoenix Plate overlays remain available for compatible fits. Class accessories, individual equipment layers and bespoke silhouettes for each nonhuman race are future work.

## Android alpha 7

Use Story for a name, alignment, optional motives and multiline backstory. Review offers Hero, Skills, Details and Story tabs. Edit any category or randomize one category. Finish & save is available once all required choices validate. Save still accepts incomplete drafts. Appearance remains a text placeholder.

The library supports search, draft and complete filters, editing, duplication, deletion with confirmation and randomized starter builds. Manage exports JSON or an offline HTML print sheet. Open HTML in a browser to print. Clipboard copy and paste are alternatives when the Android file picker cannot access a directory. Test these paths and keyboard behavior on physical devices.

core/heroes.gd creates, validates and restores schema 1 records with ruleset, version, id, status, modified timestamp and choices. Imports use new IDs. ui/profile.gd and ui/library.gd share the same sheet and printable data. Unsupported revisions remain on disk. Offline generation uses curated text and rules, without a network service.

## Android alpha 6

Scores, Skills, Traits, Spells and Gear share ui/choices.gd. Select an attribute and use minus or plus to swap with the next lower or higher standard array value. Randomize shuffles only ability scores. Reset restores the original array. Cards show base scores and the sidebar shows totals.

Green skills come from the background and do not consume class picks. Red entries can be removed after switching classes or changing spell eligibility. Wizard cantrips and prepared spells have separate limits. Gear cards change the displayed attack, damage and armor values. Icons and descriptions use the bundled SRD pack, stat_icons.svg and choices.svg. The character illustrations remain static for equipment changes.

## Getting started

Start with Create Character. Tap a choice to apply it, press Next to advance through Race, Origin and Class, and tap the stats panel for details. Save draft writes the active character. Open drafts or start fresh in Character Library. Save first to retain changes.

New characters start at level 1. Existing level 2 and 3 drafts retain their level. The 2014 starter supports nine race options, six backgrounds, twelve classes, fixed average HP, standard array swaps, class skills, preset gear and prepared spells from a fixed book. Appearance includes layered portraits. No persistent effects from active spells are assumed.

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

## Local modular appearance preview

Appearance saves optional visual IDs and colors in choices.look. Older characters use defaults. The creator, Review and library share ui/avatar.gd, which mounts the generated parts.png artwork on a static torso and neck rig. The dye shader recolors skin, hair and fabric. Heads include hairstyles. Game scale previews the same character at 128 and 72 logical pixels. Separate limbs, animation and gameplay remain outside this prototype.

### Movement study

Appearance > Game scale uses walker.gd to assemble front-facing atlas polygons at the shoulder, elbow, hip and knee. The two sizes share saved head, outfit and dyes. Armored limbs are shared placeholders across suits. Walk, Sword and Shield are temporary preview controls. Walk cycles in place. The large portrait stays static. Directional views, separate hairstyles, tailored limb art and world movement remain future work.

## Roster preview

The 2014 SRD starter pack includes 9 race options, 12 classes, 6 origins (Acolyte and five custom backgrounds), 25 loadouts and 52 spell tags. Page arrows in the heading browse two cards at a time. Added entries use placeholder emblems. Saved IDs and pack revision 2 remain compatible.

Class entries can specify skill_count, casting, cantrip_count, slots by level and known spell limits. Spell classes restrict availability. Gear owner determines compatibility. Racial skills and origin skills are granted before class picks. Changes to previous choices can flag invalid picks in red. The test suite exercises each race and class at levels 1–3.

This is a curated starter set. Ancestry, languages, flexible bonuses, subclass paths and some training use presets. Most features are descriptive tags. Overlapping grants are deduplicated without replacement picks. Further work includes dedicated portraits, flexible picks, feature choices, full spell lists and progression beyond level three. Source and license are in Settings.

## Shared humanoid fit study

Appearance > Layers supersedes the motion study. One static feminine template and a removable ranger tunic use a shared neck origin. The generated standard.png atlas also holds ear and horn sprites. STANDARD_FEATURES in ui/avatar.gd maps humans, high elves, half-elves and tieflings to the fit. Suit IDs base and ranger reuse the existing look record. Incompatible races show a fallback without rewriting the saved suit. Skin and cloth dyes use color thresholds. These visuals do not change inventory or stats. Other body shapes, class weapons and subclass accessories remain future work.

Phoenix Plate is a Paladin cosmetic on the shared feminine fit. CLASS_FITS filters layer options. Incompatible classes use the base layer without erasing the saved preference. Leather retains the ranger save ID. Cloth dye includes the phoenix feathers and gems. Existing Outfit presets are independent of this layer test.

## Four standard body fits

Appearance > Layers uses choices.look.fit. The generated bodies.png atlas supplies practical_m, practical_f, fantasy_m and fantasy_f. FITS defines the atlas crop and body anchors. GARMENT_FIT maps Leather to practical_f and Phoenix Plate to fantasy_f, including on older records without fit. CLASS_FITS still applies. Changing fit removes the active garment. Male fits currently have base clothing only. Head selection remains independent. The standard.png atlas supplies the tunic and racial accessories.

## Local progression preview

Race, background and class cards use generated portrait atlases with zero-based portrait indices. Review > Level supports levels 1–20. Class data stores one progression array per level, improvement thresholds, slot rows and applicable known spell and cantrip counts. The optional choices.increases list records ability IDs in selection order. Each improvement grants two points. Only valid points within the current budget apply. Lowering the level preserves inactive picks and flags incompatible spells for review. Reset clears all picks. The library, JSON and print sheet use the same results.

The 2014 progression tables and spell tags adapt https://github.com/5e-bits/5e-database/tree/main/src/2014/en under the included 5e-database-LICENSE.md and SRD attribution in Settings. Each class follows one preset subclass. Features are descriptive tags unless explicitly calculated. Wizard books are curated. Multiclassing remains future work.

## Paths, feats and class choices

Traits has four tabs. Path selects from all 40 subclasses across the 12 classes in the 2014 Player’s Handbook and can be set before it unlocks. Choices lists the active groups, such as fighting styles, expertise, metamagic, pact boons, invocations and Hunter techniques. Feats replaces one ability score improvement with a feat. Review > Level links to each tab and shows what is still open.

The 2014 SRD contains one subclass per class and the Grappler feat. Entries marked SRD follow it in condensed form. The 28 additional PHB 2014 entries use original summaries and level-based feature tags. They extend beyond SRD coverage. Review before public distribution. The 24 original paths remain readable in older saves but are hidden from new selections. The 15 original feats remain available. Portraits use sheet and portrait (zero-based row-major slot) in ui/paths_0 through paths_3. Sheets 0–2 use 4×3 grids and sheet 3 uses 2×2.

Data lives in content/srd.json. Kinds subclass, feat and option hold entries. The choices list defines each group with its class, optional path, counts by level and options. The source values trained and untrained build a group from skills. Entries can use requires (level, cantrip, pact, casting or a minimum score) and effects (hp per level, speed, initiative, passive, capacity, base_ac or an ability).

Records keep schema 1 and pack revision 2. Optional fields are choices.subclass, choices.feats (keyed by the improvement level replaced) and choices.picks (lists by group). Picks above the current level or with unmet requirements are stored but inactive. A path from another class falls back to the SRD path. Older records use the SRD path and stay complete until a class choice is made. Each saved record also has a derived tags list of stable IDs, such as path.champion or metamagic.twinned_spell, for other programs. The app never reads it back.

Extra cantrips, Magical Secrets, Mystic Arcanum, Spell Mastery and Pact of the Tome spells are tags without a picker.

Tests run in full by default. Pass part names after -- to run independent parts in separate processes, for example `--script tests/run.gd -- core builds`. PARTS in tests/run.gd lists them.

## RTS Unit Builder

Choose RTS Unit Builder or Unit Library on Home. The first six steps use the character rules. Attack replaces Spells when the class has spell slots. Use the arrows to edit earlier tiers. The level buttons preview the last selected attack at or below that level. Finish & save requires level 20, all unlocked attack tiers and the existing character checks. Noncasters skip Attack and can finish with an empty progression until martial design is decided.

Unit Library uses user://profiles/units/characters, separate from user://profiles/characters. Unit exports carry mode "rts". The editable choices.attacks map uses class IDs, then string unlock levels, then attack IDs. Inactive class plans and later tiers survive edits. Import validates the choices and regenerates the derived fields.

For RTS integration, read progression in ascending level order. Each row has level, tier and attack. Replace the single active attack at each milestone. primary_attack is the current ID or an empty string. The first level of each spell tier comes from class slot tables. This includes level 2 starts for Paladin and Ranger. Subclass-only spell tags do not create new slot tables. The unit_attacks catalog in content/srd.json lists allowed spell IDs and additional unit_only tags marked * in the picker. No combat effects are simulated.

Run the Godot test script with -- units for attack progression, save isolation, level gates and JSON checks.
