# Sending a build to TestFlight

## Once, in App Store Connect (Tom)

1. Go to appstoreconnect.apple.com, then Apps, then the + button, then New App.
2. Platform iOS. Name: Puggle (or another name if it's taken). Language: English (Australia).
3. Bundle ID: com.tomgarton.puggle. SKU: anything, for example puggle-ios.
4. In TestFlight, add yourself under Internal Testing.
5. In the CloudKit Console (icloud.developer.apple.com), open iCloud.com.tomgarton.puggle
   and choose Deploy Schema Changes, to Production. TestFlight builds sync through
   Production, so without this, nothing syncs. Repeat after adding new fields.

The app already answers the encryption question (it uses none beyond Apple's own)
and includes a privacy manifest, so uploads go straight through.

## Each build (from app/)

One step: `zsh tools/testflight.sh --testers` for TestFlight, or `zsh tools/testflight.sh` for a build to submit to App Review, which leaves out Settings' "Test builds only" section (since 22 December 2026). The script checks which one it made. Add `--archive-only` to stop before the upload. The note for testers is in `docs/testflight-notes.md`. The two commands it runs:

```
xcodebuild -project Puggle.xcodeproj -scheme Puggle -configuration Release \
  -destination generic/platform=iOS -archivePath build/Puggle.xcarchive \
  -allowProvisioningUpdates archive
xcodebuild -exportArchive -archivePath build/Puggle.xcarchive \
  -exportOptionsPlist ExportOptions.plist -exportPath build/export \
  -allowProvisioningUpdates
```

The second command uploads to App Store Connect using the Apple ID signed in to
Xcode, and raises the build number by itself. Processing takes 5 to 30 minutes,
then the build shows in TestFlight on the phone.

## Before inviting people outside the family

- Before external testers, Apple reviews the first build. It needs a privacy
  policy link.

## Checked on 14 November 2026

- The release archive builds and signs (version 0.1.0, build 1, 9.3 MB). It had stopped building: a
  debug-only mock-up file (`RefinementSheets.swift`) was being compiled into release. It is now
  left out of release builds.
- Nothing has been uploaded from this check. Whether an earlier build reached App Store Connect is
  not something the project can show: look under TestFlight in App Store Connect.

## First build sent, 14 November 2026

- Version 0.1.0 was uploaded to App Store Connect with `xcodebuild -exportArchive` and accepted for processing.
- Tom deployed the iCloud schema from Development to Production in the CloudKit Console the same day.
- A TestFlight build uses iCloud's Production side; a build installed from Xcode uses Development. The two do not
  share synced data. Make a backup in the app (Settings, Your data) before moving a phone from one to the other.

## Second build sent, 14 November 2026

Uploaded with `zsh tools/testflight.sh`, the first run of that script. It carries: Settings, iCloud check (test builds only), invite errors that say what iCloud reported, Puggle's current face on the lock screen, splash, stamps and standing picture, thinner icon lines in dark, and Puggle's own icons on stamps, menus and widgets. Sent to track down the sharing failure on the first build.

## Build sent, 3 December 2026

Uploaded with `zsh tools/testflight.sh` from `93454e9d` and accepted for processing. It carries everything since the build from `eedff95` (26 November), and the passport book as a trial under Settings, Test builds only. No change to what is stored, so no schema deploy was needed.

## Before the next build: schema deploy needed (3 December 2026)

Four optional fields were added to a child: `birthMinutes`, `birthPlace`, `birthWeight` and `medallionRecipe` (the child's rosette, written down when first made). Before the next TestFlight build, run an Xcode build once so iCloud's Development side learns them, then in the CloudKit Console choose Deploy Schema Changes, to Production (Tom). Without that, a TestFlight build cannot sync a child who has them.

## Schema deployed for the child's four new fields (4 December 2026)

Puggle Check's Development build was installed on Tom's iPhone and run; it reported "Schema: Development now has every field in Puggle's model". Tom then chose Deploy Schema Changes, to Production, in the CloudKit Console. `birthMinutes`, `birthPlace`, `birthWeight` and `medallionRecipe` are now in Production, so the next TestFlight build can sync a child who has them. Not checked against Production with Puggle Check's Production build: the phone still has the Development one.

## Build sent, 4 December 2026

Uploaded with `zsh tools/testflight.sh` from `c2f9e66f` and accepted for processing. It carries everything since the build from `93454e9d` (3 December): Milestones as a fifth tab with the passport and the scrapbook, the child's mark with its shine and sound pressed into the leather cover, the cover and pages turned by dragging, pages that fold as they turn, the passport's sewn middle, and turned pages lying in a strip on the left. The schema was deployed first (see above). Nothing from this stretch has been tried on a phone before this build.

## Second build sent, 4 December 2026

Uploaded with `zsh tools/testflight.sh` from `1ef30e25` and accepted for processing. It carries the fixes for the review's three serious problems (a typed medicine name now gets the family's rule; the passport no longer closes the app or leaves its cover stuck), the passport cover with thickness and no jump as it opens, the page framed to its edges, characters with room above their heads, Digby's digging arms, and the time beside its moon in the closed Dynamic Island. It does not carry the rest of the review's top ten, which were fixed after it was sent. Not tried on a phone before this build.

## Third build sent, 4 December 2026

Uploaded with `zsh tools/testflight.sh` from `04e15ea0` and accepted for processing. It carries everything since the build from `1ef30e25`: the rest of the first review's top ten, the selected tab in honey when the app is dark, the second review's worst four, the "Last saved" bar as wide as the tab bar, and two fixes for an Undo that lost an entry (Undo after bringing an entry back, and deleting from the Edit sheet). No change to what is stored. Most of these were checked in the simulator only; nothing was tried on a phone before this build.

## Sync check build sent, 5 December 2026

Uploaded with `zsh tools/testflight.sh` from `29ce9a46` (branch `sync-check`) and accepted for processing. It is the third build of 4 December (`04e15ea0`) with more in Settings, iCloud check: the full reason for an error, and any link between two parts of iCloud. Sent because Tom's phone stopped sending the family: each launch, the first send fails on the phone with NSCocoaErrorDomain 134060, and sync for the family's store then stops. The cause is not yet known. No change to what is stored.

## Sync repair build sent, 5 December 2026

Uploaded with `zsh tools/testflight.sh` from `cbe56a2a` (branch `sync-check`) and accepted for processing. It is the sync check build with a better iCloud check: it reads where each record is filed from Core Data's own notes, and offers a repair if any are in a different part of iCloud from their family. The likely cause of the 134060 fault, not yet confirmed on Tom's phone.

## Double-entry and icons build sent, 6 December 2026

Uploaded with `zsh tools/testflight.sh` from `79dbfab9` and accepted for processing. Since the sync repair build it adds: a guard against the same thing logged by two people (saving asks, identical entries merge, near ones are flagged in History; medicines and vaccinations are never merged, only flagged); the sample-family band with a teddy; drawn icons for haircut, doctor, the pick-your-own ten, the child page, Help and Play; seven fixes from the second review; and "Hide from Today" asks first when a timer is running. No change to what is stored. The merge between two real phones is not yet checked.

## Watch merge build sent, 6 December 2026

Uploaded with `zsh tools/testflight.sh` from `b1183a5c` and accepted for processing. It is the double-entry and icons build with the Watch branch merged in: on the Watch, the day view that holds at each event, earlier times, double tap, Undo, meals and the potty; on the phone, a sleep started from the Watch can take an earlier start time. All 179 tests passed and the Watch app built before it was sent. The merged Watch app was not run in a simulator or on a watch before this build. No change to what is stored.

## One plus and Swift 6 step 1 build sent, 7 December 2026

Uploaded with `zsh tools/testflight.sh` from `a6f52b31`, pushed to GitHub first, and accepted for processing. Since the Watch merge build it adds, on the phone: one plus for the family on the greeting's line in place of a plus on each card, with the children along the top of its sheet and a "Both" chip that Settings can turn off (never a medicine, a vaccination, a temperature or a weight under Both); and step 1 of the move to Swift 6, which keeps the iCloud store and sync watcher to the main thread. It also carries the Watch branch's work to that commit. All 196 tests passed before it was built. To look for on the phone: the plus and its sheet in dark mode and at large text sizes, Lock Screen cards, and sharing between two phones, none of which was checked in the simulator.

## New Today and running bar build sent, 8 December 2026

Uploaded with `zsh tools/testflight.sh` from `55c065c5`, pushed to GitHub first with Tom's yes, and accepted for processing at 22:19 ACDT. Since the one plus build it adds, on the phone: Looking after as chips in each child's card, in one scrolling row under a hairline, with "due" on a chip past its usual gap; what comes next under the child's name; touch-and-hold menus on Fed, Nappy, Awake, Asleep and the chips; milk today as a bar with a piece for each bottle; and a glass bar above the menu while a feed or a sleep is running (iOS 26). It also carries the Watch branch's work to that commit. All 206 tests passed before it was built. No change to what is stored. To look for on the phone: all of it by day and at large text sizes, the bar's fade as a card scrolls away, VoiceOver, and a helper or viewer; none of those was checked in the simulator.

## Milk, first-time cards and the scene on swipe up, sent 9 December 2026

Uploaded with `zsh tools/testflight.sh` from `35186f89` and accepted for processing. It carries the milk bar for a tin with its own headings and a range of feeds, the sheet behind the milk line, the three first-time cards with their movement, and Puggle and her friends staying in place when the app is swiped up. No change to what is stored, so no schema deploy was needed. Not in it: the greeting in place and the wash for a changed scene, which came after.

## Build of 11 December 2026: the wrapped milestone and its sticker

Uploaded with `zsh tools/testflight.sh` from `346cca92`, pushed to GitHub first with Tom's yes, and accepted for processing at 19:15 ACDT. Since the build of 9 December it adds: the return after a long while, a new milestone that arrives wrapped as a present on the child's colour and opens to a paper sheet, the foil sticker inside it (glitter, holo or cosmos by the kind of moment) that answers the phone's tilt and peels under a finger. No change to the data model, so nothing to deploy in CloudKit. The paper confetti is not in this build.

## Second build of 11 December 2026: the paper confetti

Uploaded with `zsh tools/testflight.sh` from `b73367a6`, pushed to GitHub first with Tom's yes, and accepted for processing at 20:53. It is the first build of 11 December with the paper confetti when a present opens: pieces that tumble, flutter, catch the light and cast a shadow. All 209 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. Not checked on a phone before it was sent.

## Build of 20 December 2026: paper sparkles and kept stickers' foils

Uploaded with `zsh tools/testflight.sh` from `6410edc5`, pushed to GitHub first with Tom's yes, and accepted for processing at 16:27. Since the second build of 11 December it adds: the save sparkle on Today as small paper quatrefoils, the paper confetti on the kept yellow hooray, the new foils on kept stickers in the book and on the potty chart, and a kept milestone sticker that matches the one in the present. All 209 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. Not in it: Start sleep now on the sleep sheet, and the present for a milestone added from Today's plus, which came after.

## Second build of 20 December 2026: Start sleep now, the present from Today, the sticker in the hand

Uploaded with `zsh tools/testflight.sh` from `d1abd957`, pushed to GitHub first with Tom's yes, and accepted for processing at 17:27. Since the first build of 20 December it adds: Start sleep now on the sleep sheet that opens from the Live Activity, a widget and the Lock Screen; the present for a milestone added from Today's plus; a sticker that can be picked up, swung and thrown; thick vinyl for cosmos; an amber ribbon on the Sun ground and a bow whose loops are open; and Tips in Help, which shows the first-time cards again. All 210 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. None of it was tried on a phone before it was sent.

## Third build of 20 December 2026: the present at night, a plus on the Milestones tab

Uploaded with `zsh tools/testflight.sh` from `cb3dad48`, pushed to GitHub first with Tom's yes, and accepted for processing at 18:24. Since the second build of 20 December it fixes three faults in the present in the night look ("Tap to open" and the child's letter could not be read, and the sticker's picture went dull), and adds a round plus beside the child's name on the Milestones tab, which adds a milestone and brings the present. All 210 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. None of it was tried on a phone before it was sent.

## Fourth build of 20 December 2026: the tip jar and its icons, hidden for now

Uploaded with `zsh tools/testflight.sh` from `62128319` (GitHub had everything but the testers' note, pushed with Tom's yes at `97d417d1`), and accepted for processing at 22:45. Since the third build of 20 December it carries the tip jar under Help, soft grey price pills, fifteen extra app icons a tip opens (cosmos for the largest), and tips read from Apple's purchase history. None of it shows until the four tip products exist in App Store Connect, so testers should see no change. All 214 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. None of it was tried on a phone before it was sent.

## Fifth build of 20 December 2026: Swift 6, an App icon row, a line on Insights

Uploaded with `zsh tools/testflight.sh` from `5c96d222`, pushed to GitHub first with Tom's yes, and accepted for processing at 23:13. Since the fourth build of 20 December it moves the project to Swift 6, adds an App icon row under Look and feel (hidden, like the tip jar, until the tips exist), a line at the foot of Insights saying the app doesn't give medical advice, and tip rows that stack at the largest text. All 214 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. Swift 6 stops the app if main-thread code is called from elsewhere, and the iCloud, Watch, Live Activity, notification and Siri paths were not run before this was sent: Tom chose TestFlight over a direct install, which would have pointed his phone at the development iCloud. None of it was tried on a phone before it was sent.

## Build of 22 December 2026: a sticker for each kind of moment, medicine checks, backups by family

Uploaded with `zsh tools/testflight.sh` from `e264dc4e`, pushed to GitHub first with Tom's yes, and accepted for processing at 16:37. Since the fifth build of 20 December it adds: fourteen milestone stickers with even white edges; a 24-hour medicine limit that counts every window a dose falls in; "Too soon?" on an edited dose; medicine times that say their day; medicine rules kept to one family at a time and out of the sample family; backups that say which family they are of; a running breastfeed that survives Edit; the passport's own colour at night; and the privacy manifest in both Watch targets. All 228 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. None of it was tried on a phone before it was sent, and joining and leaving a family was tested only in memory.

## Second build of 22 December 2026: the Watch stays open, swiping across, sheets that ask

Uploaded with `zsh tools/testflight.sh` from `18994d11`, pushed to GitHub first with Tom's yes, and accepted for processing at 17:32. Since the build before it: the Watch app no longer closes when the iPhone answers; swiping between children on the Watch stays on the same page, and the overview swipes too; starting a sleep there stays on the sleep; sheets and a child's details ask before closing with something unsaved; and the privacy wording says what the app does with a box photo and the location. All 232 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. The Watch work was tried in the simulator only, and none of it on a phone or a Watch before it was sent.

## Build of 26 December 2026: Foods, food stamps, and medicine rules that stay removed

Uploaded with `zsh tools/testflight.sh --testers` from `88f4a4f4`, pushed to GitHub first with Tom's yes, and accepted for processing at 13:19. A testers' build, so not one to submit for review. Since the second build of 22 December it adds: a Foods page for each child, on plates in the brand's shapes; food stamps in the passport; "Remove this box" asking whether the gap and limit go too, and old copies of a medicine's rule no longer replacing newer ones; and deeper "usual" words on Insights by day. All 238 tests passed before it was built. No change to the data model, so nothing to deploy in CloudKit. None of it was tried on a phone before it was sent, and the medicine change was not tried between two phones: a phone still on an earlier build can send an old rule back until it is updated.
