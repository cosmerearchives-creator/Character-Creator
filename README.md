# Character Creator

An offline fantasy character creator for portrait Android phones. No combat or world simulation.

## Phase 1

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
- See content/srd.json for the version 1 manifest. Each pack has a positive integer version, name, id, requires (pack IDs), stages and entries. Stages have id and name. Entries also require kind. IDs must be unique across both lists in a pack. Empty stages allow add-on packs. The 2014 manifest defines stage order only. No SRD game text or mechanics are bundled yet.
- core/storage.gd writes one JSON file per character under user://profiles/characters using a checked temporary file before replacement. Example draft follows. Keep IDs stable across edits. Missing rulesets do not delete drafts. App updates must preserve the application ID and signing key. Uninstalling can remove local data.

```json
{"schema":1,"id":"hero_1","name":"Aster","ruleset":"srd.2014","choices":{"level":1}}
```

## Remaining work

2. Implement the SRD rules module, attribution, entry schemas, prerequisites, choice previews, live statistics and calculation tests. Keep mechanics outside UI scripts.
3. Add the character sheet, library editing, import, export and printing.
4. Build the pack editor, reference validation and migrations.
5. Add modular 3D preview and appearance options.
6. Test on Android hardware, automate signed APK builds and implement optional GitHub release checks.

Current screens show installed packs, local records and status. Creation, editing and update downloads are unavailable in this foundation build.
