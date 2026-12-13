# Restructuring Plan & Handoff

Goal: cleaner file structure — one responsibility per file, UI concerns separated
from business logic. Keep this file updated as work progresses; it doubles as
context handoff if a session runs out of room.

## Current state (in progress)

### Done
- [x] Split `dt-discography/PracticeJam/PracticeJam.swift` (was a 269-line grab bag)
  into focused files:
  - `JamNote.swift` — `JamNote` model (pitch + time)
  - `PracticeReply.swift` — `PracticeReply` enum (phrase generation logic)
  - `JamAudio.swift` — `JamAudio` class (AVAudioEngine wrapper)
  - `PracticeJam.swift` — now contains ONLY the `PracticeJam` coordinator class
    (private duplicate definitions of the three above were deleted)
- [x] Registered all new files in `dt-discography.xcodeproj/project.pbxproj`
  (build files, file references, PracticeJam group children, Sources phase)
- [x] WelcomeView already delegates to `PracticeJam` (UI vs. logic split is good there)
- [x] Verified the split: `swiftc -typecheck` passes on all PracticeJam files
  except line 24 of `JamAudio.swift` (`AVAudioSession` is iOS-only, unavailable
  in the macOS SDK — expected, not a bug). Whole-app `swiftc -parse` passes
  with 0 errors.

### Tooling constraint (important for handoff)
- **This machine has Command Line Tools only — no Xcode.app.** So `xcodebuild`
  does NOT work here; a full iOS build must happen on a machine with Xcode
  (or verify syntax here with `swiftc -parse`/`-typecheck`).

### Next steps (in order)
1. ~~Build to verify~~ — split verified as far as possible locally (see above);
   final build verification happens in Xcode.
2. ~~Fix Discography retry~~ — done.
3. ~~Externalize Discogs credentials~~ — done: `Secrets.xcconfig` (gitignored),
   included by `Config.xcconfig`, surfaced through `Info.plist` to
   `DTConfiguration.discogsParameters`. **Still open (manual):** rotate the
   key/secret on discogs.com; the old values remain in git history.
4. Core Data fixes in `Persistence.swift`:
   - add `label` attribute to ReleaseEntity (offline releases lose label)
   - make `saveArtist` an upsert (currently insert-only, uniqueness-constraint error)
   - remove debug `print($0)` in `fetchReleaseDetails`; replace `fatalError` on
     store load with graceful error propagation
5. UI hygiene: extract the shared `switch loadStatus` view wrapper (TODOs in
   ArtistView/DiscographyView already call for it); fix rating-nil display in
   `ReleaseDetailsViewModel` (`Int(ceil(average ?? 0))` → nil when unrated).
6. Rename `Extensions/FoundationExtesnsions.swift` typo file; fix typos
   ("ocurred", "Relese", "Artisti").

## Conventions & handoff notes

- **Xcode project uses classic groups, NOT fileSystemSynchronized.** Every new
  Swift file must be manually registered in `project.pbxproj` in 4 places:
  1. `PBXBuildFile` section (entry `X /* Name.swift in Sources */ = {isa = PBXBuildFile; fileRef = Y /* Name.swift */; };`)
  2. `PBXFileReference` section (entry `Y /* Name.swift */ = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = Name.swift; sourceTree = "<group>"; };`)
  3. the feature group's `children` list (PracticeJam group = `A1D150000000000000000005`)
  4. the app target's `Sources` build phase
- **UUID prefixes in use:** `78F86...` (original), `A1D1500000000000000000xx`
  (WelcomeView/PracticeJam files), `B1D1500000000000000000xx` (new split files:
  B1D1...01/02/03 = file refs, B1D1...04/05/06 = build files). Verify prefix
  collisions with `grep -c` before choosing new ones.
- PracticeJam feature files are untracked in git — consider a checkpoint commit
  after the build passes.
- `PracticeJam` is `@Observable` + `@MainActor`; jam state (phase/round/recordings)
  lives there; `JamAudio` owns the engine; `PracticeReply` is pure logic.
- Architecture: MVVM; DI with swift-dependencies (no TCA). Each service
  protocol has its `DependencyKey` at the bottom of its own file
  (`networkClient`, `persistenceController`, `jamAudio`). Consumers use
  `@Dependency`; tests override with `withDependencies`.
- Tests: `dt-discographyTests` (ViewModel tests + Mocks.swift), `dt-discographyUITests`
  (includes `testWelcomeJam` using a11y identifiers jamKey*, startJam, demoJam,
  replayJam, stopJam).