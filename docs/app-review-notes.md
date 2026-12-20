# App Review notes

A draft for the "Notes" box under App Review Information in App Store Connect, written 20 December 2026. The box takes about 4,000 characters; the text between the lines below is about 2,300. Tom to read, change and paste. The contact name, phone and email fields beside it are Tom's to fill in.

Every statement was checked against the code on 20 December 2026, except the one marked in "Before pasting". Sharing offers invited people only (`.allowPrivate` in `PeopleViews.swift`), and the project has no packages.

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
- For a medicine, the person can enter the gap between doses from their own box. If they go to save a dose sooner than the gap they entered, the app asks "Too soon?" before saving. The gap is theirs, not the app's.

PERMISSIONS
- Camera: to take a photo for a person in the family, or to read the directions on a medicine box. The text is read on the phone and the photo of the box is not kept.
- Location: only if the person turns on Weather, to show the weather in the picture at the top of Today. Reduced accuracy; not saved or shared.
- Face ID: only if the person turns on the app's lock.
- Photos (add only): to save a child's drawing from the play pad.

TIP JAR
Under Family > Settings > Help there is an optional tip jar with four one-off tips (consumable in-app purchases). Every feature of the app is free. As a thank-you, any tip opens extra app icons on that page, and the largest tip opens one more.

---

## Before pasting

- **The medicine gap.** The line saying the gap between doses is entered by the person is from reading `LogSheet.swift` and `MedicineLabel.swift` briefly, not from a full walk through the medicine screens. If the app ever fills the gap in from the box's label, say so: "read from the label of their own box, which they can change".
- **The tip jar.** Leave that section out if this version is submitted before the four tips exist in App Store Connect.
- **5.1.3.** Apple has not said whether its line about storing "personal health information in iCloud" covers an app like this (see the spec's entry of 20 December 2026). These notes state the facts plainly; they are not a guarantee. An App Review consultation through Meet with Apple is the only way to get an answer from Apple itself.
