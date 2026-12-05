# Sorbfisch

Sorbfisch is a SwiftUI app for live Upper Sorbian speech translation and dictation on iPhone and iPad. It translates spoken Upper Sorbian (*Hornjoserbsce*) into German or transcribes it in Upper Sorbian. Both modes process audio on the device and work offline after their models have been downloaded.

## Requirements

- An iPhone or iPad running iOS or iPadOS 26.2 or later with hardware that supports Apple Intelligence. Apple Intelligence can stay turned off.
- Microphone access and an internet connection for the first download of each speech model.
- About 1.1 GB for the German translation download and 633 MB for the Upper Sorbian dictation download.

## Use Sorbfisch

1. Choose **DE · Deutsche Übersetzung** for German translation or **HSB · Obersorbisches Diktat** for Upper Sorbian dictation.
2. Tap the microphone button to load the selected model. The first load downloads it from the `Korla/whisperkit-model-hsb` repository on Hugging Face and optimizes it for the device.
3. When the model is ready, tap the microphone again, allow microphone access if prompted, and speak Upper Sorbian. Text appears as speech is processed. An orange underline marks text the model is less confident about.
4. Tap the stop button when finished. Use the copy button or export the result as a UTF-8 `.txt` file.

Stop recording before switching output modes. To free disk space, delete downloaded models under **Impressum & Datenschutz**. The app downloads the selected model again the next time you load it.

## Build from source

Use Xcode 26.2 or later with the iOS 26.2 SDK or newer. From the repository root, open the project:

```sh
open sorbfisch.xcodeproj
```

1. Let Xcode resolve the Swift Package Manager dependencies. The project uses WhisperKit from `argmax-oss-swift` for speech inference and FluidAudio with a bundled Silero model for voice activity detection.
2. Select the `sorbfisch` scheme and a connected iPhone or iPad that meets the hardware requirement.
3. In the app target’s **Signing & Capabilities** settings, select your development team and change the bundle identifier if your team needs a unique one. Press **Run**.

### Debug recordings

In **Impressum & Datenschutz**, tap the version number seven times to reveal the developer options. Enable **Debug-Aufnahmen speichern** to save local WAV audio and JSON decoding logs from the next recording. After stopping, export the files as a ZIP or delete them from the developer options. The recording toggle resets when the app restarts.

## Credits and license

Karl Baier developed Sorbfisch on behalf of the Foundation for the Sorbian People (*Stiftung für das sorbische Volk*). The source code is available under the [MIT License](LICENCE).
