# Puggle's exceptions and additions

This file is Puggle's own, not part of SwiftUI Pro. Where it disagrees with the other reference files, this file wins.
The rest of this folder is SwiftUI Pro 2.0.0 by Paul Hudson (MIT), copied from
github.com/twostraws/SwiftUI-Agent-Skill at commit f2920b63 on 6 December 2026, with one line added to SKILL.md pointing here.

## The project as it is

- Puggle targets iOS 17 and watchOS 11, built with Xcode 27 through XcodeGen (`app/project.yml`). Do not raise these, and do not suggest API that needs a newer system without an `#available` branch.
- The compiler is Swift 6.4, in Swift 5 language mode (`SWIFT_VERSION` in `app/project.yml`). A move to Swift 6 mode is planned; check that setting, and do not change it as part of other work.
- Copy, including accessibility labels and hints, follows `docs/writing-guide.md`.
- Examples, previews and tests use the sample family only: Bea, Ollie, Alex, Robin, Nan and Kit.

## Rules Puggle does not follow

Do not report these, and do not change code to meet them.

- **One type per file, and extracting every `some View` helper into its own file.** Puggle groups related views and types in one file on purpose.
- **Trial and mock files.** Files and types named `Trial` or `Mock`, and anything switched by a `-debug…` launch setting, hold options that were not chosen. They are kept deliberately. Do not call them dead code or tidy them away.
- **System styling in place of Puggle's own.** Puggle has its own look: colours come from `Palette`, display type from `DisplayType`, and icons and empty states are drawn for the app. Do not swap these for `ContentUnavailableView`, system hierarchical styles, or asset-catalogue colours.
- **No UIKit.** UIKit is used where SwiftUI cannot do the job, such as the navigation titles and the tab bar. Leave it.
- **Target Swift 6.4, strict concurrency.** Not while `SWIFT_VERSION` is 5.10. Until it changes, do not flag code only for lacking Swift 6 isolation.
- **Localisation rules.** Puggle is in English only for now.

## Rules to report but not sweep

These are real gaps. Mention them when they are in code you are already changing, and fix them there if it is small. Do not rewrite other files to clear them unless asked.

- Fixed font sizes (`.system(size:)`) that do not grow with Dynamic Type. Display numerals go through `DisplayType.font`, which already scales.
- `onTapGesture` where a `Button` would do.
- `DispatchQueue` and `ObservableObject` in older code.
- Soft-deprecated modifiers such as `foregroundColor()`.

## Accessibility additions

These four come from reading Daniel Devesa's iOS Accessibility skill, which is not installed.

- A value that changes often, such as a running feed or sleep timer, gets `.accessibilityAddTraits(.updatesFrequently)` so VoiceOver does not interrupt itself.
- For a count or a badge, keep the label fixed and put the changing number in `accessibilityValue`.
- A custom control should present itself to VoiceOver as a standard one, using `accessibilityRepresentation { Stepper… }` or `accessibilityAdjustableAction`.
- Icon-only buttons get `accessibilityInputLabels` with the words a person would say to Voice Control.

## Design additions

These come from reading two skills that are not installed: ehmo's platform design skills (Watch and iPhone) and Trystan-SA's product engineer skills (testing).

Watch:

- The key information on a screen is visible without scrolling, on the smallest Watch too.
- Health details are hidden when the wrist is down (`isLuminanceReduced`, `.privacySensitive()`).
- A complication opens the place it is about, not the app's first screen.

iPhone:

- Every tap is acknowledged at once, before any saving or syncing finishes.
- A long-press is never the only route to an action.
- Sheets are never stacked on top of each other.
- Each custom colour has a stronger variant for Increase Contrast.

Testing:

- Run each step of a flow through the failure states: no network, iCloud signed out, the other device out of reach, empty data, a second tap, the app closed halfway.
- A dead end, where the person cannot go on or back, is always a blocker.
- Label every number as measured, traced or estimated.
- Each flow has a tap budget. Medicine confirmations are exempt: never remove one to save a tap.

## Safety comes first

Anything that touches medicine times, doses, or which child an entry belongs to is never changed as a style fix. Raise it and ask.
