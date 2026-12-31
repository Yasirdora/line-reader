# Line Reader

**Hear your words read aloud, in any voice on your Mac.**

![macOS 26 or later](https://img.shields.io/badge/macOS-26%2B-blue)
![Swift 6](https://img.shields.io/badge/Swift-6-orange)
[![MIT licence](https://img.shields.io/badge/licence-MIT-green)](LICENSE)

Line Reader is a small, native Mac app for trying out how a line sounds. Type or paste a text, choose a voice and a
feeling, and press Speak. You can also hear the same line in several voices, or with several feelings, one after another.

![The Line Reader window: voices on the left, the text and its delivery on the right](docs/images/line-reader.png)

## Contents

[Features](#features) · [Example](#example) · [Requirements](#requirements) · [Installation](#installation) ·
[How to use it](#how-to-use-it) · [How it works](#how-it-works) · [Known limits](#known-limits) ·
[Acknowledgements](#acknowledgements) · [Disclaimer](#disclaimer) · [Licence](#licence)

## Features

- **Every installed voice in one list**, with favourites, groups by accent, and search across all languages.
- **Five feelings**: Neutral, Warm, Excited, Sad and Suspense. Each sets the speed, volume, pauses and pitch, and you can fine-tune all four.
- **Compare** one text in all your favourite voices, or in all five feelings.
- **Long texts read whole.** They are split at sentences, so nothing is cut off.
- **No silent swaps.** If macOS refuses a voice, the app says so and never plays another one in its place.
- **Private by design.** No network access, no account, no tracking, no third-party code in the app.

## Example

Open **Sample Lines** and pick a quote. It fills in the text and sets the feeling that goes with it:

| Feeling | Quote | From |
|---|---|---|
| Neutral | "Read not to contradict and confute; nor to believe and take for granted; nor to find talk and discourse; but to weigh and consider. Some books are to be tasted, others to be swallowed, and some few to be chewed and digested." | Francis Bacon, *Of Studies* |
| Warm | "The only way to have a friend is to be one." | Ralph Waldo Emerson, *Friendship* |
| Excited | "If one advances confidently in the direction of his dreams, and endeavors to live the life which he has imagined, he will meet with a success unexpected in common hours." | Henry David Thoreau, *Walden* |
| Sad | "I hold it true, whate'er befall; I feel it, when I sorrow most; 'Tis better to have loved and lost than never to have loved at all." | Alfred Tennyson, *In Memoriam* |
| Suspense | "There is a tide in the affairs of men, which, taken at the flood, leads on to fortune; omitted, all the voyage of their life is bound in shallows and in miseries." | William Shakespeare, *Julius Caesar* |

Then pick **Compare › All Five Feelings** to hear one quote five times, each with a different delivery:

| Feeling | Speed | Volume | Pause between sentences | Pitch |
|---|---|---|---|---|
| Neutral | 1.00× | 100 % | 0.35 s | 1.00 |
| Warm | 0.92× | 90 % | 0.45 s | 0.95 |
| Excited | 1.15× | 100 % | 0.15 s | 1.15 |
| Sad | 0.82× | 70 % | 0.80 s | 0.90 |
| Suspense | 0.78× | 55 % | 1.00 s | 0.95 |

There are no audio samples here on purpose. See the [disclaimer](#disclaimer).

## Requirements

- macOS 26 or later
- Xcode 26 or later
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)

## Installation

There is no ready-made download. Build the app from source:

```bash
git clone https://github.com/Yasirdora/line-reader.git
cd line-reader
brew install xcodegen
xcodegen
open LineReader.xcodeproj
```

Press **Run** (⌘R) in Xcode. To run the tests, press ⌘U. Some of them need an American English Siri voice on the Mac.

## How to use it

| To do this | Do this |
|---|---|
| Read the text aloud | **Speak**, or ⌘Return |
| Stop | **Stop**, or Esc |
| Save the last reading as a WAV file | **Save Recording**, or ⌘S. Files go to `Music/Line Reader` |
| Keep a voice at the top | Click the star beside it |
| Get more natural voices | **System Settings › Accessibility › Read & Speak**, then ⓘ beside **System voice**. Reopen Line Reader afterwards |

## How it works

The window is written in SwiftUI. A short script, [`speak.js`](LineReader/Resources/speak.js), does the speaking with
Apple's AVFoundation; the app runs it with macOS's own `/usr/bin/osascript`.

1. The app splits the text into sentences and writes them to a temporary JSON file. The text is only ever data: it is never run as code or put on a command line.
2. The script reads that file and turns the text into an audio file.
3. The app checks that the audio is complete and in the voice you chose, and then plays it.

## Known limits

- System voices have no real emotion control. A feeling is only speed, volume, pauses and pitch.
- Some voices ignore pitch, the Siri voice among them. See [the measurements](docs/PITCH.md) for the English voices.
- macOS does not offer the Siri voice to apps directly. On macOS 27.2 it is available to the script; a later version of macOS may change that. The other voices do not depend on it.
- The app runs without the App Sandbox, because it has to start the script. It is not meant for the App Store.

## Acknowledgements

- **Apple**, for the system voices and for the SwiftUI, AVFoundation and Swift Testing frameworks this app is built on.
- **[XcodeGen](https://github.com/yonaskolb/XcodeGen)** by Yonas Kolb and its contributors, which generates the Xcode project.
- **[Project Gutenberg](https://www.gutenberg.org)**, for the texts the sample quotes were checked against. The quotes are in the public domain.
- **[Shields.io](https://shields.io)**, for the badges on this page.

## Disclaimer

- **Independent project.** Line Reader is not affiliated with, sponsored by or endorsed by Apple Inc. Apple, Mac, macOS, Siri, SwiftUI and Xcode are trademarks of Apple Inc., registered in the U.S. and other countries and regions.
- **The voices are not part of this project.** They belong to Apple and come with your copy of macOS. No voice and no recording of a voice is included here.
- **Your use of the voices is your responsibility.** The macOS licence limits the system voices to personal, non-commercial use and does not allow recordings of them to be shared publicly. Read the licence that came with your version of macOS before you use a recording anywhere.
- **No warranty.** The software is provided as it is, without warranty of any kind. The [licence](LICENSE) has the full terms.
- Nothing on this page is legal advice.

## Licence

The source code is available under the [MIT licence](LICENSE). The licence covers the code only, not Apple's voices.
