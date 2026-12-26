# App Review notes

A draft for the "Notes" box under App Review Information in App Store Connect, written 20 December 2026. The box takes about 4,000 characters; the text between the lines below is about 3,000. Tom to read, change and paste. The contact name, phone and email fields beside it are Tom's to fill in.

Every statement was checked against the code on 20 December 2026, and the medicine and camera lines again on 21 December. Sharing offers invited people only (`.allowPrivate` in `PeopleViews.swift`), and the project has no packages.

---

Thank you for reviewing Puggle.

WHAT IT IS
Puggle is a diary for parents and carers. They write down feeds, sleep, nappies, potty trips, baths, milestones, and anything else they want to remember about their children. It is a parenting log, not a medical or health-management app.

SIGNING IN
There is no account and no sign-in. To see the app with entries in it, tap "Try out a sample family" on the first screen. The sample family is made up, and leaving it removes it.

WHERE ENTRIES ARE KEPT
- Entries are kept on the phone and in the person's own private iCloud database (CloudKit), under their own Apple Account.
- A person can invite a partner or carer, using Apple's own CloudKit sharing. Only people they invite can see the family.
- The app has no server of its own. The developer cannot see anyone's entries.
- The app does not collect data, has no analytics or advertising, and uses no third-party code.
- Everything can be exported or deleted from Family > Settings > Your data.

HEALTH (GUIDELINE 5.1.3)
- The app does not use HealthKit, the Clinical Health Records API, Motion and Fitness, or any research framework. It reads nothing from, and writes nothing to, the Health app or any other health app.
- It gives no medical advice and never suggests a dose. A parent can note a medicine they gave, a temperature or a weight, as they would in a paper diary. The app shows those notes back and says to ask a GP or child health nurse about what they mean (in Help, on Growth, and at the foot of Insights).
- For a medicine, the person can enter two numbers from their own box or prescription: the smallest gap between doses and the most doses in 24 hours. They can type them, or take a photo of the box, in which case the app fills in what it read for them to check and change. Both are optional and start empty; the app holds no list of medicines and no figures of its own.
- If they go to save a dose that goes past either number, the app asks "Too soon?" before saving, and they can still save. From the same two numbers it shows when the next dose would fit ("Next from 19:45").
- They can also keep a typed-up copy of the table of ages and doses on their box, which they check row by row against their photo. The app shows that table back and never picks a row or a dose from it.

PERMISSIONS
- Camera: to take a photo for a person in the family, or to read the directions on a medicine box. The same reader works for a formula tin. The text is read on the phone. The person chooses whether the photo is kept beside the typed-up table, in their own iCloud with the rest of their entries.
- Location: only if the person turns on Weather, to show the weather in the picture at the top of Today. Reduced accuracy; sent only to Apple's weather service. The phone keeps the latitude to the nearest whole degree, for the sky in the picture, and clears it when Weather is turned off.
- Face ID: only if the person turns on the app's lock.
- Photos (add only): to save a child's drawing from the play pad.

TIP JAR
Under Family > Settings > Help there is an optional tip jar with four one-off tips (consumable in-app purchases). Every feature of the app is free. As a thank-you, any tip opens extra app icons on that page, and the largest tip opens one more.

---

## Before pasting

- **The medicine lines.** Checked on 21 December 2026 against the code and the medicine sheet in the simulator: both numbers start empty, and a photo of the box can fill them in.
- **The photo of the box.** The app keeps it unless "Keep this photo" is turned off. The camera permission wording and the privacy policy have said so since 22 December 2026; the TestFlight build of that day, and any before it, still say it is not kept, so send a later build for review.
- **The build.** Submit one made with `zsh tools/testflight.sh`, without `--testers`. Reviewers' copies are likely to look like TestFlight ones to the app, so a testers' build would show them "Test builds only" in Settings.
- **The tip jar.** Leave that section out if this version is submitted before the four tips exist in App Store Connect.
- **5.1.3.** Apple has not said whether its line about storing "personal health information in iCloud" covers an app like this (see the spec's entry of 20 December 2026). These notes state the facts plainly; they are not a guarantee. An App Review consultation through Meet with Apple is the only way to get an answer from Apple itself.
