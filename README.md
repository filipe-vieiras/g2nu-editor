# G2Nu Editor

**English** · [Português (Brasil)](README.pt-BR.md)

A native macOS editor (SwiftUI + CoreMIDI) for the **Zoom G2Nu / G2.1Nu** guitar multi-effects pedal,
replacing Edit&Share 5.1 (a 32-bit app from 2016 that no longer runs on current macOS).

The pedal is *class compliant*: just plug in the USB cable, no driver needed.

> **Independent, unofficial project.** It is not affiliated with, endorsed or approved by Zoom Corporation.
> Zoom, G2Nu and G2.1Nu are trademarks of Zoom Corporation; pedal and effect model names appear only to
> indicate compatibility. The protocol was reverse-engineered for interoperability.
> The app writes to the pedal's memory: use it at your own risk (it backs up automatically before every write).

![G2Nu Editor main window, with the patch list and the effect chain drawn as stompboxes](docs/images/editor-en.png)

## Features

- Detects the pedal (including when the cable is reconnected) and shows the firmware and current patch.
- Lists the 100 user patches (A0–J9) with names and search; clicking one switches the patch on the pedal.
- Real-time editing: on/off for each module, effect type and every knob
  (COMP, EFX, ZNR, DRIVE, EQ, CAB, MOD, DELAY, REV), patch level, name and expression pedal.
- Two-way sync: turning a knob on the pedal itself updates the screen.
- **Store…** saves the patch to a slot (with confirmation); **Revert** discards your changes.
- **File** menu: Open Patch… (⌘O), Export Current Patch… (⌘E) and Export Backup of All 100 Patches… (⇧⌘E), as JSON.
- **Automatic backups** in `~/Library/Application Support/G2Nu Editor/Backups`: `originais.json`
  (the first read of your pedal, never overwritten), `automaticos/` (on every connection and before/after each
  store or restore, only when something changed; keeps the 60 most recent) and `fabrica.json` (factory patches).
- **Restore Patches from Backup…**: compares a backup with the pedal, marks the patches that differ and writes back
  the ones you choose, verifying each one.
- **Restore Factory Settings…**: a wizard that backs up your patches, guides you through the pedal's ALL INITIALIZE,
  captures the factory patches in `fabrica.json` and then lets you restore individual patches without erasing the others.
- **Help** (⌘?) written from the pedal's manual (the official manual is on Zoom's website): getting started, concepts,
  editing, storing, expression pedal, every effect, features that live only on the pedal, and troubleshooting.
- For beginners: a welcome screen on first launch (Help › Getting Started), a tips banner in the editor
  (Help › Show Tips), a description of each effect on its card, an ⓘ button explaining each knob, and hover tooltips.
- **Song Pedal** (⇧⌘M): paste a YouTube video link and the band name. The video plays in the official YouTube
  player inside the app, which listens for 45 s through the Mac's audio (Core Audio process tap, macOS 14.2+) and
  measures tempo (BPM), brightness, EQ balance, saturation, ambience and stereo width. `LocalToneDesigner` combines
  that with the band's style (a built-in table of hundreds of artists → 16 styles, each with a base tone) and builds a
  patch for all 9 modules. It also draws a pedal using colors from the video thumbnail and a font, finish and artwork
  that match the style — no logos. Everything runs locally: no API, no cost. Pedals live in the **Song Pedals** area
  below the effect chain, each with 3 knobs of its own; the footswitch loads the tone on the pedal (without storing it)
  and **Store…** on the card picks the name and the A0–J9 patch that will receive it (with an automatic backup first).

![Song Pedals area, with pedals generated from music videos](docs/images/song-pedals-en.png)

- **English and Portuguese (Brazil)**: the app follows your macOS language; to switch, use
  **G2Nu Editor › Settings…** (⌘,).

Nothing is written to the pedal's memory until you click **Store…**.

## Download and install

