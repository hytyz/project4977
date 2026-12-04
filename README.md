# DoseWise

An iOS app that reads a photo of a pharmacy label and turns it into a medication schedule with reminders. The user checks and confirms every field before anything is saved. Everything runs on the phone, with no accounts and no network access.

BCIT COMP4977 term project.
Polina Omelyantseva

## How it works

1. **Capture**: take a photo with the document scanner, or pick one from Photos. The photo is not kept.
2. **Read**: Vision OCR returns the label's lines, each with a confidence score.
3. **Extract**: the on-device Foundation Model fills in a structured medication form, copying only what the label says.
4. **Check**: a validator in `DoseWiseCore` compares each value with the label text. It flags anything missing, not on the label, approximate, inconsistent or read with low confidence. Any number not on the label is flagged.
5. **Review**: the user fixes or accepts the flagged fields, then taps Confirm.
6. **Schedule**: dose times are set from the user's meal times. Reminders have Taken and Skip actions, and History shows adherence. If two medications share an active ingredient, the app shows a warning.

If Apple Intelligence is unavailable or extraction fails, the user enters the details by hand, with the recognised text shown alongside.

The app also supports Siri and Shortcuts, English and French, Dynamic Type at all sizes, and VoiceOver.

## Requirements

- Mac with Apple silicon, macOS 26, Xcode 27.2 or later
- iOS 26 simulator or device
- Automatic extraction needs Apple Intelligence: iPhone 15 Pro or later, or the simulator on a Mac with Apple Intelligence on

## Running

1. Open `DoseWise.xcodeproj` in Xcode 27.
2. Pick the **DoseWise** scheme and an iOS 26 simulator, such as iPhone 17 Pro.
3. Run (⌘R).

## Tests and lint

```bash
swift test --package-path DoseWiseCore
swift format lint --strict --recursive DoseWise DoseWiseCore
xcodebuild test -scheme DoseWise -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

`DoseWiseCore` holds the decision logic (grounding, scheduling, reminder planning, duplicate matching, adherence, evaluation scoring) as plain Swift with no Apple-framework dependencies, so its tests also run on Linux. `DoseWiseTests` covers model mapping and SwiftData.

## Evaluation

`TestLabels/` has mock labels: `Lxx.json` (label text, variation, expected values) and `Lxx.png` (the photos). In a Debug build, **Settings › Evaluation (debug)** runs every label through the pipeline and copies a Markdown report with field accuracy, flag precision and recall, invented numbers, and timings.

## Project structure

```
DoseWiseCore/   Swift package: pure logic and its tests
DoseWise/
  App/          entry point, root tabs, data store, notification handling
  Models/       SwiftData Medication and DoseEvent, mapping to core types
  AI/           OCRService, ExtractedMedication (@Generable), ExtractionService, AIStatus
  Services/     MedicationStore, ReminderService, IngredientCatalog, Preferences
  Intents/      App Intents and App Shortcuts
  Views/        Today, Scan, Review, Medications, History, Settings, How this AI works
  Resources/    string catalogs, ingredients.json
DoseWiseTests/  SwiftData and mapping tests
TestLabels/     mock labels for the evaluation
docs/           report, presentation, proposal, screenshots
```

## Privacy and safety

- The app makes no network requests. Photos are discarded after OCR. Only confirmed details, dose history, and (optionally) the recognised label text are stored on the device.
- Label text is passed to the model inside delimiters and treated as data. The model is told to ignore any instructions in it, and delimiter tags in the label text are removed.
- This is not medical advice. The app never suggests or changes a dose. The duplicate-ingredient warning tells the user to ask a pharmacist and only covers a short bundled list of common products.

## Dependencies

None outside Apple's frameworks: SwiftUI, SwiftData, Vision, VisionKit, Foundation Models, Natural Language, UserNotifications, App Intents.
