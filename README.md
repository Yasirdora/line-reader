# Line Reader

A small Mac app that reads your text aloud in any voice installed on your Mac, with five feelings to choose from and a
way to hear the same line in several voices, one after another.

![The Line Reader window](docs/images/line-reader.png)

## What it does

- **Every installed voice in one list.** Favourites first, then groups by accent, with search across all languages.
- **Five feelings.** Neutral, Warm, Excited, Sad and Suspense set the speed, volume, pauses and pitch. You can also move the sliders yourself.
- **Compare.** Hear one text in all your favourite voices, or in all five feelings.
- **Long texts.** They are split at sentences, so nothing is cut off.
- **No silent swaps.** If your Mac refuses a voice, the app says so and does not play another one in its place.
- **Private.** No network access, no accounts, no dependencies.

## Example

Paste this line, choose a voice, and open **Compare › All Five Feelings**:

> Oh, there you are. Come in, come in, you must be freezing. I kept your dinner warm. And I saved you the last piece of cake.

| Feeling | Speed | Volume | Pause between sentences | Pitch |
|---|---|---|---|---|
| Neutral | 1.00× | 100 % | 0.35 s | 1.00 |
| Warm | 0.92× | 90 % | 0.45 s | 0.95 |
| Excited | 1.15× | 100 % | 0.15 s | 1.15 |
| Sad | 0.82× | 70 % | 0.80 s | 0.90 |
| Suspense | 0.78× | 55 % | 1.00 s | 0.95 |

There are no audio samples here on purpose: Apple's licence does not allow recordings of its system voices to be shared.

## Build it

You need macOS 26 or later, Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen).

```bash
brew install xcodegen
xcodegen
open LineReader.xcodeproj
```

Then press Run. To run the tests, press ⌘U. The tests that use the Siri voice need an American English Siri voice on the Mac.

More natural voices: **System Settings › Accessibility › Read & Speak**, then the ⓘ beside **System voice**. Line Reader lists
new voices the next time it opens.

## How it works

The window is SwiftUI. The speaking is done by one short script, [`speak.js`](LineReader/Resources/speak.js), which the app
runs with macOS's own `/usr/bin/osascript`. Your text reaches the script as data in a JSON file, never as code or on a
command line. The script writes an audio file; the app checks it is complete and in the right voice, then plays it.

## Limits

- The voices have no real emotion control. A feeling is only speed, volume, pauses and pitch.
- Some voices ignore pitch, the Siri voice among them. [The measurements](docs/PITCH.md) list the English ones.
- Apps cannot ask macOS for the Siri voice directly. On macOS 27.2 the script can; a later macOS may stop that. Every other voice is unaffected.
- It is not on the App Store and there is no ready-made download.

## Using the voices

The voices belong to Apple and are not part of this project. The macOS licence limits them to personal, non-commercial
use, so please keep recordings out of anything you publish or sell.

This project is not connected with Apple. Siri and macOS are trademarks of Apple Inc.

## Licence

The code is under the [MIT licence](LICENSE).