1. Download `G2Nu-Editor.zip` from the [Releases](https://github.com/filipe-vieiras/g2nu-editor/releases/latest) page and open it.
2. Drag **G2Nu Editor** to your **Applications** folder.
3. The first time, macOS warns that the developer cannot be verified, because the app is not signed with a paid
   Apple developer account. Click **Done**, open **System Settings › Privacy & Security**, scroll to the message
   about G2Nu Editor and click **Open Anyway**.
4. Connect the pedal over USB and open the app.

Requires macOS 14 or later (Song Pedal listening needs macOS 14.2+) on an Apple Silicon Mac.

## Build from source

Only the Command Line Tools are needed (no Xcode):

```bash
./Tools/build_app.sh
```

```bash
open "build/G2Nu Editor.app"
```

Protocol self-test, using real dumps captured from the pedal:

```bash
swift run G2NuSelfTest
```

## Project layout

| Path | Contents |
|---|---|
| `Sources/G2NuKit/Protocol.swift` | SysEx messages and parser |
| `Sources/G2NuKit/Patch.swift` | Patch bit layout, 7-bit packing, CRC |
| `Sources/G2NuKit/MIDIConnection.swift` | CoreMIDI: connection, sending, SysEx reassembly |
| `Sources/G2NuKit/PatchFile.swift` | JSON backup format and comparison with the pedal |
| `Sources/G2NuKit/Catalog.generated.swift` | 83 effect types and their parameters (generated) |
| `Sources/G2NuKit/ToneAnalyzer.swift` | Audio analysis (BPM, spectral centroid, flatness, bands, decay, stereo) |
| `Sources/G2NuKit/LocalToneDesigner.swift` | Styles, band table and the rules that build the tone and the artwork |
| `Sources/G2NuKit/ToneDesign.swift` | Tone/pedal format and conversion to a patch |
| `Sources/G2NuKit/Localization/` | Languages: `L("Portuguese text")` and the English tables (`en+*.swift`) |
| `Sources/G2NuEditor/` | SwiftUI app (`YouTube`, `SystemAudioTap`, `SongPedal*`: Song Pedal; `HelpView`, `Onboarding` and `EffectInfo`: help texts; `BackupStore` and `RestoreViews`: backups and restore) |
| `Resources/` | App icon (`AppIcon-1024.png` → `Tools/make_icns.sh` → `AppIcon.icns`), made from a photo of the pedal, without logos; `Localization/` with the translated Info.plist texts |
| `Tools/gen_catalog.py` | Generates the catalog from Edit&Share's `.zrc` files (you need it installed; it is not part of this repository) |

## Protocol (reverse-engineered)

Worked out by testing the pedal (firmware 1.10) and reading symbols from the Edit&Share binary.
Header: `F0 52 00 4C … F7` (Zoom = `52`, G2Nu model = `4C`).

| Send | Reply | Purpose |
|---|---|---|
| `50` / `51` | — | enter/leave edit mode (in edit mode the pedal reports changes) |
| `33` | `B0 00 01`, `B0 20 00`, `C0 nn` | current patch |
| `29` | `28` + 47 bytes | read the edit buffer |
| `28` + 47 bytes | — | write the edit buffer |
| `31 mm pp vl vh` | same (sent by the pedal) | change parameter `pp` of module `mm`, 14-bit value |
| `09 00 00 nn` | `08 00 00 nn 29 00` + 47 bytes + 5 CRC bytes | read patch `nn` without switching to it |
| `07` | `06 64 00 29 00` | 100 patches × 41 bytes |
| `08 00 00 nn 29 00` + 47 bytes + 5 CRC bytes | `00 00` | store the patch in slot `nn` (tested on the device) |

- **7-bit packing**: every 7 bytes get a prefix byte with their high bits; bit `6-j` goes to byte `j`.
- **CRC**: `~crc32(41 bytes)`, in 5 groups of 7 bits, LSB first.
- **Patch (41 bytes)**: fields in sequence, LSB first, in `[module][param]` order, with the widths from the
  `bit_tbl_G2` table (see `PatchLayout`). The name takes bytes 32–39.
- **Modules** (address `mm` of `0x31`): 1 COMP, 2 EFX, 3 ZNR, 4 DRIVE, 5 EQ, 6 CAB, 7 MOD,
  8 DELAY, 9 REV. Param 0 = on/off, 1 = type, 2+ = knobs. Patch level = `0A 02`.
  Changing the type makes the pedal reset that module's knobs.
- The expression pedal (bits 213–241) has no known `0x31` address; the app edits it by rewriting
  the whole edit buffer (`0x28`).
- Addresses `00 xx` and `0A 07` (tempo) are not part of the patch: they are probably global/rhythm settings.

## Known limitations

- The preset banks (00–99) cannot be read over USB: `09 00 bb nn` with `bb ≠ 0` or `nn ≥ 100` replies
  `F0 52 00 4C 00 0A F7` (error), and `B0 00 xx` does not change banks. That is why restoring factory settings
  uses the pedal's own ALL INITIALIZE.
- The `32 01 00 00 nn …` command (Edit&Share's store for other models) is ignored by the G2Nu;
  storing uses the `08` message. The app reads the slot back after storing and warns if it does not match.
- Tempo-synced Time/Rate values are shown as "♩ sync n" (the order of the note values has not been mapped).
- Expression pedal ranges for targets other than VOLUME use the parameter's raw units.
- Without Xcode, the tests run as an executable (`G2NuSelfTest`) and `@State` is replaced by `@LocalState`
  (the macOS 27 SDK requires the SwiftUI macro plugin, which ships only with Xcode).

## Translations

The source text is Brazilian Portuguese. UI strings go through `L("…")` and the English text lives in
`Sources/G2NuKit/Localization/en+*.swift` (the key is the Portuguese text). `G2NuSelfTest` checks that every
`L("…")` has a translation and that the `%@`/`%ld` placeholders match. To try English without changing your
system language: `G2NU_LANG=en "build/G2Nu Editor.app/Contents/MacOS/G2NuEditor"`.

## License

Code under the [MIT license](LICENSE). The manual, the Edit&Share software and the Zoom, G2Nu and G2.1Nu trademarks
belong to Zoom Corporation and are not part of this repository.
