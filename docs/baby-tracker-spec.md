# Puggle — Plan & Spec (v1.0)

_Status: design foundation agreed; first build starting. App, brand and character name: **Puggle**._
_Last updated: 2026-11-10._

**How to read this:** §1–3 are the market assessment and where the opening is. §4–7 are the product. §8–10 are how we build and run it. §12 lists the decisions we need to make together.

**Design canvas:** all mockups live on the Puggle canvas, organised into four pages: App, Characters, Brand and world, and Archive (earlier explorations kept for reference).

Claims marked **[verify]** come from third-party roundups or from memory, not from a primary source, and must be checked before we rely on them.

---

## Where we are (2026-11-10)

| Area | Decision |
|---|---|
| Product | Native iOS family tracker for several children at once, newborn to school age; free core, tip jar, one-off Pro unlock later |
| Platform | iOS first, SwiftUI, Core Data with CloudKit (private and shared databases) so a household can share without a server |
| Name and brand | **Puggle** for the app, character, label and trademark; **Puggle and Friends** for stories; **Puggle & Co.** for the company. Logotype: Bricolage Grotesque ExtraBold, lowercase |
| App look | Refined Puggle: calm, native controls (filled pills, soft fields, system toggles), line icons with one accent, character used sparingly. App name only on splash, icon and Help |
| Characters | Puggle (platypus, 2½, potty training) and Pebble (baby platypus, Kewpie curl); friends Quill, Kip, Digby, Sunny; Mum, Dad, Nan, Pop. Flat colour, each outline a darker shade of its own colour, dot eyes, soft oval cheeks, no mouth; eyebrows only with a feeling; emotion through eyes, eyebrows, cheeks, marks and body; hands always visible; quatrefoil clip |
| World | Australian everyday places and objects; full-colour props for books, fabric and wallpapers; blob sign text; no Aboriginal motifs or trademarked landmarks |
| Next | v0.1 code written in `app/` (Today, logging, history, family sharing on Core Data + CloudKit); build and fix on Tom's Mac (§11 step 3) |

## 0. Working assumptions (agreed 2026-11-10)

- **Team:** Tom (product design) and Claude (engineering). No hired engineers.
- **Shape:** an indie product born from Tom's own two-kid friction, in the Apollo/Crouton mould. Start small, ship, grow from use.
- **Money:** free app with a tip jar, as Apollo did, and a one-off Pro unlock for a handful of extras later. No subscription planned.
- **Household:** all Apple devices; Tom has a Mac with Xcode. CloudKit is confirmed for v1.
- **First users:** Tom's own children, a **6-month-old, bottle-fed** and a **2.5-year-old about to start potty training**. These two define the first build (§11).
- **Consequence:** every choice below favours the least infrastructure to run and the fastest route to an app on Tom's own phone. §8 and §11 were rewritten on that basis.

### How we work together

| Tom | Claude |
|---|---|
| Product decisions, flows, visual design, illustration direction | Architecture, all code, tests, build config |
| Uses the app daily with the family and reports friction | Turns friction into fixes and features |
| Owns Apple Developer account, App Store listing, brand | Drafts store copy, privacy policy, website, support docs |

**Practical constraint:** iOS apps can only be built and run on a Mac with Xcode. This cloud session runs on Linux, so here I can write the spec, website and Swift source, but cannot compile or run the app. For the app itself we work in Claude Code on Tom's Mac, where I can build, run the simulator and fix what breaks.

---

## 1. The thesis in one paragraph

Every leading tracker is built around **one baby and one subscription**. Real families have a newborn *and* a toddler, or twins, plus a partner, grandparents and a nanny on a mix of iPhones and Androids. The opening is a tracker that is **family-first** (several children logged at once, without switching profiles), **properly native** (Live Activities, widgets, watch, gestures, at Apollo/Crouton level of craft), **fairly priced** (all tracking free, no data held hostage, a one-time purchase option) and **region-aware** (official growth charts, check-up and vaccine schedules for the family's own country rather than US defaults).

## 2. Competitor assessment

Prices are US figures from 2026 third-party reviews. **[verify]** all of them in the stores before quoting.

| App | What it is best at | Where it falls short | Pricing |
|---|---|---|---|
| **Huckleberry** | Sleep. "SweetSpot" nap prediction is the feature parents pay for. | SweetSpot has been paid-only since June 2021. Reviews say growth charts and journaling are thin, and low-star reviews focus on how much sits behind Premium. | Free tracker. Plus about $11.99/mo or $58.99–68.99/yr. Premium about $14.99/mo or $119.99/yr. |
| **Baby Tracker (Nighp)** | Fast, comprehensive logging; long-time category staple. **This is what Tom's family uses.** | Ads in the app (Tom's experience). Feels like a web view in a wrapper, so it uses none of the native surfaces (Tom's impression; not confirmed technically). | Free with paid upgrade **[verify]**. |
| **Nara Baby** | Clean, free, multi-child and caregiver sync. Often named the best free option. | Shallow insights, few platform integrations **[verify]**. | Free **[verify business model]**. |
| **Glow Baby** | Multi-user sync, community. | Sits inside a fertility/pregnancy bundle; upsell-heavy **[verify]**. | Sources conflict: $4.99 one-time vs $59.99/yr bundle. |
| **Baby Daybook / BabyConnect** | Breadth of things you can log; cross-platform. | Utilitarian design **[verify]**. | Freemium **[verify]**. |
| **Napper** | Sleep schedules, warmer design. | Sleep only **[verify]**. | Subscription **[verify]**. |
| **Nanit** | Camera-driven sleep analytics, polished design. | Needs the hardware. Analytics, video history and milestone features need an Insights plan after the trial. | About $120/yr and $300/yr tiers (Nanit support page). |
| **Piyolog (Japan)** | Dominant in Japan; voice logging, daily summary **[verify]**. | Japan-centric. | Freemium **[verify]**. |
| **Gaia Baby** (found by Tom, 2026-11-10) | Closest to our pitch: a free shared baby log with a clean, premium feel and a little character. An import tool for people leaving Nara (feeds, nappies, sleep, pumping, growth, milestones, with dates and units); imports of the same file by both parents land once. | Tom's view: not native-feeling, a bit clunky. One review reports an account-creation error. | Free (per its listing). |
| **Sofi Baby Tracker** | Imports from Huckleberry and Nara. | Not reviewed. | Not checked. |
| **Twin-specific apps** (DoubleLoving, Multibaby, TandemBaby, Twiniversity) | Logging two babies side by side. | Small, feeding-focused, twins only. Their existence shows the mainstream apps under-serve this. | Mixed. |
| **CDC Milestone Tracker** | Official US milestone checklists, free. | Milestones only, US only. | Free. |

### What parents complain about

1. **Paywalls on the useful part.** The logging is free; the thing that makes logging worthwhile (predictions, insights, history, export) costs $60–300 a year.
2. **Multiple children are an afterthought.** You switch profiles to log, timers do not run concurrently, and a combined day view is rare. I could not find independent reviews confirming this for each app, so we should **test the top five ourselves with two profiles** before building the pitch around it.
3. **Logging takes too many taps** at 3am, one-handed, with a baby on you.
4. **Apps stop at 12 months.** Solids, potty training, toddler sleep and school-age growth are missing or bolted on.
5. **US-centric content.** Units, percentile charts, vaccine schedules and advice default to the US.
6. **Privacy unease.** The FTC has settled with Premom and Flo over sharing health data with third parties. Parents are right to be wary of a free app holding their child's data.
7. **Cross-platform caregivers.** Sync that breaks, or that costs extra per caregiver.

## 3. Where the opening is

| Gap | Our answer |
|---|---|
| One-baby design | Family timeline, concurrent timers, log one event for several children, sibling comparison |
| Subscription fatigue | Everything essential free. Tip jar, plus a one-off Pro unlock for extras |
| Generic cross-platform UI | SwiftUI and Jetpack Compose, with every relevant OS surface used |
| Ends at age one | Stages: newborn → baby → toddler → child, with the UI changing as the child grows |
| US defaults | Region packs: growth reference, check-up schedule, vaccine schedule, official links |
| Data distrust | No ads, no data sale, no third-party analytics SDKs, full export and delete |

Risks to this thesis: Nara already offers free multi-child tracking, so "free and multi-child" alone is not enough; craft, stages and region packs have to carry it. And free-core economics only work if costs per family stay very low (§9).

## 4. Who it is for

- **Primary:** parents of a newborn who also have an older child, and parents of twins/multiples.
- **Secondary:** first-time parents who want a calmer, better-made tracker.
- **Supporting cast:** partner, grandparents, nanny, daycare. They need a simple role with limited permissions and no account friction.

## 5. Product scope

### 5.1 Tracking

| Area | Details |
|---|---|
| Breastfeeding | Left/right timers, switch side, pause, last-side reminder, tandem feeding of two babies |
| Bottle | Breast milk / formula / mixed, volume, formula brand presets |
| Pumping | Per-side volume, **milk stash inventory** (fridge/freezer, expiry) |
| Solids | Foods tried, reactions, **allergen introduction checklist** |
| Sleep | Naps and night sleep, wake windows, where/how they fell asleep |
| Nappies / potty | Wet/dirty, colour and consistency, then potty attempts, successes, accidents, dry nights |
| Growth | Weight, length/height, head circumference, percentile charts, **corrected age for preemies** |
| Health | Temperature, symptoms, medication with dose and next-dose-due timer, vaccines, appointments, teeth |
| Milestones | Checklist by age from the region's official source, plus free-form firsts with photo |
| Other | Bath, tummy time, outdoor time, reading, custom trackers |
| Journal | Daily note and photo, monthly recap |

### 5.2 Multi-child (the differentiator)

- **Family timeline:** one day view with all children, colour-coded, filterable.
- **No profile switching to log.** Each log button shows the children; tap one, or several to log for both.
- **Concurrent timers.** Baby A feeding on the left, Baby B on the right, toddler napping, all live at once, each with its own Live Activity.
- **Twin mode:** side-by-side layout, "same as sibling" one-tap copy, tandem feed.
- **Sibling comparison:** "Your eldest at 4 months" overlaid on charts.
- **No per-child or per-caregiver charge, ever.**
- **Per-child sharing:** the nanny sees the baby, not the older child's health notes.

Twins are an explicit design target (confirmed by Tom), even though the first household test is a baby plus a toddler. Twin mode needs its own testers in the beta.

### 5.3 Stages

The home screen changes with age instead of showing every tracker forever.

| Stage | Emphasis |
|---|---|
| Newborn (0–3 mo) | Feeds, nappies, sleep, weight regain, jaundice/health notes |
| Baby (3–12 mo) | Sleep schedule, solids and allergens, milestones, teeth |
| Toddler (1–3 y) | Potty training, sleep transitions, words, behaviour notes, medicine |
| Child (3 y+) | Growth, health record, vaccines, teeth lost, memories. Low-frequency use |

### 5.4 Insights

- Daily and weekly summaries, trends, and a **paediatrician report** (PDF) for appointments.
- Nap and feed predictions from the child's own history. This is the feature Huckleberry charges for; ours should start as transparent statistics ("usually naps 2h10 after waking"), computed on-device.
- Handoff summary for the incoming caregiver: "last fed 14:10, 120 ml; nap due about 15:30".

### 5.5 Out of scope for v1

Community/forums, sleep coaching, camera or hardware integration, AI chat, pregnancy tracking.

## 6. Native experience

### What we take from Apollo and Crouton

- **Apollo:** configurable swipe gestures, haptics everywhere, deep but well-organised settings, alternate app icons, speed, visible personality, a developer who talks to users.
- **Crouton:** calm and uncluttered, platform conventions over custom chrome, hands-free use, Live Activities for timers, iCloud-grade sync that just works, family sharing, fair pricing.

### Principles

1. **Two taps to log, one hand, in the dark.** A true night mode (dim, warm, no white flashes).
2. **Log without opening the app.** Lock Screen, widget, watch, voice.
3. **Platform-native on each side.** iOS feels like iOS, Android like Material You. No shared UI layer.
4. **Works fully offline.** Sync is a background detail.
5. **Accessible:** Dynamic Type, VoiceOver/TalkBack, large touch targets, colour is never the only signal.

### Refined Puggle (direction, 2026-11-10)

Prompted by Gaia Baby: the app itself should feel clean, calm and premium, with character dropped in sparingly; the full playful Puggle world lives in the books, clothes, wallpapers and celebrations.

- **Controls follow Gaia's lead and iOS:** filled pill buttons with no outline or hard shadow (Ink primary, soft secondary); soft filled fields; system toggles and segmented controls; list rows with tinted icon circles and thin dividers; large numbers in Bricolage at medium weight. This replaces the chunky outlined, hard-shadow buttons for the app UI.
- **No app name inside the app** (Tom, 2026-11-10). The wordmark appears only on the splash screen, the app icon and in Help / About. Screens are titled by what they show ("Today", the children's names), not the brand. The character can still appear.
- **Character, sparingly:** child avatars, empty states, onboarding, milestones and celebrations. Never on every row.
- **Drawn on the canvas:** controls sheet; Today; bottle sheet; import screen.

### Gaia Baby teardown (from Tom's screenshots, 2026-11-10)

**Structure:** five tabs in a floating bar (Activity, History, Trends, Routine, Food). Activity is a grid of large cards, each with a hand-drawn icon carrying one yellow accent and a "+" button. A dismissible tip carousel at the top (connect to AI, set up a routine, Android support). Cards can be added, hidden and reordered, per device ("Other caregivers keep their own"). History has a week strip, Today / Last 24 h, a category filter sheet and sharing. Trends has Activity and Growth, with WHO curves and a careful note on what percentiles mean. Routine offers "Help me build a routine". Food (beta) has meal plans, freezer and fridge, a shopping list, recipes with AI-generated images, allergen history and a needs screen with medical disclaimers.

**Borrow:** character through illustrated icons with one accent colour (our props sheet does this); a customisable, per-device card layout; dismissible tips for features; calm empty states that say what will appear; plain-language growth notes; a category filter for history; restraint in medical claims.

**Do better:**
- **Several children.** Gaia's home is one child at a time ("[name], 0 days old"); Puggle shows everyone at once (drawn on the canvas as "Today as cards", each card showing both children).
- **Density.** Gaia's cards repeat empty text and need scrolling; Puggle cards show the latest for each child, and the Lock Screen and widgets mean less opening the app at all.
- **Native:** system tab bar, sheets, Live Activities, widgets, Watch.
- **Polish and care:** the screenshots show "her" used for a boy whose sex was not set in the app, and "0 days old"; small errors undermine trust in a health app. Puggle uses the child's name or "they" until sex is set.
- **Local language and units:** nappy, ml, Australian health references.
- **Imagery:** no AI-generated food photos; drawn props or real photography.
- **Toddlers:** potty, big bed, growing up.

**Watch:** Gaia is on Android and connects to AI assistants, which our iOS-first, iCloud plan does not cover. Revisit once iOS is proven.

### Import (new feature)

Parents switch apps mid-baby. Import from Nara Baby, Huckleberry, Baby Tracker (CSV) and any CSV, keeping dates and units; de-duplicate when both parents import the same file. Gaia and Sofi already do this, so it is table stakes for winning switchers. Formats of each app's export need checking **[verify]**.

### Onboarding (first draft, 2026-11-10)

Reference from Tom: onboarding screens from an app called Gaia (not identified in a web search). What it does well: one message per screen, a real piece of the product shown inside the onboarding, an honest "Sample data" label, Skip always available, identical light and dark versions.

Puggle's four screens (on the canvas):
1. **Hello from Puggle.** Puggle and Pebble; one line on what the app is.
2. **Everyone sees the same day.** A partner's entry arriving, above a shared timeline. Labelled "Example family".
3. **All your little ones, in one place.** Two children with live status side by side, and "Add a child" (twins and siblings welcome).
4. **Make their character.** Pick a friend, outfit colour or a photo; changeable later.

Then the setup itself: add the first child (name, birth date, photo or character), invite a partner, choose region and units, allow notifications with a plain explanation. Each step skippable.

### Where theming stops and iOS begins

A theme is **data, not layout**: colours, type, corner radius, shadow, icon set, scene artwork, animation files and copy voice. Navigation and screen structure are the same in every theme.

| Layer | Approach | Cost of theming |
|---|---|---|
| Our content: scene header, cards, log buttons, steppers, chips, charts | Custom SwiftUI views and button styles built on real system controls | Low. This is where the character lives |
| System structure: navigation, tab bar, sheets, lists, menus, date and time pickers, swipe actions, alerts, keyboard, share sheet | Keep stock. Tint and font only | High if we fight it, and it breaks with each iOS release |
| System-drawn surfaces: widgets, Live Activities, Dynamic Island, notifications, Watch complications | Follow the system's rules; themes supply colours and still artwork | Fixed by Apple. No Rive, little animation **[verify]** |

Rules that follow:
- Style real controls, never rebuild them. A themed button is still a system button underneath, so VoiceOver, Dynamic Type and Reduce Motion keep working.
- Custom pull to refresh is the one place we replace a system behaviour. It needs its own implementation and testing.
- Stock structure picks up each year's iOS design changes for free; custom chrome has to be redone.
- Apollo and Crouton both work this way: stock structure, strong personality in content, icons and settings.

### Lessons from Tom's references (Nanit screenshots, Claude's iOS sheet)

Borrow the principle, not the look.

| Seen | Take | Avoid |
|---|---|---|
| Nanit: deep navy, one warm accent, large light numerals | Night is the premium register. One accent, restraint, big numbers | Tiles that are mostly empty space around a single number |
| Nanit: moon and stars behind the Insights header; Day/Night toggle re-skins the whole screen | Atmosphere sits behind content and reflects what you are looking at | |
| Nanit: "Hey Dad, I was helped to sleep 3 hours and 47 minutes ago" | Voice carries character even with no illustration | |
| Nanit: hamburger menu plus five tabs; one child at a time, switched in a drawer | | Two navigation systems. Per-child silos. We use three tabs and show all children together |
| Nanit: blurred paid tiles, "Shop" buttons and "Shop Offers" inside the data | | Upsells inside the family's data. Paid extras live in one settings screen |
| Nanit: nappy sheet needs a type, then Save | One tap on the type saves it | A confirm step for the commonest actions |
| Nanit: activity list of repeated machine events | A timeline of what people logged, grouped and quiet | |
| Claude iOS: sheet with grabber, round close button, centred title, half height then full | Use the system sheet with half and full heights for all logging. Half height keeps the scene visible; pull up for time and notes | Custom modal behaviour |

### OS surfaces

| iOS | Android |
|---|---|
| Live Activities and Dynamic Island for timers | Ongoing notifications / Live Updates |
| Home and Lock Screen widgets, interactive | Glance widgets |
| Control Center controls, Action Button | Quick Settings tiles |
| App Intents: Siri, Shortcuts, Spotlight | App Actions / Assistant |
| Apple Watch app and complications | Wear OS app and tiles |
| HealthKit (where child data types allow) **[verify]** | Health Connect **[verify]** |
| iPad layout, StandBy | Tablet and foldable layouts |

## 7. Government-backed content by region

Approach: a **region pack** per country containing (a) growth reference data, (b) the routine check-up schedule, (c) the vaccine schedule, (d) milestone checklists where an official set exists, (e) deep links to official guidance. We bundle data and schedules; for advice text we link out unless the licence clearly permits reuse.

| Region | Sources | Use | Licence position |
|---|---|---|---|
| Global | **WHO Child Growth Standards** (0–5) and Growth Reference (5–19) | Default growth charts everywhere | Tables are published by WHO; commercial reuse terms **[verify]** |
| US | **CDC** growth charts (2–20 y), **CDC "Learn the Signs. Act Early."** milestones (revised 2022 with AAP), CDC immunisation schedule, **CPSC** recall data | Charts, milestone checklists, vaccine reminders, product recall alerts | US federal works are generally public domain, but CDC asks not to use its logo and has an attribution form. Confirm with the programme **[verify]** |
| UK | **NHS Website Content API v2**, **UK-WHO growth charts** via RCPCH Digital Growth Charts API, NHS vaccination schedule, the "red book" (PCHR) review schedule | Syndicated NHS articles in-app, UK centiles, check-up timeline | NHS content is under the Open Government Licence via free syndication; some campaigns (e.g. Best Start in Life) are excluded. RCPCH API is paid in tiers (about £250–500 listed) and licensed per reference **[verify]** |
| EU | No single source. **ECDC Vaccine Scheduler** (per-country schedules), national programmes: Germany's U1–U9 check-ups (Gelbes Heft), France's carnet de santé | Start with WHO charts plus per-country vaccine and check-up schedules for DE, FR, ES, IT, NL | Per-country terms **[verify]**. GDPR applies to everything |
| Japan | **母子健康手帳 (Boshi Techo)** structure, national infant growth survey curves, MHLW weaning guide, national check-ups (1 mo, 3–4 mo, 18 mo, 3 y) | Japanese growth curves, check-up timeline mirroring the handbook | Japan is moving to an electronic handbook as the default from FY2026. That is both an integration opportunity and a competitor. Government site terms are broadly CC BY-compatible **[verify]** |
| Australia | **Raising Children Network** (government-funded), National Immunisation Program schedule, state child health records (Blue/Red/Green books), Product Safety Australia recalls | Schedules bundled; advice by link only | Raising Children requires a licensing agreement for in-app reuse of text, images and video; linking is allowed |
| New Zealand | **Well Child Tamariki Ora** My Health Book (0–5 y checks, B4 School Check), NZ-WHO growth charts, National Immunisation Schedule | Check-up timeline, growth charts, vaccine reminders | Reuse terms on HealthEd **[verify]** |

### Regulatory line we must not cross

Showing a measurement on a published chart is record-keeping. Interpreting it ("your baby is underweight", "see a doctor") can make the app a **medical device** under EU MDR, UK MDR and FDA rules. v1 displays official references and schedules, attributes them, and does not diagnose. Get a short regulatory opinion before launch **[action]**.

## 8. Technical plan

### 8.1 Recommendation for v1: iOS only, no server

| Layer | Choice | Why |
|---|---|---|
| App | Swift, SwiftUI, WidgetKit, ActivityKit, App Intents | Truly native; needed for the surfaces in §6 |
| Storage | Local database on device (Core Data, SwiftData or GRDB; decided by a short spike) | Works offline; fast |
| Sync and sharing | **CloudKit** (the user's own iCloud), with CloudKit sharing for partner and caregivers | No backend to build, run, secure or pay for. No sign-up screen. Data sits in the family's iCloud, not ours |
| Payments | StoreKit 2 (add RevenueCat only if we go cross-platform) | One less dependency |
| Website | Next.js on **Vercel** | Landing page, privacy policy, help pages |
| Diagnostics | Apple's built-in crash and usage reports | No third-party SDKs |

This reverses Draft 0.1, which proposed Supabase from day one. With two of us and a start-small brief, running a server that holds children's health data is the biggest avoidable cost and liability. CloudKit is what Crouton uses.

**The trade-off:** CloudKit sharing only works between Apple devices. An Android partner or grandparent could not join in v1. If your own household is mixed, tell me and we go straight to the cross-platform backend instead.

**The spike:** CloudKit *sharing* (as opposed to single-user sync) is not supported equally by all three storage options **[verify for current iOS]**. One week of prototyping "two iCloud accounts editing the same child" settles the choice before we build on it.

**On Vercel:** right for the website, not needed for the app in v1.

### 8.2 Later: Android and a backend

Android is a decision for after iOS has real users. At that point we add Postgres (Supabase), an offline sync layer (PowerSync has Swift and Kotlin SDKs) and a Jetpack Compose app, and migrate families from CloudKit. To keep that migration cheap, v1 uses a platform-neutral data model (§8.3), stable UUIDs, and keeps sync behind one interface in the code.

Not React Native or Flutter: the brief is Apollo/Crouton-level native feel, and widgets, Live Activities and watch apps need native code regardless.

### 8.3 Data model (sketch)

```
Family ─┬─ Member (user, role: owner | parent | caregiver | viewer)
        ├─ Child (name, dob, due_date, sex, colour, avatar, region)
        │    └─ ChildAccess (member, permission)        # per-child sharing
        └─ Event (id, type, started_at, ended_at, payload JSON,
                  created_by, updated_at, deleted_at)
             └─ EventChild (event, child)               # one event, many children
Measurement (child, kind, value, unit, measured_at)
Milestone (child, key | custom, achieved_at, photo)
RegionPack (country, version, growth refs, schedules, links)  # read-only, bundled + updatable
```

Key decisions: events are append-friendly with soft deletes and last-write-wins per field, so two caregivers editing offline do not lose data. `EventChild` is what makes "bath for both" a single entry. Units are stored in SI and displayed in the user's preference.

### 8.4 Privacy and security

- Children's health data: treat as special-category data under GDPR; UK Children's Code, COPPA and the FTC Health Breach Notification Rule (extended to health apps in 2024) are all relevant.
- No ad SDKs, no data sale, no third-party trackers. Say so on the App Store privacy label.
- In v1 the data lives in the family's own iCloud; we hold none of it. That is the privacy story.
- One-tap export (CSV, JSON, PDF) and full account deletion.
- No account to create in v1: identity is the iCloud account. Caregivers join by an iCloud share link.

## 9. Business model

Positioning: **a premium product for parents who notice craft**, funded by people choosing to pay for character, not by ads or by locking their data.

Principle: **never charge for the family's own data, or per child, or per caregiver.**

| Layer | Contents | When |
|---|---|---|
| **Free** | All tracking, unlimited children and caregivers, sync, full history, export, growth charts, widgets, Live Activities, the default theme | Launch |
| **Tip jar** | Three or four tip sizes. A thank-you only: a supporter badge | Launch |
| **Themes and icons** | Illustrated themes (each restyles colour, type, illustration, copy voice, widgets and Live Activities) and matching app icons. Sold as a one-off "all themes" unlock; possibly single packs later | After beta |
| **Pro extras** | Paediatrician PDF report, nap/feed predictions. Bundled with the themes unlock rather than sold separately | After beta |
| Subscription | Only if we add something that costs us money every month | Not planned |

Precedents (from memory, **[verify]**): Apollo sold a one-off Pro unlock and offered many alternate icons, some by guest artists. Andy Works' (Not Boring) apps charge for visual skins on top of simple utilities. Carrot Weather sells personality and customisation on top of weather data.

Why this fits: with CloudKit our running costs are about $99/yr plus a domain, so revenue only has to repay illustration and reward the work.

Honest limits:
- Cosmetic-only revenue is usually modest. Bundling two or three useful extras with the themes makes the unlock easier to justify.
- Every theme is an illustration set, so themes are our main cost as well as our main product. Launch with one signature theme done properly and one or two more, not ten.
- "Premium" and "free with a tip jar" pull in different directions. The resolution proposed here: free is complete and ad-free; the paid layer is priced with confidence (to test: $29.99–39.99 one-off for everything). These are starting numbers, not researched price points.

## 10. Design, brand and operations

### Character and illustration

The reference is Citymapper: a utility people are fond of, because of its voice and illustration as much as its function.

- **Voice:** short, dry, kind. "One down, one to go." Never guilt, never medical-sounding. Voice can vary by theme.
- **A reactive home screen:** the header illustration reflects the real state of the family (who is asleep, time of day), so it is information as well as decoration.
- **Rewards for the child, not the parent:** the potty sticker chart is designed to be shown to a toddler.
- **Early direction (superseded for the app UI by Refined Puggle in §6; still informs books and scenes):** a mix of A Daybreak and C Night Nursery, with B Sticker Book's chunky, tactile style for buttons and inputs. In practice: A's scene, type and voice by day; C's palette and calm at night; outlined, hard-shadowed controls throughout; soft tinted cards for information. Playful but solid, in the way Duolingo is.
- **Tom draws the characters and scenes for the concept and proof-of-concept stage.** Commissioning a lead illustrator or guest artists is a later decision, once the system is proven.
- Illustrations must be inclusive across skin tones, family structures and feeding choices.

#### Character style: the discipline of Miffy

Tom's reference for cute characters is Miffy (Dick Bruna). We take the method, not the character; Miffy itself is protected and its owners enforce that.

- Heavy, slightly hand-drawn black outline. Flat colour, no shading or gradients.
- Very few shapes. Two dots for eyes. Always facing the viewer.
- A fixed palette of about six colours, used as large flat fields.
- Movement is small and gentle: a blink, a tilt, a hop.

Why it suits us: it is cute and premium at once, it reads at avatar and widget size, simple shapes are quick to animate in Rive, and flat colours print cleanly on fabric for the clothing label.

A study of an original character, a puggle (baby echidna), is on the mockup canvas. If the puggle becomes the character, **Puggle** could name the character, the app and the label, in the way Miffy does.

Further references from Tom and his wife, and what each contributes (characterised from memory):

| Reference | What to take |
|---|---|
| Sylvanian Families | Animal **families**, and animals that **wear clothes**. The characters can wear the label's range; each child's colour becomes their character's jumper |
| Animal Crossing | Big head, small body. A world that follows the real clock, seasons and holidays, and rewards a short daily visit. This is the model for the living scene |
| Kirby | One round shape, blush cheeks, emotion through squash and stretch |
| Spot the Dog | Flat colour, one identifying mark, and lift-the-flap reveals, which suit sheets and pull to refresh |
| Also worth a look | Moomin (loved by adults, strong in fashion), Barbapapa (a family told apart by colour), Maisy, Bluey (written for parents as much as children), Paddington and Peter Rabbit (one signature garment), Totoro, Pingu |

Resulting rules for our characters: head as large as the body; one signature feature (for the puggle, the long snout and crown of spines); clothed; a family of sizes; six or seven flat colours.

#### The world: Puggle and friends (Australiana)

Tom and his wife are Australian. The cast is Australian baby animals, which is distinctive in a market of bears and bunnies and, as Bluey shows, travels well.

| Character | Animal | Signature feature | Natural role |
|---|---|---|---|
| **Puggle** | Platypus | Bill, flat paddle tail, webbed feet | The lead; the app icon. Chosen over the echidna (Tom, 2026-11-10) because a platypus is recognised worldwide and cannot be mistaken for a hedgehog |
| The other puggle | Echidna | Long snout, crown of spines | A sibling or twin for Puggle |
| Wombat | Wombat joey | Square head, big nose | Sleep, and potty training (wombats are known for cube-shaped droppings) |
| Koala | Koala joey | Big round ears, tall nose | Naps and cuddles |
| Quokka | Quokka joey | The smile | Milestones and celebrations |
| Later | Bilby, kookaburra, emu chick, little penguin, sugar glider | | Bilby for Easter and night; kookaburra for morning; emu chick and penguin for toddlers |

- **Start with Puggle plus two or three friends.** Each is a full set of states to draw and animate.
- **How they are used:** a child can choose a friend as their character in the scene (photo stays the main avatar). Friends also turn up for the moments they suit.
- **Settings and seasons are Australian by default:** gum trees, the beach, the backyard; Christmas in summer; wattle in spring; jacaranda in November. Seasons flip for northern-hemisphere families.
- **Plants as pattern:** gum leaves, wattle, banksia and bottlebrush make repeat prints for both the app's backgrounds and the clothing.
- **Local references:** Bluey, May Gibbs's gumnut babies, Possum Magic, Diary of a Wombat, Blinky Bill (from memory).
- **Care:** do not borrow Aboriginal art styles, motifs or stories without a proper collaboration and permission.
- A New Zealand kiwi chick would be an easy friend to add for NZ families.

#### Our formula, and where we depart from it

Bluey took Peppa Pig's formula (flat shapes, a family of animals, short everyday stories) and changed specific things on purpose. We do the same with Miffy's.

| Keep from Miffy | Change deliberately |
|---|---|
| Heavy outline, flat colour, very few shapes | **Dark warm-brown outline** in place of black: softer, and it works on the night palette |
| Dot eyes, facing the viewer | **The nose is the face.** No mouth; each species is told apart by its nose, snout or bill |
| One fixed small palette | **The garment is the body.** A simple flared jumper shape, so the clothing label's pieces define the silhouette |
| A single character | **A cast and a family**, including a parent. The app is for parents, so the humour is too |
| | **Australian** species, settings and seasons |

Signature marks under test (see the mockup canvas):
- **Decided: blush with stitches.** Round blush cheeks with two short stitches over them. Originally proposed as stitches in place of blush: It nods to the clothing label and is ours in the way the X mouth is Miffy's. Options shown: stitches with no mouth (preferred), freckles, stitches with a small smile.
- **The pouch pocket:** every jumper has a front pouch pocket. Echidnas carry their puggle in a pouch, hoodies call it a kangaroo pocket, and it can be a real detail on the garments.

Wardrobe: jumper with pouch pocket, dungarees and overalls, dresses, T-shirts and shorts, pyjamas. Each child's character can be dressed, and the clothes mirror the label's range.

A note on the word: "puggle" is the usual name for a baby echidna; for a baby platypus it is widely used but informal **[verify]**. That does not stop us using it as a character name.

Body rules: head and body about equal; short legs under the hem; arms that can wave and hold; babies sit, toddlers stand; Puggle sleeps curled into a ball of spines.

#### Mono characters, builder and soft shapes

- **Mono version of every character:** one ink on paper (and a night variant, cream on navy). For embroidery, single-colour print and stamps, small sizes, widgets, the Lock Screen and Live Activities. Blush drops out in mono; the stitches stay.
- **Character builder:** parents make their child's character by choosing friend, outfit, outfit colour, background and colour or mono. A working prototype is on the mockup canvas. Later options: hats, accessories, names on garments, seasonal outfits (themes and the clothing label feed this). The built character is what stands in for the child in the scene and widgets.
- **Soft shapes:** a small set of rounded geometric shapes (quatrefoil, pill, scallop, soft square, soft hexagon, pebble, half pill, blossom), prompted by Tom's reference (Amigável by Latinotype). The shapes are our own drawings; the typeface is not used. Uses: repeat pattern for fabric and app backgrounds, potty-chart stickers, chips and buttons, and a mark after the logotype.

#### Character names (proposed)

Rules: one or two syllables a toddler can say; each name hints at the character's personality or role; drawn from the Australian world, in the way Bluey's names are descriptive.

| Name | Animal | Personality | Role in app and stories |
|---|---|---|---|
| **Puggle** | Platypus | She is 2½, curious, always in the water; potty training | The lead; the toddler stories |
| **Pebble** (proposed) | Platypus | Puggle's baby sibling, about 6 months; a curl on top | The baby stories: bottles, first foods, teeth, rolling |
| **Quill** | Echidna | A friend; gets prickly when tired | Friendship stories |
| **Kip** | Koala | Puggle's best friend; can fall asleep anywhere ("kip" is a nap) | Naps and sleep |
| **Digby** | Wombat | Loves digging; the potty jokes | Potty training |
| **Sunny** | Quokka | Always smiling | Milestones and celebrations |
| Later | Kookaburra (**Chuck**, wakes everyone at dawn), Mum, Dad, Nan and Pop | | Mornings; the parent and grandparent cast |

Trademark checks needed for Puggle before launch; the others matter only if sold as products in their own right.

**Superseded for the stories (16 November 2026).** The personalities in this table are the first proposal. The friends' characters now live in `story-bible.md` in the puggle-book repository, where Kip is the climber who sees far (not the sleepy one), Sunny is the oldest who makes the rules (not the smiling one), Digby is the youngest who joins in (not the potty jokes), and Quill is the maker who likes things just so. Tom agreed to try these, to build on. Names, animals and looks are unchanged.

#### Style direction: the original Puggle

Explorations toward Bluey (brows, eye glints, a mouth drawn on the bill, chubbier bodies) were rejected: they lost the cuteness, and a mouth on a bill makes no sense. **Tom prefers the original Puggle**, and Puggle is a girl ("she").

**Rule (Tom, 2026-11-10): Puggle emotes only through her eyes, floating marks, and body shape and language. Her bill never changes:** it does not open, tilt, smile or frown. (Open-bill options were explored and set aside; the sheet stays on the canvas marked superseded.)

- **Eyes:** dots, happy arcs, sleepy closed arcs, bigger dots for surprise, a wink, dots glancing aside, stars, squeezed (> <), swirls.
- **Cheeks:** bigger blush, and a third stitch when shy; puffed when cross.
- **Floating marks:** "!", "z z z", sparkles, laugh lines, a tear, a sweat drop, hearts, flowers, gloom lines, a sleep bubble.
- **Body:** poses (hello, hooray, shy, oh no, ta-da), and squash and stretch in animation: a jump for surprise, a bounce for laughter, a droop for sad.
- Never a mouth, no dark patches on the face. Eyebrows are off at rest and appear only with a feeling (changed 2026-11-12, below); never angry, sad or worried.
- **Hands and feet (decided 2026-11-10):** round ball hands in fur brown (not slate), slightly larger; a thin cuff line where sleeve meets hand; feet stay slate and are a little larger and more paddle-like. Applied across the current canvas sheets (expressions, family, hands, builder, wallpapers, books); earlier exploration sheets are left as they were. Hands do things: wave (with motion arcs), clap (with clap marks), hands to cheeks for "oh!", peekaboo (the only time hands cover the face; arms tuck behind the head), and holding props. Next: a prop library (bottle, nappy, potty, toothbrush, book, wattle, balloon).
- **Arms and hands always visible** (Tom, 2026-11-10). Arms sit in front of the garment and behind the head. Raised arms go up and out at about 45 degrees, hands clear of the head; never straight up behind it. Lowered hands stick out past the garment's edge. Hands held in front rest on the garment, never over the face or bill. Every pose is checked as a solid silhouette: if a hand disappears in the silhouette, redraw the pose.
- Never a mouth, no dark patches on the face. Eyebrows are off at rest and appear only with a feeling (changed 2026-11-12, below); never angry, sad or worried.

Bluey's contribution is behaviour, not drawing style: family stories, humour for parents, everyday Australian settings.

#### Japanese character design

References (from memory): Sanrio (Hello Kitty, Pompompurin, Cinnamoroll), San-X (Rilakkuma, Sumikko Gurashi), Chiikawa, Totoro.

What to take:
- **Kawaii proportions** are already ours: big head, small body, simple face, eyes low and wide apart.
- **Expression marks (manpu)** layered on a face that never changes. Drawn on the canvas: sparkly eyes, squeezed eyes (> <), sweat drop, dizzy swirls, sleep bubble, tear streams, gloom lines, flower burst, hearts, puffed cheeks. Each maps to an app or story moment (the nappy explosion, 3 am, a first). Our stitched blush is already a version of anime blush lines.
- **A cast with small personalities and backstories** (Sumikko Gurashi), shown in profile cards and in merchandise.
- **Kawaii merchandise culture:** stationery, stickers, plush, collectable seasonal sets. Relevant to the label and to the Japanese market (§7).

Avoid anger veins and anything aggressive.

#### Her name

Recommendation: **Puggle is her name**, and she is a platypus. One word for the character, app and label, as Miffy and Bluey are; children can say it. Books: "Puggle the platypus". The alternative (a P-name such as Pearl, with Puggle as the brand) splits recognition and needs a second trademark. Caveat: "puggle" is also a common noun for a baby echidna or platypus, so trademark strength in some classes may be weaker; check with an adviser.

#### Model sheets (how other characters are kept consistent)

Long-running characters are held on model by a style guide of model sheets. The Simpsons had an early guide of nearly 500 pages setting poses, movements and expressions, down to the shape of Lisa's hair. Mickey's white gloves were added so his hands showed against his black body (and, Disney said, to make him more human). Miffy is drawn flat and front-on, without perspective, in a small set of specially mixed "Bruna colours".

Puggle's style guide should contain:
**Face and legs refresh (2026-11-10, adopted).** Bill smaller, flatter and a touch lower (94 x 38 at 240 wide, was 108 x 50), nostrils reduced to pin dots so they stop reading as eyes. Eyes lower and slightly larger, on the head's centre line, 54 apart (was 60); blush drops with them. Legs shorter-looking and thicker (28 wide, was 20). Dress shape, tail, colours, clip, stitched blush and the no-mouth rule unchanged. **Small version** for under about 100 pt tall: plain blush, no nostrils or pocket, line a quarter heavier. Applied across the live canvas: all character sheets, the character builder, logo variants, clothing mock-ups, books, wallpapers, brand architecture, splash, onboarding and the refined app screens. The friends (Quill, Kip, Digby, Sunny) share the thicker legs. Glasses moved with the eyes (eye level 108, resting on the bill 134). Archive boards keep the old face.

**As built in the app (Tom, 2026-11-12, adopted).** Decided while the app's own drawing of her was made; the app's file of her parts (`app/Puggle/Resources/Rigs/puggle.rig.json`) is now the reference, and the model sheet on the canvas is drawn from it (`design/canvas/gen/model2.py`). These replace the matching points above:

- **Coloured outlines.** Each line is a darker shade of the colour it goes round: fur `#5E3A24`, bill and feet `#465668`, dress `#1B4387`, clip `#B23A26`. Same weights as before. Cheeks and other inside shapes have no line. Dark brown `#3A2A20` is kept for eyes and nostrils. The single dark line stays available for the app icon and small marks if they need the contrast. Reasoning is in `docs/animation-plan.md`.
- **Eyes** lower, wider apart and a little smaller: centres at (88, 117) and (152, 117), radius 6.8, at 240 wide (were 93 and 147 at 108, radius 7.6).
- **Cheeks** are soft ovals with no marks (24 by 15 at (70, 132) and (170, 132), `#C27C66`). The stitch marks are no longer always there: three short marks appear on each cheek when she is pleased (a nod, proud). This replaces "blush with stitches" as her resting face.
- **Eyebrows, only with a feeling.** Off at rest. Raised for delight, soft for content and sleepy. Never angry, sad or worried. This replaces "no brows". Still no mouth, and the bill never changes.
- **Eyes squeezed shut** (> <) at the top of a hop and in a stretch.
- **Pocket** light blue (`#8FB4E3`), quieter than the yellow that was tried.
- **Clip** has a yellow centre and two small highlights.
- **Feet** are webbed, with toes, each on its own ankle. **Tail** has markings.
- **Dressed for the weather:** coat and boots for rain, scarf and beanie for cold, straw hat and zinc for heat.
- **Night:** she keeps her colours, seen by moonlight (cooler, leaning violet).

Applied (13 November): the app, the model sheet, and the canvas boards for expressions, hands, family, cast line-up, glasses, marks, heads, construction, the three app scenes, the twelve scenes, wallpapers, books, onboarding and the refined app screens. The coloured line is applied to the whole cast on those boards. Not yet: the flows, the motion studies, logos and the icon and sticker boards (the dark line may stay for logos and small marks), and the friends' cheeks, which still have stitches.

**Side view (2026-11-10).** In profile the bill is the same rounded ellipse as the front view (80 x 36, tilted up 4 degrees), overlapping the front of the face by about half, not a flat slab stuck on the side. Eye and blush sit just behind it. Applied to the model sheet and the walk poses.

1. **Model sheet:** turnaround (front, three-quarter, side, back), proportions (about 2 heads tall: head 1, body ¾, legs ⅓), colours with values, line weights, and a "never" panel. First version on the canvas.
2. **Expression sheet** and **pose sheet** (on the canvas).
3. **Hands sheet** (on the canvas).
4. **Silhouette rule:** poses are staged so arms and hands have space around them and read in solid silhouette, which is the classic test. Where a pose cannot avoid overlap (hands held in front), a thin light knockout line keeps the arm distinct.
5. **Size line-up** of the whole cast (on the canvas). Children share one head size; grown-ups are taller through longer bodies, not bigger heads. Nan wears pale blue reading glasses on her bill and a cardigan; Pop round glasses, a cardigan and a bucket hat; Mum a flower; Dad shorts.
6. **Props** sheet (on the canvas): bottle, nappy, potty, bowl and spoon, sippy cup, toothbrush, book, blanket, rubber duck, Puggle plush, wattle, balloon. Each has a grip point a ball hand can hold; hands sit in front of held props.
7. **Construction** sheet for drawing by hand (on the canvas): head oval 140 × 120; bill oval 108 × 50 overlapping the chin; eyes on the centre line 60 apart; cheeks at the ends of the bill's top edge; jumper body 64 wide at the neck, 120 at the hem.
8. **Palette and type** (on the canvas, below).

#### Accessories

Rules: few and signature (one per character, like Hello Kitty's bow or Paddington's hat); drawn like the character (flat colour, same outline, from the palette, no extra detail lines); never hide the eyes; must read in silhouette and at icon size; used to tell characters apart.

Glasses (options on the canvas: eye level or resting on the bill; rims only, pale blue lenses, or black lenses). Proposed: **Nan** wears pale blue reading glasses resting on the top of her bill, eyes peeking over; **Pop** wears round rims at eye level, with his bucket hat. Black lenses only as a sunny-day joke, since they hide the eyes.

#### Props v2 and Australiana (2026-11-10)

Props redrawn to one rule set: one outline weight, flat palette colours, one white highlight, no brands, logos or label text. Everyday: bottle, nappy, potty, bowl and spoon, sippy cup, toothbrush, book, blanket, rubber duck, balloon. Australian, in the spirit of Bluey's everyday Australiana: thongs, esky, Hills Hoist, meat pie, sausage in bread, fairy bread, lamington, pavlova, cricket bat and ball, zinc stick, letterbox, milk crate, surfboard. Generic forms only: no branded products or packaging (no recognisable spreads, biscuits or ice creams).

**Two prop styles (2026-11-10).** The full-colour props read as "funky" in the calm app (Tom). So: **line icons for the app** (one 3.5 line in Ink, rounded ends, one small accent, mostly Wattle; same optical size; lots of air; Gaia-like restraint) and **full-colour props for books, fabric, wallpapers and celebrations**. Both are drawn from the same shapes. The Today cards now use the line icons.

#### App icon foundation (2026-11-10)

Two tiers, confirmed by Tom: **line icons with one accent in the app; full-colour items in the universe and stories.**

- **System UI uses SF Symbols** (house, calendar, chart.bar, person.2, gearshape, plus, pencil, timer, square.and.arrow.up, line.3.horizontal.decrease). They are native, scale with Dynamic Type and match iOS. Apple's terms limit them to apps on Apple platforms and bar them from logos and app icons **[verify the current licence text]**.
- **Custom Puggle activity icons** for what SF Symbols does not cover: bottle, breastfeed, pump, solids, sleep, nappy, potty, bath, growth, weight, temperature, medicine, vaccine, teeth, milestone, tummy time, play, walk, note, photo.
- **Construction:** 24 pt canvas, 2 pt padding, keyshapes (circle 20, square 18, portrait 16 × 20, landscape 20 × 16); 1.4 pt stroke (reduced from 1.75 after review: details closed up at real size), round caps and joins; one accent fill under the line, up to about a third of the shape, Wattle by default; must read with the accent removed; no faces. Shipped as custom SF Symbols so they take weights and scale with Dynamic Type.
- **Second pass, one by one (2026-11-10).** First set was too small and some were hard to read. Each icon now has a stated idea: bottle (teat, collar, body, milk level, ticks); breastfeed (a parent cradling a baby: two heads, one arm); pump (round funnel into a small bottle); solids (food heaped above a bowl, spoon); sleep (crescent and twinkle); nappy (waistband, taper, leg openings, tabs); potty (side view with front guard); bath (tub on feet, bubbles); growth (height chart and arrow); weight (baby scale with readout); temperature (thermometer); medicine (dropper bottle); vaccine (syringe); teeth (tooth with shine); milestone (star); tummy time (baby on a mat, head up); play (rattle); walk (pram); note; photo. Checked at 24 and 17 pt. Weakest still: tummy time and potty.
- **Stroke weight (2026-11-10):** compared 1.75, 1.4 and 1.2 pt at 24 and 17 pt. **1.4 pt** chosen as the base. As custom SF Symbols, lighter and heavier weights can be drawn so the icons follow the system's weight and size; at 17 pt a lighter weight (around 1.2) keeps inner details open. Rule: keep at least 1.5 pt clear between parallel lines.
- **Third pass: rounded (2026-11-10).** Every corner rounded (about 1.2–1.8 pt radius) on top of round caps and joins; the star and twinkle have soft points. Breastfeed refined (parent's head and shoulder, arm cradling a swaddled baby, baby's head at the chest). Play changed from a rattle (read as a magnifying glass) to stacking blocks with a roof. Compared side by side with Lucide (ISC) and Phosphor duotone (MIT) at the same stroke and accent: Puggle's icons are more baby-specific (bottle, nappy, potty, pump, tummy time have no close match in either); Phosphor's duotone is the closest in spirit. Lucide is the better construction reference; Phosphor the better reference for the accent fill.
- **Fixes after review (2026-11-10):** potty redrawn as a child's potty in side view (tall backrest, wide seat, tapered bowl, front splash guard); Play is three identical blocks so they read as equal; the sleep twinkle is back to a small four-point sparkle, softly rounded; Breastfeed simplified to a parent holding a baby close (two heads, a shoulder, an arm under the baby). A heart with a milk drop was the runner-up for Breastfeed.
- **Potty, final direction (2026-11-10):** three-quarter view as in Tom's reference: rounded backrest sweeping down to a seat opening (accent), a front lip, and a wide base band. Drawn in the house line style. Stock icon sets Tom shared (watermarked) are used for ideas only, never traced.
- **Refinements from the reference sets:** the bottle has a slight waist mid-body so it reads as a baby bottle faster; the nappy has clear curved leg cut-outs; the pram hood is split into segments, with one panel in the accent.
- **The Puggle style** (canvas: "The Puggle style", "Shapes and Australiana, in the Puggle style", "Holographic stickers"). One drawing, three finishes:
  - *Line* (the app, SF Symbols): 1.4 pt Ink line, all corners rounded, and **colour by activity** from the brand palette, filling one main part inside the line: feeding and milestones Wattle, sleep Sky, nappy, potty and bath Mint, play and outings Blush, health and growth Shell. In single-colour contexts the fills drop out. (The "slipped" off-register colour was tried for the app and dropped.)
  - *Sticker* (celebrations, widgets, potty chart): palette fills, gentle two-tone (right half a touch deeper), Wattle sparkle, a paper die-cut edge and soft shadow.
  - *Holographic sticker* (rare): pastel foil fill and die-cut edge, sliding glare, quatrefoil glints. On iPhone the tilt (Core Motion) drives a SwiftUI Metal shader; Reduce Motion gives a still sheen. Earned only for big moments (milestones, a dry week) plus an occasional surprise Puggle's-clip sticker.
  - *Print* (clothing, wallpapers, books): flat colour, no outline; the ink line slips up and left, like a real two-screen print. The slip lives only here.
  - Rules: chubby toddler proportions; soft everything; colour by activity; sparkles use Puggle's **quatrefoil** (from her hair clip), never a plain star; no faces on objects in the app; draw once.
  - Soft shapes (quatrefoil, pill, scallop, soft square, soft hexagon, pebble, half pill, blossom) and Australiana props (thong, esky, Hills Hoist, lamington, fairy bread, pavlova, surfboard, zinc stick) are redrawn on the same grid in all finishes.
  - Nappy redrawn: waistband with side tabs (filled), round body, curved leg cut-outs. Bottle collar wider than the body; pivot dot on the pram hood.
- **Set pieces and backgrounds** (canvas, Brand page): Beach, Bush walk, Sydney Harbour, Backyard, The park, Rainy day, The pool, Grandma's house, The café, The farm, The shops, Night street, plus a kit of parts (cloud, sun, gum tree, Norfolk pine, ferry, sailboat, umbrella, surf flags, sandcastle, bucket and spade, Hills Hoist, lemon tree, kite, terrace, street lamp, moon, slide, shell). House style, brand palette plus soft Sky/Harbour tints for water and distance; lower middle kept clear for the cast. For books, wallpapers and Today headers. Deliberately generic places: no named rock formations or sacred sites, and **no Sydney Opera House** (its image is a registered trade mark); the Harbour uses a generic arch bridge and ferry.
- **Scene rules** (second pass): two horizons (open places at 40%, enclosed at 70%); a stage in the lower middle kept clear for the cast; one scale (Puggle 70 units tall in a 390 x 300 scene, props sized to her); line weight by distance (far 1.2 softened, middle 1.8, front 2.2; big flat areas unoutlined); light and weather per scene, three cloud shapes, one hero object plus two or three supporting ones; nothing awkwardly cut at the frame edge.
- **Illustration references** (canvas: "Illustration references", Brand page). On the wall: Dick Bruna/Miffy (the look), Alison Lester (the world), Miroslav Šašek's *This is Sydney* (the place), 1930s Australian travel posters (the light). Also Taro Gomi, Charley Harper, Owen Davey, the Provensens, Mary Blair, Bob Graham, Pamela Allen, Marc Martin, May Gibbs, Ken Done, Bluey backgrounds and Animal Crossing, each with what we take and what we avoid. The board is words only; an image mood board stays private (Figma or Are.na) and is never published.
- **Scene approach, v2** (canvas: "Three scenes for the app", App page; test on "Night street, a different approach"). The world is flat shapes with **no outline**; only the cast keeps the Ink line. Each scene has a three-colour key, one big shape, real light (shade tones, cast shadows) and a moment for the cast. First three, for the Today header and milestones: **Morning** (sun rising behind the back fence, Puggle stretching, Pebble beside her), **Bedtime** (moon behind the terrace roofs, Puggle under the street lamp, the cat on the wall), **Celebration** (giant Wattle quatrefoil, bunting, balloons, confetti, Puggle with Quill and Kip). The whole young cast has small-size versions (Puggle, Pebble, Quill, Kip, Digby, Sunny), shown on the cast line-up. Morning, second pass: sun with a glow over the neighbours' roofs, paling tops catching the light, a scalloped fence shadow, sunlight pooling on the lawn, dew, a magpie on the fence and a ball. All twelve places are now redrawn this way (canvas: "Set pieces and backgrounds", Brand page): Beach, Bush walk, Sydney Harbour, Backyard (the morning scene), The park, Rainy day, The pool, Grandma's house, The café, The farm, The shops, Night street (the bedtime scene). Each lists its colour key and its moment. At night the terraces keep a whisper of their daytime colours (about a quarter of the pastel mixed into the night blue). A new flat kit of parts (26 pieces, from sun and glow to the quatrefoil star) sits under the scenes. Rain is drawn in two depths with gusts and gaps, never as an even grid. The shops use one wall colour family and one awning colour, told apart by picture signs. The first outlined version and its kit are on the Archive page; the earlier "scene rules" (two horizons, stage, line weight by distance) are superseded by the five rules above, except scale.
- **Indoors after tea, and friends that change (2026-11-13, built).** Puggle is two and a half, so she is not left outside after dark. On Today: 18:00 the tea table, 19:00 the living room or the play room (alternate days), 20:00 to 06:00 her bedroom, in pyjamas. With the dark or night look on by day she is in the living room or play room. Rooms follow the scene rules: flat shapes, no outline, the floor in the page colour; only the cast (her, the cat, her toy rabbit) has a line. Blocks, cushions, pictures and wallpaper use the soft shapes in brand colours. The window shows the real evening, moon or rain. Pulling down shows more wall and what hangs on it. Outdoors, each scene has its own three things in the pulled-down sky by day and three after dark. Friends change with the time of day, season and weather: the bird sings at dawn, preens at dusk and sleeps at night; the crab digs into the sand until only her eyes show, and stays dug in after dark, in the wet and the cold; the snail comes out at night and in rain and shuts herself in when it is hot or cold; the kookaburra laughs at dawn and dusk with his beak open; butterflies in spring and summer, falling leaves in autumn. In rain Puggle wears a yellow rain hat with her coat. Sheets: `docs/previews/scenes-pulled.png`, `docs/previews/rooms-pulled.png`.
- **The cast in the scenes (2026-11-13, first pass built).** Nan, Mum, Dad, Pop, Pebble, Quill, Kip, Digby and Sunny are in the app, cut from the canvas's "The cast, to scale" into rigs by `app/tools/make_cast_rigs.py` (run it again when the drawings change). They share Puggle's part names, so they breathe, blink and tilt their heads as she does, and borrow her nod, wave and hop. On Today, some days she is alone and others someone is with her, changing each time a place comes round: Sunny, Mum or Quill on the hills; Digby (digging), Pop or Dad at the beach; Dad, Quill or Nan in the backyard; Kip (dozing; a tap on Puggle wakes her for a moment), Nan or Sunny in the bush; a grown-up at tea every evening; Nan, Pop or Pebble in the living room; a friend or Pebble in the play room; Mum or Dad at bedtime most nights. They wave when Today opens, nod now and then, and answer when Puggle is tapped. While a child sleeps the children in the cast sleep too; grown-ups stay up. Not yet: anything two characters do together (holding hands, passing a ball, a cuddle, reading), seated poses, or Pebble's own moves. Sheets: `docs/previews/cast.png`, `company-outdoors.png`, `company-indoors.png`.
- **The cast, second pass (2026-11-13, built).** The cast takes Puggle's 12 November refinements, applied in `app/tools/make_cast_rigs.py` so the canvas drawings stay the source: soft oval cheeks with no marks, her eye size, a pocket filled a lighter shade of the garment, her arms (sleeve with a dark edge, cuff line, ball hand) in place of the friends' plain blocks, tail markings on the grown-ups, each leg on its own ankle. **Feet are bare for everyone, as hers are; shoes appear only as weather clothes.** The platypus family has her webbed feet. Kip has round paws with three short dark claws; Digby broad paws with four stout pale claws; Quill three long curved claws; Sunny long hind feet with small dark claws. Digby's beanie sits higher, clear of his eyes. Pop's hat has a real brim. Mum's flower is a small daisy, so it reads as a flower and is not mistaken for Puggle's clip. Pebble has dot eyes at rest, so he blinks. **Names:** the cast is offered by name as avatar pictures ("Choose a character", beside Take a photo and Choose a photo, for any grown-up in the family). The portrait is saved as their photo, so nothing new syncs. Children have no picture yet, only a colour and initial; giving them one needs a new synced field. Sheets: `docs/previews/cast.png`, `cast-portraits.png`.
- **The cast, third pass (2026-11-13, built).** **Proportions:** grown-ups are drawn at Puggle's own scale, so they share her head size, and their bodies are shortened to about one and a quarter times her height (the canvas's two and a half times read as stretched beside her). **Noses nearer the animals:** Kip a tall, rounded, leathery koala nose; Digby a broad flat pad with two nostrils; Sunny a small dark nose on a pale rounded muzzle; Quill a slimmer snout with a small dark tip. **Feet in Puggle's hand:** one shape with a flat ankle, rounded sides and a row of toes with a nick between each, turned out as hers are, with that animal's claws showing past the toes (koala short and dark on dark pads, wombat stout and pale, echidna long and curved, quokka small and dark on long feet). **Accessories:** Nan's reading glasses rest on her bill with her eyes over them; Pop's round glasses sit on his eyes and his bucket hat has a deep crown and sits on his head; Mum's daisy sits on her head; Kip's bow is on top of her head; Sunny's hat sits higher so her ears show. All in `app/tools/make_cast_rigs.py`.
- **The cast's wardrobe (2026-11-13, built).** Each character keeps what makes them who they are (species, nose, signature accessory) and changes only the garment, as Miffy does. **Garments** come from the canvas's character builder: Quill, Kip and Digby each have three of jumper, dungarees, dress, and tee with shorts; the grown-ups, Pebble and Sunny keep one garment. **Colours:** every garment comes in four brand colours (three for Digby), as a swap of the garment's colour, outline and pocket. **Weather**, when they are outdoors with Puggle: the garment turns raincoat yellow in rain; everyone has her scarf in the cold; Mum and Dad, who have bare heads, also get her rain hat, beanie and sun hat. What each wears is picked by the day and stays all day. Pop's glasses now sit round his eyes (they were set for the older, closer eyes), and Digby has a short line under his nose, as Sunny has, so the nose is not read as a mouth. Not done: a wardrobe for Puggle herself beyond her weather clothes and pyjamas; choosing an outfit by hand. Sheet: `docs/previews/cast-wardrobe.png`.
- **The friends' feet, softened (Tom, 2026-11-13).** Pointed claws read as fierce beside Puggle. **No claws on anyone:** each friend's foot is one soft toed shape, like hers, with a small rounded nail on each toe, a shade lighter than the foot. The animals differ by the number of toes, how broad the foot is, and how long the nails are (Quill's a little longer, for digging).
- **Weather accessories and nights out (Tom, 2026-11-13, built).** Each character's weather clothes carry their own signature: accessories are in their colour (Nan red, Mum wattle, Dad and Pop green, Quill and Kip blue, Digby, Sunny and Pebble red). **Cold:** a scarf and mittens for everyone; a beanie for Mum and Dad; Digby keeps his own beanie; Sunny's sun hat becomes a beanie in its colours; Kip has ear warmers over her ears. **Wet:** Mum, Dad, Pop, Digby and Pebble wear a yellow raincoat (Mum, Dad and Digby with a rain hat; Pop keeps his bucket hat); Nan, Kip, Quill and Sunny, who cannot wear a rain hat, keep their clothes and carry an umbrella. **Hot:** a straw hat with their colour as the band for Mum, Dad, Digby and Kip; Nan's umbrella is her parasol; zinc on the nose for Quill and Pebble. Digby does not wear the A-line "jumper", which reads as a dress: tee and shorts, or dungarees. **Nights out:** one evening in three Puggle is outdoors after dark, from 18:00 to 22:00, in the night scenes, and always with a grown-up (Mum, Dad, Nan or Pop in turn); bed is still bed from 22:00. Sheets: `docs/previews/cast-wardrobe.png`, `night-out-with-grown-up.png`.
- **Checked against the brand book (2026-11-14).** The canvas as a 40-page PDF is at `docs/brand/Puggle-brand-2026-11-14.pdf`; read it before stating a rule. **The brand book predates the animation research of 14 November, and two newer directions from Tom replace what it says:** (1) **Views: front only.** She always faces the viewer. The brand book's three-quarter, side and back views, its "acting view" and its side-on walk proposal are superseded; their poses (potty dance, flop-sit, tippy-toe reach) are still wanted, redrawn from the front. (2) **Hair: a lick of hair,** part of her head in the same fur and line. The brand book's "No hair" board is superseded for Puggle; the rest of the cast keep accessories and Pebble keeps a curl. Which shape is not yet chosen (the single leaning lick is the front-runner). Everything else below is from the brand book and stands, and corrects things said or drawn on 13 and 14 November: (3) **Hands.** Always visible and clear of the head and body in silhouette; raised arms go up and out at about 45 degrees; hands held in front sit on the garment, never over the face or bill; "Oh!" is hands to the cheeks; peekaboo is the only time hands cover the face. (4) **The tail shows the feeling**, one position each: calm (resting, slightly raised), happy (up and wagging), proud (straight up), surprised (stiff, straight out), sad (drooping; only for her own stories), shy (tucked in), sleepy (curled round her feet). None of the 14 November mock-ups used it. (5) **Reactions are snappy** (decided): hold each pose and pop to the next; breathing, sleeping and scenes stay smooth. The refined moves keep this. (6) **Proportions:** about two and a half heads tall, head 1, body three-quarters, legs a third. (7) **One thing at a time:** when she moves, the scene behind her goes still. Not yet true in the app. (8) **Small sizes** under 100 pt: no nostrils or pocket, line a quarter heavier. Not yet in the app (avatars would use it). (9) **Sparkles are quatrefoils, never plain stars.** (10) Her dress is never recoloured; a patterned dress (quatrefoil, gum leaf or wattle print) is an open proposal, and is the route to more outfits for her. Not yet taken from the canvas into the app: her full expression list (laughing, sad, shy, cheeky, proud), the comic-style marks (sweat drop, dizzy, hearts, gloom lines, puffed cheeks), the twelve places and the moment in each (for example Puggle and Quill on the bush walk, Pop at the harbour, Nan at her house).
- **One head, one outline (Tom, 2026-11-14, built).** Whatever grows from a head is part of the head: the head's own fur and the head's own line, joined to it with no line between, so it changes the head's outline instead of sitting on it or behind it. This applies to hair, ears and spines alike. **Puggle** has one small leaning lick, left of centre and clear of her clip; it is hidden under her beanie, sun hat and rain hat. **Pebble** keeps a round curl in the centre, now a filled lock like the lick (a stem that rolls over into a round end, with a small spiral mark), not the old wire; the round curl is Pebble's and the pointed lick is Puggle's. **Kip, Digby and Sunny:** ears run into the head with no line across them. **Quill:** spines are the head's brown with its line, joined to the head; the cream spines are gone. **Nan:** her bun is joined to her head, with the red tie across it. Mum, Dad and Pop have nothing growing from their heads and are unchanged. **Each is still a part of its own in the rig**, with its own pivot at its base and its own spring, so it can be posed and animated by itself: `lick` (Puggle), `curl` (Pebble), `ear-left` and `ear-right` (Kip, Digby, Sunny), `spine-1` to `spine-8` (Quill), `bun` (Nan). Each ear, spine and bun has a child part ending `-top` that lays its fur over the seam; move the parent and the child follows. Nothing animates them yet. Done in `join_to_head` in `app/tools/make_cast_rigs.py`. Sheets: `docs/previews/cast.png`, `cast-portraits.png`, `head-parts.png` (each part moved alone).
- **Ears, spines and hair show feeling; quick eyes smear (Tom, 2026-11-14, test only).** Two proposals, both in the animation test (`-debugAnimTest 1`) and neither switched on in the app. (1) **Feelings:** ears, spines, the lick and the curl each take a held position for a feeling, as her tail does: happy (ears perk, spines fan a little, hair stands taller), surprised (ears up and out, spines bristle wide, hair straight up), shy (ears fold down, spines flatten, hair droops), sleepy (a smaller droop), curious (one ear and the spines on that side lift, hair leans). Set through `RigRuntime.held`; the numbers are `AnimationTestView.feelings`. (2) **Eye smear, after Bluey:** when her eyes move 3 points or more in one go, they are drawn for about 65 ms as one shape stretched along the way, then round again at the new place. Behind `RigRuntime.refined`. Her lick and Pebble's curl also arrive late on a head tilt, with her clip. **Mum and Dad's hair** is a sheet of options, not built: Mum a side sweep, two curls, a bob that flicks out, or sweep and flicks; Dad a scruffy crest, a flat brush, cheek tufts, or crest and tufts. Sheets: `docs/previews/feelings.png`, `parent-hair.png`; video `docs/previews/refinements/animation-test-eyes-and-feelings.mp4`.
- **Hair for the grown-ups (Tom, 2026-11-14, built).** So each has an outline of their own, as Bandit and Chilli do. **Mum:** a side sweep on top and a bob that flicks out at each side, with her daisy. **Dad:** a scruffy three-point crest and small cheek tufts. **Nan:** soft round curls at each side, under her bun. **Pop:** bushy cheek tufts under his bucket hat. All in the head's fur and line, each lock a part of its own (`sweep`, `flick-left/right`, `crest`, `tuft-left/right`, `curl-left/right`, each with a `-top` child), from `grow_hair` in `app/tools/make_cast_rigs.py`. Mum's sweep and Dad's crest are hidden under a beanie, rain hat or sun hat; the side pieces always show. The family likeness: Pebble's curl from Mum's sweep, Puggle's lick from Dad's crest. Sheets: `docs/previews/grown-ups-hair.png`, `cast.png`, `cast-portraits.png`, `cast-wardrobe.png`.
- **Under the hats (Tom, 2026-11-14, built).** Digby and Sunny have hair under their hats, for when the hats come off: Digby a coarse, stubby three-point tuft between his ears, Sunny two small pointed wisps, kept small and pointed so they are not read as a third ear beside her round ones. Each is the part `tuft` (with `tuft-top`), from `grow_hair`. There is a new outfit value, **`bare`: hats off**. Their own hats now also come off in pyjamas (`night`). The tufts show for `night` and `bare`; Puggle's lick, Mum's sweep and Dad's crest show for `none`, `night` and `bare`. Nothing in the app sets `bare` yet (no scene takes hats off by day); it is there for indoor scenes, stories and close-ups. Kip (a bow) and Quill (spines) have no hat to take off. Sheet: `docs/previews/hats-off.png`.
- **Hats, finished (Tom, 2026-11-14, built).** **Pompoms are wool:** the pompom on Digby's beanie, and on the beanie Puggle, Mum, Dad and Sunny wear in the cold, is a third bigger than it was, with a tufted edge of short uneven points and a finer line, not a smooth ball (`fuzzy` in `app/tools/make_cast_rigs.py`; Puggle's own is in `puggle.rig.json`). **Sunny's ears come up through the brim of her sun hat:** the ears are drawn again over the hat and the front half of the brim goes back over them (`ear-left-through`, `ear-right-through`, `brim-front`), and they still move with her ears. Sheet: `docs/previews/hats-off.png`.
- **Pebble is a boy (Tom, 2026-11-14).** Puggle's baby brother, about six months. Two sisters was too close to Bluey. Say "he" and "little brother" everywhere; anything earlier in this document that calls Pebble a sister or "she" is superseded. His look is unchanged: the round curl, the romper, the bottle. The app never states his sex, so no screen text changed.
- **Clothes for the grown-ups (Tom, 2026-11-14, built).** Each of Mum, Dad, Nan and Pop has three outfits, and every outfit is two colours: the garment's own and a trim that contrasts with it, as their weather things do. **Mum:** a dress with a collar and a band at the hem; a top and a skirt; a top tucked into trousers. **Dad:** a shirt and shorts; a striped jumper over trousers; a tee under overalls. **Nan:** her cardigan with a collar and pockets; a dress under an apron; a jumper and a skirt. **Pop:** his cardigan with a collar and a breast pocket; a shirt under a waistcoat; a jumper with diamonds. Each outfit comes in four colour pairs (for example Mum: gum with wattle, waratah with sky, wattle with harbour, harbour with shell), so twelve looks each. Drawn in `dressed` in `app/tools/make_cast_rigs.py`; the pairs are `PAIRS`; rigs are `mum-skirt`, `mum-trousers`, `dad-jumper`, `dad-overalls`, `nan-apron`, `nan-skirt`, `pop-waistcoat`, `pop-jumper`. Which they wear is picked by the day, as for the friends. Trousers are drawn with the body, so they do not swing with the legs in a walk. Sheets: `docs/previews/grown-ups-wardrobe.png`, `cast-wardrobe.png`.
- **Umbrellas and rain hats (Tom, 2026-11-14, built).** **An umbrella's canopy is the last thing drawn**, in front of hair, ears, spines, bows and hats, at its full shape: it covers their tops and is not flattened to clear them (`umbrella-top`, a child of `umbrella`, whose shaft still passes behind the head). The umbrella has a slim metal shaft and a wooden handle that hooks round below the hand, and the hand is drawn again over the shaft so it is held. **Pop wears the same yellow rain hat as everyone else in a raincoat**; his bucket hat is now its own part (`hat`) and comes off in the rain. **Raincoats and rain hats stay yellow for everyone:** yellow is what says rain at a glance, and it matches Puggle's. Umbrellas stay in each character's own colour. **Nan's hair** is a sheet of options, not built: the bun (now), a set of curls, a soft roll, a wave to one side, a plait round her head. Sheets: `docs/previews/weather-clothes.png`, `nan-hair.png`.
- **How an umbrella is held (Tom, 2026-11-14, built).** The umbrella stands straight up, at one height and one size for everyone, and **all of it is in front of the character**: shaft, handle and canopy are the last things drawn, over the head, ears, spines, bows and hats. So the shaft does not cross the face, it stands beside it, and the arm changes: with the umbrella up, a second right arm (`arm-right-hold`) is shown, raised with the fist up beside the cheek, so only a short length of shaft shows below the canopy, and the usual arm is hidden. Heads sit at one height in every drawing, so the fist is at the same height against the face for grown-ups and children. The wooden handle is short and hooks round just below the fist. The canopy is full size and centred on the shaft, so it reaches past the character's side; these four rigs carry `sideroom`, and `CastView` draws them on a wider surface without changing where they stand or how much room they take. The canopy has three ribs, fine lines in a darker shade of its own colour from the tip to each point where two scallops meet. They cannot wave with that arm while holding it.
- **The platypus tail, redrawn (Tom, 2026-11-14, built).** The tail was an oval lying beside the legs with a line down its middle and two across: it read as a leaf, and on the grown-ups it floated clear of the body (Dad's hung beside his knees). It is now a **paddle**: narrow where it leaves the body, broad and round at the end, with two short ridges across and no midline. Its base is tucked in behind the body, so it always grows out of them. It leaves the body at the hip, level with the hand, not down by the knees; a sitting baby's is at his hip too, clear of the ground. The same shape for Puggle, Pebble, Mum, Dad, Nan and Pop (`paddle` and `regrow_tail` in `app/tools/make_cast_rigs.py`; Puggle's is in `puggle.rig.json`). Its pivot moved to the new base. Sheet: `docs/previews/platypus-tails.png`.
- **Decided 14 November 2026 (Tom).** (1) **Nan has a set of curls**, not a bun: built (`curls`, with her side curls). (2) **Quill's spines stay the brown of her head.** (3) **Pebble's dummy** is a mock-up only, as an occasional prop for sleepy moments: a shield and ring resting on the front of his closed bill, which does not change (`docs/previews/pebble-dummy.png`); not built. (4) **The tested movement is switched on in the app** (`RigRuntime.refined` now defaults to on): the blink that shuts fast and opens slowly; eyes leading a head tilt; the hop with weight (`play` picks a move's `-refined` version where there is one); the eye smear (checked frame by frame: stretched at 16 and 50 ms, round again by 100 ms; `docs/previews/eye-smear.png`); and ears, spines and hair taking a position for a feeling (`RigFeeling` in `Rig.swift`): sleepy while asleep, happy during a wave or a hooray, a smaller happy for a nod, surprised on waking, curious while the eyes follow a finger. At night the positions are halved with everything else. Shy is defined but nothing triggers it yet. The tail does not yet take part.
- **Pebble's babygro (Tom, 2026-11-14, built).** The canvas drew his garment as a flared triangle, which read as a dress. It is now a babygro: a rounded suit close to the body, a leg each side with a cuff, poppers round the inside of the legs, a seam down the front, a neckband, and feet. He sits with his legs out towards us, so each foot shows as a rounded sole in the suit's colour with a paler pad; his own webbed feet are inside it (`babygro` in `app/tools/make_cast_rigs.py`). It comes in wattle (as drawn), sky, mint, shell, waratah and gum. **A bottle or a dummy, never both (Tom):** with a dummy he has no bottle and his hands rest together. **Open:** which colour is his own (wattle is now the rain colour), and whether he has a dummy; the mock-up dummy is larger than the first, with a pale ring, in a colour that contrasts with the babygro (`docs/previews/pebble-dummy.png`).
- **Pebble, settled (Tom, 2026-11-14, built).** His babygro is **mint** (gum was tried first; it is Mum's colour); it also comes in sky, shell, gum and waratah, and wattle is dropped because yellow is the rain colour. His legs are a thigh each side with a fold where it meets the body and a large sole towards us; his hair is one wave swept to the side with three little flicks along its top (chosen from `docs/previews/pebble-curl.png` over the round curl; the part is still called `curl`). **Awake he has his bottle; asleep he has a wattle-yellow dummy** and his hands rest together: one or the other, never both. The dummy is the part `dummy`, shown when his eyes are closed; the bottle (`held`) is shown when they are open. This closes the two open points in the babygro note above. Sheet: `docs/previews/pebble-dummy.png`.
- **Checked running, 14 November 2026.** Rainy scenes with each umbrella holder: the canopy ran under the profile button and off the edge of the screen when they stood to Puggle's right, so **someone holding an umbrella to her right is turned round** (`CompanyView`), which puts it on the side nearer her (`docs/previews/rain-with-umbrellas.png`). The new tails in a hooray and a wave, frame by frame: they stay joined and lift as before (`docs/previews/tail-motion.png`). The eye smear was seen in the running animation test. Not seen running: Pebble falling asleep (his dummy was checked on a sheet with his eyes closed), and the ears, spines and hair reacting to real logging.
- **Four loose ends closed (Tom, 2026-11-14, built).** (1) **The tail shows the feeling**, with the ears, spines and hair (`RigFeeling.tail`): up and wagging when happy, as high as it can go and still be seen when proud (straight up is hidden behind her from the front), stiff and straight out when surprised, tucked in when shy, drooping when sleepy, a little raised when curious. A move that places the tail itself keeps it. Proud is its own feeling now, played with the potty-success move. (2) **Shy has a trigger:** the first tap on her in ten minutes takes her by surprise, and she is shy for about a second (cheeks, lick and tail) before she is herself; later taps get the giggle as before (`RigRuntime.feel`). (3) **Pebble's legs:** the thigh's edge sits inside the sole, so there is one line at the outer edge. (4) **Trousers walk:** the hips stay with the body and each trouser leg is part of its own leg, so it swings in a walk (`trouser_legs`, parts `trouser-left/right`). Sheet: `docs/previews/tail-feelings-and-trousers.png`.
- **Wallpapers and books, second version** (Brand page). Wallpapers: two lock-screen scenes (Morning, Bedtime) with the sky left clear for the clock, plus three repeats: round sticker badges of the cast over a gum-leaf and quatrefoil line pattern, a one-colour line repeat (prints as one screen), and a single-character brick repeat with a soft shadow. Books: covers are the scenes (Puggle at the Beach; Night Night, Puggle; Puggle and the Big Puddle; Puggle Goes to Nan's), title in the scene's sky colour, series name at the foot, Ink spine; spreads are words left, picture right. First versions are on the Archive page.
- **Animal Crossing wallpaper references (Tom, 2026-11-10).** Ideas taken: sticker heads with a coloured edge over a house-motif line pattern; one-colour line repeats; one character tiled with a soft shadow; a quiet screen with a small scene at the bottom; soft star sprinkles. Not taken: any Nintendo character, the leaf mark, or their colours. Our motifs are the gum leaf and the quatrefoil. A second batch (Mario, Pikmin and Animal Crossing wallpapers) added three more: **tone on tone** (the activity icons as a one-colour pattern with the cast in front), **the parade** (everyone in a row along the bottom, a faint motif grid above, bushes in front) and **night lines** (the activity icons as line drawings on night blue). Lessons: leave room; tone on tone; one motif family (gum leaf, quatrefoil, activity icons); the same drawings work as line or as flat shapes.
- **Motion studies for Rive** (canvas: Characters page; sources in `design/canvas/gen/motion.py`). Looping SVG sketches, to be rebuilt in the Rive editor. Puggle: **Idle** (breath, blink every 4 s on its own layer, tail drift), **Wave** (greet), **Hooray** (squash, jump, land, quatrefoils pop), **Sleepy** (slow breath, nodding head, floating z), **Walk** (two key poses). State machine "Mood": triggers `greet` and `celebrate` return to Idle; booleans `asleep` and `walking`. Scenes get slow ambient loops (rising sun, twinkling stars, falling rain, falling confetti) with Puggle nested; Reduce Motion shows the still scene. Second pass added anticipation, squash and stretch about the feet, follow-through (tail, clip and head a beat late), idle one-offs (a glance, a tail flick), a falling-asleep transition and a four-key walk (contact, down, passing, up). Parts for import, with named groups: `design/rive/puggle-parts.svg`. The contract between the Rive file and the app (file, artboard, state machine and input names, timings, order of work) is `design/rive/README.md`; the app side is `PuggleView` and `PuggleController`.
- **Motion direction** (canvas: Characters page; `design/canvas/gen/motion2.py`). Drawn from how Bluey and Duolingo move, not from their designs. (1) **Reaction map:** wave once a day on first open; a 0.4 s nod for everyday logs; yawn and fall asleep when a sleep starts, stretch when it ends; proud ta-da for a potty success; the full hooray only for milestones; she walks during pull to refresh; her eyes follow a finger. (2) **Rules:** never in the way; **no guilt** (she is never sad about what a parent did or didn't log); quiet at night; silent by default; one thing moves at a time. (3) **The tail shows the feeling:** calm, happy, proud, surprised, sad, shy, sleepy each have a tail position. (4) **Timing (decided 2026-11-11):** snappy pose-to-pose for reactions, smooth for ambient. The snappy wave, hooray and a new 0.4 s nod were refined against captured frames. The walk was rebuilt as one continuous rig (a 0.84 s toddler waddle with a forward lean, arms opposite the legs, head and clip late); its four key poses are taken from the same motion. (5) **Toddler moves** in a three-quarter acting view: potty dance, flop-sit, tippy-toe reach. The Rive contract carries the new inputs (`nod`, `proud`, `wake`, `energy`, `lookX`, `lookY`).
- **Flows and journeys** (canvas page "Flows"; text in `docs/flows.md`; source `design/canvas/gen/flows.py`). An app map and seventeen journeys as numbered wireframe screens, 94 in all (ten original, revised after the persona walkthroughs, plus health, setup that fits the child, helpers, twins and pumping, calm and private, large text with VoiceOver and night, and outside the app). The original ten: first run, everyday logging, sleep, potty training, history and insights, family and sharing, children and characters, milestones and growth, settings with Pro and Help, and what happens when things go wrong. Structure: four tabs (Today, History, Insights, Family); everything else is a sheet over Today. New product decisions proposed in the flows and still to confirm: Parent and Carer roles; a "same bottle?" check when two people log within five minutes; a "still asleep?" question after 14 hours; invites that expire after seven days; notifications asked for only when a reminder is first switched on; child-chosen stickers after a potty success.
- **Persona walkthroughs (2026-11-11)** in `docs/persona-testing.md`: eight simulated personas walked the ten journeys. Not user testing. The findings are ranked in three tiers. Tier 1 is applied to the flows and Tier 2 is drawn as journeys 11 to 17; Tier 3 is a list of open decisions. Nothing is in the app code yet. Largest gaps: logging a breastfeed, health logging, entries going to the wrong child, the short undo, the thin Carer role, iPhone-only sharing, and accessibility (tap sizes, selection by colour alone, large text).
- **iOS craft review (2026-11-11)** in `docs/ios-craft-review.md`: Apollo and nine other apps, with ten recommendations. Most sources could only be seen as search summaries; see the note at the top of that file.
- **References:** Phosphor (MIT; its duotone style is the model for line plus accent), Lucide (ISC; construction), Tabler (MIT; coverage checks), Material Symbols (Apache 2.0; keylines and optical sizes). Used as references only; Puggle's icons are drawn fresh. If any open-source icon is used directly, keep its licence notice.

#### Text in the world

Like the signs in Bluey, shop and street signs are real words rendered as soft blobs: the word set in the display face, thickened, blurred and merged, in a colour close to the sign so it reads as part of the scene. A legibility ladder sets when to use what: crisp (a word the story needs), soft (readable), blob (scenery), pills (pure shape). Example street on the canvas: milk bar, bakery, chemist, surf shop, café. In production this is a fixed filter in the illustration tool (or a pre-baked shape), not live text.

#### Hair and head accessories (2026-11-10)

No hair (Tom's preference). Characters are told apart by head accessories instead, drawn on the canvas: quatrefoil clip, bow, headband, fur bun, flower, beanie, bucket hat, sun hat.

Proposed assignments: **Puggle** wears a hair clip in the shape of the brand quatrefoil (ties her to the logo and avoids the Hello Kitty bow); **Mum** a flower; **Nan** reading glasses; **Pop** glasses and a bucket hat. Hats are seasonal and situational for everyone (beanie in winter, sun hat at the beach).

**Cast accessories (draft, applied to the line-up):**

| Character | Signature |
|---|---|
| Puggle | Red quatrefoil clip |
| Pebble | Kewpie curl |
| Quill | None: the spines are the signature |
| Kip | Blue bow |
| Digby | Red beanie |
| Sunny | Sun hat |
| Mum | Flower |
| Dad | None (shorts) |
| Nan | Fur bun and pale blue reading glasses |
| Pop | Round glasses and green bucket hat |

**Pebble's curl:** the current thin curl is lost at small sizes. Options drawn: Kewpie curl, three tufts, spiral, curl with a bow, forehead squiggle. Recommended: the **Kewpie curl**, a thick fur-coloured curl with an outline, after the single topknot of Rose O'Neill's Kewpie dolls (1909).

#### Motion and 3D

- **Rive:** the characters are a handful of flat shapes, so they suit Rive well. Duolingo uses Rive for its characters, with state machines for idle, talking and reacting states and lip sync driven by speech. Puggle needs no lip sync (no mouth); her states are eyes, eyebrows, cheeks, marks, poses and squash and stretch, which keeps the rig small. One rig per species, with garments and accessories as swappable parts, matches the character builder.
- **3D:** Miffy moved to CGI in *Miffy's Adventures Big and Small* (2015, 3 seasons of 26 seven-minute episodes), and a new CGI series has been announced. A 3D Puggle is a later option for animation, AR or toys; the flat 2D drawing stays the master. Simple rounded volumes (head, bill, jumper) would translate well, and plush and vinyl toys are effectively 3D already.

#### Family and ages (Tom, 2026-11-10)

Like Bluey and Bingo, the lead has a younger sibling, so stories can cover topics for both ages. The family mirrors Tom's own: a 2½-year-old in potty training and a 6-month-old on bottles, which is also the app's first household.

| Age | Character | Topics for stories and app moments |
|---|---|---|
| 0–1 | Pebble | Bottles, first foods, sleep, teeth, rolling and crawling, bath time |
| 2–3 | Puggle | Potty training, moving to a big bed, a new baby in the family, sharing, big feelings, the dentist |
| 3–4 | Kip, Digby | Preschool, swimming lessons, making friends, fear of the dark |
| 4–5 | Sunny | Starting school, riding a bike |

Friends can have younger siblings of their own later. Mum, Dad, Nan and Pop complete the platypus family.

Drawn on the canvas: Puggle at 2½; the baby smaller, with a curl on top, a romper and a bottle; Puggle on the potty (the proud pose with sparkles); Puggle at bedtime.

#### Wallpapers, repeats and books

**Wallpapers and repeats** (Nintendo's character wallpapers are the reference). Mocked up: a half-drop grid of friends and shapes; a night repeat of tossed shapes with mono Puggle; Breton-style stripes with friends; a one-colour fabric repeat. Uses: free downloads, a reward for supporters (tip jar), app backgrounds, and fabric for the label.

**Books** (Miffy, Spot, Possum Magic as references). Square board books for 0–3; one short sentence per page; text on the left, one picture on the right; counting, colours, routines, weather; gentle humour for the parent reading aloud. Draft titles: *Puggle at the Beach*, *Koala and the Jacaranda*, *Night Night, Puggle*, *The Wattle Walk*, and a washing-line counting book. Stories can follow the app's moments: bath, bedtime, first steps, the potty, the light rail to the beach.

**Flora:** wattle, gum leaves, banksia, bottlebrush, waratah, jacaranda.
**Everyday places, not famous landmarks:** Hills Hoist, terrace house with iron lace, light rail, lighthouse, ocean pool, surf flags. Generic, Australian, and free to draw.

What to avoid:
- **Aboriginal art styles, motifs, stories and significant places.** Uluru is the clearest case: commercial use of its image requires a permit from Parks Australia, and Anangu ask that some views not be shown.
- **Trademarked landmarks.** The Sydney Opera House's shape is registered as a trade mark and its Trust requires approval for commercial use, so it stays out. Check any other named landmark before drawing it.

**Local context:** Dulwich Hill is within the Inner West Council area, whose traditional custodians are the Gadigal and Wangal peoples of the Eora Nation. Which of the two applies to Dulwich Hill specifically is not settled by the sources found; the Metropolitan Local Aboriginal Land Council is the place to ask. A respectful Acknowledgement of Country on the website and in the books is appropriate; Aboriginal content in the stories would need a proper collaboration.

#### Photos first, characters second

The app is for parents, and it has to earn a place in their day. What a parent wants to see is their own child.

- **Each child is represented by their photo**, with a ring in the child's colour. The colour still does the work of telling entries apart.
- **Easy to keep fresh:** prompt for a new photo on monthly birthdays and milestones, so the app quietly becomes a record of the child growing.
- **A character is the fallback** before a photo is added, and what stands in for the child inside the illustrated scene, widgets and Lock Screen, where a small photo reads poorly.
- Photos stay in the family's iCloud like everything else.

#### The living scene

The home screen header is a scene that changes with what is happening. Each child has a character in it (asleep on a cloud, awake on the hill, in a party hat on their birthday).

| Input | Examples | Source |
|---|---|---|
| Family state | Who is asleep, feeding, awake; how many children | The log |
| Time of day | Dawn, day, dusk, night | Device clock and sunrise/sunset |
| Season | Leaves, snow, blossom; flipped for the southern hemisphere | Date and region |
| Holidays | Opt-in sets per family, since holidays differ by country and belief | Settings |
| Child moments | Birthdays, monthly "birthdays", first tooth, first steps, last nappy | Milestones |

**Build it from layers, not finished pictures.** Sky, weather, ground, props and characters are separate layers combined at runtime. Five times of day, four seasons and a dozen moments would be hundreds of drawings as whole scenes; as layers it is a few dozen parts. This is the decision that keeps the illustration budget sane.

#### Motion (Rive)

- Characters and scene elements are **Rive** files with state machines: inputs such as `asleep`, `timeOfDay`, `celebrating` drive the animation, so one file covers many states.
- **Pull to refresh** is a signature moment: the sun spins, the awake character hops, the cloud bobs while the app syncs with the other phones.
- Other moments worth animating: saving a log (a small acknowledgement, under half a second), a timer starting, a sticker being earned, a milestone.
- Rive has a native iOS runtime. Widgets and Live Activities cannot run it, as far as I know, so those use still frames from the same artwork **[verify]**.
- Respect Reduce Motion: every animation needs a still fallback. Nothing animates at night beyond the minimum.
- Motion must never delay logging. Animation plays after the tap is recorded, not before.

Apps to study (from memory, **[verify]** details): Citymapper (voice, joke transport modes), Duolingo (character cast carried into widgets and icons), Headspace (soft shapes, animation), Gentler Streak (one elegant recurring character), Carrot Weather (personality as the product), Andy Works' (Not Boring) apps (skins as the paid layer), Finch (a companion that grows), How We Feel (quiet, elegant illustration), Pok Pok (hand-made feel for children).

### Brand

- Tone: calm, warm, non-judgemental about feeding and sleep choices, never guilt-inducing.
- Name must work across US/UK/EU/JP/AU/NZ, have an available `.com` or `.app`, and clear trademark search in classes 9 and 42.

### Brand architecture (proposed, 2026-11-10)

One name, used everywhere; the cast grows underneath it, as with Miffy, Bluey and Peppa Pig.

| Where | Name |
|---|---|
| Master brand, character, trademark | **Puggle** |
| App | **Puggle**, with an App Store subtitle that explains it (e.g. "Baby and family tracker") |
| Clothing label | **Puggle** on the tag |
| Books and any animation | **Puggle and Friends** as the series name (Miffy's TV series was *Miffy and Friends*) |
| Company | **Puggle & Co.** as the legal and trading name |

Rejected: Puggle Kids (sounds like a clothing size range and dates as children grow); Puggle & Kip (fixes the cast too early and splits attention). A single-word mark is also the simplest to register and protect.

### Logo variants and applications (2026-11-10)

On the canvas: A wordmark with a quatrefoil full stop; B stacked face over wordmark; C face in the blossom badge; D pill with face and wordmark; E scallop awning; F monogram "p" with quatrefoil; G line face in a roundel (stamps, embroidery); H woven label with line face and wordmark; I woven tab, face only (sleeves, socks). In one-colour versions the bill is filled solid so the face never reads as a frowning mouth.

Clothing mock-ups: tees (face and wordmark; friends repeat; Breton stripes with a woven tab), onesies (line-face repeat; shapes repeat), bucket hat in a shapes print, beanie with a woven tab, socks with the face at the ankle.

### Palette and type (draft, 2026-11-10)

| Group | Tokens |
|---|---|
| Base | Ink #3A2A20, Paper #FBF6E9, Sand #F2ECDD, Night #1B2440, Moon #F3E0B8 |
| Brights (fills) | Wattle #F4BE2C, Harbour #2A62B8, Waratah #E5553B, Gum #3C9A5F, Banksia #B8861B |
| Soft fields (child colours, backgrounds) | Sky #BFD9F5, Shell #F3D9C9, Mint #CFE5D2, Sun #F4E7B0 |
| Puggle | Fur #8A5A3C, Bill #6E7F8D, Blush #EE9C88, Stitch #C24A36 |

Rules: text is Ink on light colours, Paper or Moon on Night. Waratah, Gum, Bill and Stitch pass contrast only for large text, so they are fills, never small text. Each child takes one soft field as their colour. Contrast values are on the canvas sheet. Banksia (added 15 November 2026) is Wattle after dark: the colour inside the activity icons in dark mode, where Wattle is too bright beside a pale line. At night it deepens to #8F6A18.

Type: Bricolage Grotesque ExtraBold for the logotype, display and titles; the iOS system font for headline, body and caption so Dynamic Type works. Components: chunky outlined buttons with a hard Ink shadow; soft rounded chips in the child's colour.

### Name shortlist (2026-11-10, resolved: Puggle)

Checked only with one App Store-oriented web search each. No trademark or domain search has been done.

| Name | Why | Against | Quick check |
|---|---|---|---|
| **Ducklings** | A row of ducklings behind a parent: several children, one adult keeping them together. "Ducks in a row" also means being organised. Affectionate, and gives the illustration a natural cast | More playful than premium; needs elegant execution | No app of this name found |
| **Goslings** | Goslings imprint on a parent and follow in a line. Slightly more grown-up than Ducklings | Many people will think of the actor first | No app of this name found |
| **Cygnet** | A baby swan. The most elegant option; fits the premium night look | Hard to spell and say for some | No app of this name found |
| **Fawn** | Gentle, short, elegant | Singular; "to fawn" means to flatter | No app of this name found |
| **Peapod** | "Peas in a pod": siblings and twins, snug together. Warm, character-friendly | A US grocery delivery brand uses the name (from memory, **[verify]**) | No baby app of this name found |
| **Poppet** | British term of endearment for a small child | Singular; little meaning outside the UK, AU and NZ | No app of this name found |
| **Small Hours** | The time parents are awake. Also "the hours of the small ones". Fits the premium night look | Suggests a night-only app. Same idiom as an existing app, Wee Hours | No app of this name found |
| **Brood** | A family of young. One syllable, distinctive | "Brooding" has a gloomy sense | No app of this name found |
| **Fledge** | Growing up through stages | Less warm; easily misheard | No app of this name found |
| ~~Handful~~ | | **Rejected by Tom:** used when children are being naughty; negative connotation | |
| ~~Little Wins~~ | | **Taken:** "Little Wins: Celebrate Today" and a "LittleWins" family routines app exist | Exists |
| ~~Joey~~ | | **Taken:** a baby tracker called Joey exists (possibly now archived), plus an older Joey baby journal | Exists |
| ~~Waddle~~ | | **Taken:** Waddle - Parenting Copilot | Exists |
| ~~Piglet, Owlet, Cub~~ | | Piglet is a well-known Disney character; Owlet is a baby monitor brand; Cub names are crowded (CubTrack, Cubtale) | From memory and earlier searches |
| ~~Wee Hours~~ | | **Taken:** "Wee Hours – Baby Tracker" is a free, native SwiftUI tracker with a dark night interface by a solo parent-developer. Worth studying as a direct competitor | Exists on the App Store |

### Future option: a shared brand with a childrenswear label

Tom's wife, a fashion designer, plans a kids' clothing range and was considering the name **Puggle** (a baby echidna or platypus). The app and the label could share one name and one illustrated world.

- **What links them:** the characters. The same cast appears in the app's scenes and as prints on clothes. Both sell to parents of 0–5s.
- **What the app could offer the label:** an audience; opt-in size prompts from the child's logged measurements; milestone moments (first birthday); a tag code on a garment that unlocks a matching theme or icon.
- **What the label could offer the app:** revenue beyond tips and themes, and a physical presence. Physical goods sold in an iOS app do not go through in-app purchase **[verify]**.
- **Guardrails:** no shop inside the family's data, no use of a child's data for marketing without explicit opt-in, and nothing leaves the device. One clearly marked place in the app, not banners.
- **Not in v1.** Keep the option open cheaply: choose one name that works for both, check trademarks in both software and clothing classes, and secure the domain and handles together.
- **Name check so far:** one web search each found no childrenswear brand and no App Store app called Puggle. Search results are dominated by the pug-beagle dog cross, which is what many people outside Australia will think of. No trademark search done.

#### Fashion references (Tom's wife)

Oliver Bonas, Gorman, Gorman Kids, Next Kids, JoJo Maman Bébé, Caramel. Characterised from memory, **[verify]** before quoting.

- **Themes as collections.** Fashion works in seasonal drops. A theme could launch with a clothing collection and share its print and palette.
- **Guest artists.** Gorman is known for artist collaborations; the equivalent is guest-illustrator themes, credited by name.
- **Print as identity.** A repeat pattern, not a logo, is what makes these brands recognisable. The app's scenes and backgrounds can be built from the same patterns that go on fabric.
- **Quiet base, one loud moment.** Caramel's muted palette for the app's structure; Gorman-level colour reserved for the scene and the child's photo.
- **Naming.** None of these names describes babies. They are personal names, a phrase and a soft noun, which age better than descriptive or cute names.

### Logotype (exploring, 2026-11-10)

Brief from Tom: bold, blocky, current. Six free Google Fonts tried on the mockup canvas: Bagel Fat One, Dela Gothic One, Rubik Mono One, Climate Crisis, Bricolage Grotesque ExtraBold, Gasoek One.

- **Chosen (Tom, 2026-11-10): E, Bricolage Grotesque ExtraBold, lowercase.** Legible, quirky, still sophisticated. Earlier shortlist was A Bagel Fat One, D Climate Crisis, E, F Gasoek One.
- Refinements on the canvas: E1 as set; E2 condensed (75% width, more fashion-label, suits the woven label); E3 the double g picked out in an accent colour.
- Type system: Bricolage Grotesque for the logotype and headlines; the iOS system font for interface text so Dynamic Type works.
- Whichever is chosen is a starting point: the final wordmark should be redrawn (spacing, the double g, perhaps a bill or tail detail) so it is ownable, and the font licence checked for logo and trademark use (Google Fonts are under the Open Font License **[verify for each]**).

### Website (Vercel)

Landing page, pricing, privacy promise, help centre, press kit, web view for invite links, status page.

### Support

In-app contact with diagnostics attached, searchable help centre, public roadmap/feedback board, TestFlight and Play beta channels. Apollo's lesson: a visible, responsive developer is a marketing asset.

### Localisation

English (US/UK/AU/NZ variants) at launch, then Japanese, German, French, Spanish. Metric/imperial and date formats per locale from day one.

## 11. Roadmap

Built for two people. Each step ends with something usable.

| Step | Outcome |
|---|---|
| 1. Teardown | Tom lists what annoyed him in the apps he tried; we test the top five with two child profiles and write down the specific failures |
| 2. Core flows | Tom designs the family timeline, log sheet and timers. Claude runs the CloudKit sharing spike in parallel |
| 3. Household build | Shaped by Tom's two children. **Baby (6 mo):** bottle feeds with volume, sleep, nappies, first solids. **Toddler (2.5 y):** potty attempts, successes and accidents, naps and night sleep. Both on one family timeline, with concurrent timers and partner sharing. Installed on the family's phones via TestFlight. No paywall, no polish |
| 4. Live with it | Two to four weeks of real use. Fix what grates. This is where the product gets good |
| 5. Native surfaces | Live Activities, widgets, Siri/Shortcuts, night mode |
| 6. Growth and stages | Measurements with WHO charts, milestones, breastfeeding timers, pumping, allergen checklist, health log |
| 7. Beta | 20–50 outside families (include twin parents). Add the tip jar. Decide what, if anything, goes in Pro. Illustration commissioned |
| 8. Launch | App Store, English-speaking regions first. Website live |
| Later | Apple Watch, region packs for UK/AU/NZ/US schedules, Japan and EU, Android |

I have left out durations. They depend on how many hours a week Tom has, and I would rather set them after step 3 shows our real pace.

## 12. Decisions

**Settled**
- Team is Tom and Claude; indie scale; start small.
- Free app with a tip jar; one-off Pro unlock for themes, icons and extras later; no subscription.
- iOS only for v1; Core Data with CloudKit; household is all-Apple; Tom has a Mac with Xcode.
- Name: Puggle (app, character, label); Puggle and Friends (stories); Puggle & Co. (company).
- App look: Refined Puggle (§6); line icons at 1.4 pt with one accent; app name only on splash, icon and Help.
- Characters, cast, expression and accessory rules as summarised at the top.
- Twins and several children are a design target; first build is driven by a bottle-fed 6-month-old and a potty-training 2½-year-old.

**Open**
1. **Apple Developer account** ($99/yr): needed for CloudKit and TestFlight.
2. **Pebble's name** (he is a boy: decided 14 November 2026), and whether Quill stays a friend.
3. **Pro price** and contents (themes, icons, extras).
4. **Potty training method** (timed sits, child-led, a three-day method): changes what is worth logging and reminding.
5. **Today layout:** calm list or cards (both on the canvas).
6. **Trademark and domain checks** for Puggle in software, clothing, books and toys.

## 13. Not yet accounted for (2026-11-10)

**Product and app**
- Core screens redone in Refined Puggle (Today as list and as cards, bottle sheet, import, onboarding, splash). Still to do: potty, sleep timer, history, Lock Screen and widgets in the refined style.
- Palette and type drafted (§10); still to do: a design system file with spacing, radius and component specs.
- Onboarding: intro screens drafted (§6); setup steps still to design.
- Notifications and reminders: what, when, tone, and how they stay quiet at night.
- Empty states, errors, settings, export and account deletion screens.
- Accessibility pass: contrast of the palette, VoiceOver labels for characters, Reduce Motion fallbacks.
- How the characters age with the child, and how a family with three children or twins is shown.

**Characters and world**
- A character bible: personalities, likes, catchphrases, rules of what each will and won't do.
- Mum, Dad, Nan and Pop not drawn; Pebble's name not confirmed (he is a boy: decided 14 November 2026).
- Family diversity: single parents, two mums or two dads, grandparents raising children, disability, different feeding choices.
- A prop library and a scene kit (backyard, beach, bedroom, bathroom) built from the flora and places.
- Production: master vector files, Rive rig, export sizes, animation principles.

**Business and legal**
- A company structure, and agreement between Tom and his wife on who owns the characters and brand (IP assignment).
- Trademark searches and filings for "Puggle" and the logotype in software, clothing, books and toys classes, in Australia first; domain and social handles.
- Apple Developer account as an organisation, not an individual, if a company is formed.
- Privacy policy and terms; children's health data rules for each launch region.
- Clothing: Australian mandatory standards for children's products (for example nightwear flammability labelling and small parts), sizing, manufacturing and sourcing.
- Books: self-publish or approach a publisher; board-book safety for under-threes.
- Budget and time: hours per week, and what is paid for (illustration help, legal, trademarks).

**Go to market**
- Website, App Store listing, screenshots and preview, launch plan, beta families (including twin parents).
- Support, feedback and roadmap channel.

### App Store launch checklist (added 2026-11-11)

What sits under the headings above, written while getting the first build running on the Mac. Items marked **[verify]** have not been checked against current rules.

**Decide early (most likely to cause rework)**
- **Health data in iCloud.** App Review guideline 5.1.3 says apps may not store personal health information in iCloud. Many baby trackers sync through CloudKit, so it appears to be tolerated, but how Apple applies it to feed and nappy logs is unchecked **[verify]**. Settle this before the design rests on CloudKit.
- **Individual or organisation developer account.** The seller name on the listing is Tom's personal name unless we enrol as a company, which needs a legal entity and a D-U-N-S number. Switching later is slow.
- **CloudKit production schema.** The schema is deployed to Production before release; after that fields can be added but never removed or renamed. The data model must be settled by beta.
- **Reserve the name.** Creating the app record in App Store Connect holds "Puggle" on the store. Needs the developer account.

**Apple's required paperwork**
- Privacy policy URL and support URL, both live before review.
- Privacy labels, age rating questionnaire, privacy manifest file (`PrivacyInfo.xcprivacy`), export-compliance flag (`ITSAppUsesNonExemptEncryption`).
- For the tip jar and Pro: Paid Apps agreement, bank and tax forms, a Restore Purchases button, and the Small Business Program (15% commission instead of 30%).
- If we sell in the EU, trader contact details are shown publicly on the listing **[verify]**.
- A real app icon, and screenshots at the required sizes.

**Emailing people**
- With no accounts we hold no user email addresses. That is the privacy story, and it means we cannot announce anything to users directly.
- A `support@` mailbox on our own domain, with SPF, DKIM and DMARC set up.
- An opt-in newsletter on the website for launch and update news. Australia's Spam Act requires consent and an unsubscribe link.
- In-app "Contact us" that opens a pre-filled email with app version and diagnostics. No server needed.

**Security**
- CloudKit data is encrypted, but not end-to-end by default; sensitive fields can be marked for it **[verify which fields]**.
- Share links: invitations should work only for the invited person, not anyone holding the link. Add a way to remove a caregiver.
- Data loss is the realistic risk, more than theft: export, soft deletes, and migration tests.
- A "delete everything" option, and optionally a Face ID lock.
- Crash reports from Apple's own tools, so the "no third-party SDKs" promise holds.

**Help**
- A sync status screen ("last synced", iCloud signed in or not). "My partner can't see the data" will be the top support request.
- A short FAQ on the website, linked from the in-app Help screen.
- A "not medical advice" line wherever insights or growth charts appear (see §7, the regulatory line).

**Website**
- Domain, landing page, privacy policy, terms (Apple's standard licence can stand in), support page, press kit.
- The web view for invite links listed in §10 may not be needed: CloudKit share links are Apple's own.

**Legal (an hour with a lawyer)**
- Children's and health data rules in each launch country. Australia's children's privacy code was still being finalised at the time of writing **[verify]**.
- The trade mark search and the IP agreement already listed above.

## Sources

Competitors and pricing
- [Huckleberry Plus FAQ](https://huckleberrycare.com/huckleberry-plus-faq) · [SweetSpot membership announcement](https://huckleberrycare.com/huckleberry-plus-announcement)
- [Huckleberry review 2026, HealthAppInsider](https://www.healthappinsider.com/en/parenting/huckleberry-app-review) · [RootWise review](https://www.rootwise.app/en/huckleberry-review/) · [Pebbi pricing comparison](https://pebbi.co/blog/baby-tracker-pricing-comparison-2026)
- [Baby apps ranked 2026, Unstar](https://unstar.app/blog/huckleberry-baby-tracker-sprout-glow-baby-daybook-baby-tracker-apps-ranked-2026)
- [Nanit Insights plans](https://support.nanit.com/hc/en-us/articles/4406381421975-What-is-the-difference-between-the-different-Nanit-Insights-plans) · [Nanit pricing](https://www.nanit.com/pricing)
- Twin apps: [DoubleLoving](https://mwm.ai/apps/doubleloving/6761315506) · [Multibaby](https://mwm.ai/apps/multibaby-two-baby-tracker/6747767694) · [Twiniversity](https://apps.apple.com/app/id1572683514)

Official content
- [WHO weight-for-age standards](https://www.who.int/childgrowth/standards/weight_for_age/en/)
- [CDC Learn the Signs. Act Early. overview](https://www.cdc.gov/autism/media/pdfs/LTASE-program-one-pager-P.pdf)
- [NHS syndicated content APIs](https://api.gov.uk/nd/nhs-syndicated-content-rest-apis/) · [NHS content not licensed for reuse](https://www.nhs.uk/our-policies/terms-and-conditions/content-not-licensed-for-re-use/)
- [RCPCH Digital Growth Charts](https://www.rcpch.ac.uk/resources/growth-charts/digital/about) · [Growth references](https://growth.rcpch.ac.uk/clinician/growth-references/)
- [Raising Children Network content reuse FAQ](https://raisingchildren.net.au/about-us/media/FAQs-about-content-reuse)
- [NZ Well Child Tamariki Ora My Health Book](https://healthed.govt.nz/cdn/shop/files/he7012-well_child_full_jun_25_5.0_web_0.pdf)
- Japan electronic handbook: [MHLW material](https://www.mhlw.go.jp/content/10901000/001648075.pdf) · [Tokyo pilot](https://www.metro.tokyo.lg.jp/information/press/2026/01/2026011519)

Privacy and technical
- [FTC Health Breach Notification Rule](https://www.ftc.gov/system/files/ftc_gov/pdf/p205405healthbreachnotificationrule.pdf) · [Premom settlement summary](https://www.clym.io/regulations/ftc-settles-charges-for-misuse-of-health-information)
- [PowerSync and Supabase](https://supabase.com/partners/powersync)

**Family heap: Puggle stays put (2026-11-14).** On the last first-run screen she used to follow whichever shape was highest, including one being dragged or thrown, so she was flicked about the screen. Now she stands only on a shape at rest, the shape she is on cannot be picked up, she keeps her shape unless another is clearly higher, and a change of shape is a soft step across. Her feet sit on the shape's real top edge, so she no longer hovers over a pill or a scallop.

**Backyard sky: bubbles and leaves (2026-11-14).** Pulled down, the bubbles used to fade out at the top of a small box, so they stopped part-way up the sky. A second set now carries on from there at a steady pace and leaves by the top of the screen, about one for every 60 points of sky. Dandelion seeds are for spring and summer only; in autumn and winter the third surprise is leaves on the wind, flat and in the brand's warm colours.

**Start sleep for both: removed (2026-11-14).** Tom: both children sleeping at the same time is rare, and pressing two Start sleep buttons is not hard. The pill under the child cards, and its "Both woke up" twin, are gone from Today. Five placements were mocked up first (`docs/previews/sleep-for-both/`) and none was taken up.

**Arms that bend at the elbow (2026-11-14, built for the whole cast).** Every arm is cut in two at the middle of its curve, so the forearm turns about an elbow. At rest it draws exactly as before. One arm, one outline: four parts per arm in this order: `arm-left` (upper arm's outline, turns at the shoulder), `forearm-left` (forearm's outline, turns at the elbow, carried by the arm), `arm-left-top` (upper arm's colour), `forearm-left-top` (forearm's colour, cuff and hand). Mittens, the raincoat's sleeve and the pyjamas' sleeve go with the forearm. A second copy of each forearm is drawn after the head and shown only while a move sets `arms=front`; that is the one way hands come in front of a face. A part's `when` can now need two things: `outfit=rain&arms=front`. Made by `app/tools/bend_arms.py` (run it for Puggle; `make_cast_rigs.py` calls it for everyone else).
- **Moves, worked out for each character's own shoulders and arm length:** `greet` is now a wave from the elbow (upper arm up and held, forearm waving; a grown-up's hand ends beside the head, clear of it). `oh`: a small start, hands to cheeks, clear of the bill, eyes wide. `read`: a book held open at the chest, eyes down, a page turned every seven seconds, round until `stop("read")`; everyone but Pebble. `hug`: her rabbit, a squeeze and a sway; Puggle only.
- These three have `exact: true`, so the night's half-size movement does not leave hands short of the cheeks or the book.
- **Not yet wired in:** nothing in the app plays `oh`, `read` or `hug` yet. Only the new wave is live. To decide: when each happens (reading in the living room or at bedtime, the rabbit at bedtime, "oh" for a surprise).
- Sheet: `docs/previews/bending-arms.png`. In motion: `docs/previews/refinements/bending-arms.mp4` (the first part of "-debugAnimTest 1").

**Switches: back to the standard iOS one (Tom, 2026-11-14).** The app's own switch (ink track, paper knob with a tick) is removed. Every switch is now the system one in its usual green; the green is set explicitly because the app's ink tint would otherwise turn it brown. Known cost: in the night look the green track and white knob are brighter than everything else on the screen.

**Bubbles are not for the sky (Tom, 2026-11-14).** The bubbles in the pulled-down backyard sky are removed: loose bubbles with nobody making them looked random, and the set that rose off the top moved oddly as the page scrolled. Bubbles are kept for when Puggle or a friend is making them (not built). In their place in the backyard sky: a red balloon that got away, drifting with its string. `docs/previews/backyard-sky.png`.

**Grown-ups hold a book lower (Tom, 2026-11-14).** With the book at the chest a grown-up's long arms stuck out wide at the elbows. The book is now held where the hands rest at about four fifths of the arm's reach below the shoulder: at the tummy for Mum, Dad, Nan and Pop, elbows in; unchanged for the children (`book_drop` in `app/tools/bend_arms.py`).

**Puggle makes bubbles (2026-11-14, built).** A bubble wand in her right hand (part `wand`, on the forearm, under the hand), swept slowly up and down with her eyes on it; move `bubbles`, round until stopped. No blowing, so no mouth is needed: the bubbles come off the wand as it moves. Kip, Quill, Digby and Sunny have the wand and the move too; the grown-ups and Pebble do not.
- **When:** on Today, in the backyard, outdoors by day, in fine weather (no coat or scarf), with no child asleep and Reduce Motion off. She starts 7 seconds after the scene appears, makes bubbles for 10 seconds, then again every 35 to 60 seconds. A tap, a log, a walk or falling asleep puts the wand away at once.
- **The bubbles** rise from above the wand only while she is making them (`controller.makingBubbles`), and fade in and out.
- A rig with something held out to the side has `sideroom`, and `RigView` now draws it on a wider surface so the wand is not cut off at her edge. Whether a companion has an umbrella up is now read from the `umbrella` part, not from `sideroom`.
- For checking: `-uitest 1 -debugScene 2 -debugHour 13 -debugWeather clear -debugBubbles 1` (bubbles after 2.5 seconds; wake Ollie first, as a sleeping child keeps her indoors).
- Not built: a friend making bubbles on Today (they have the move; nothing plays it).
- `docs/previews/puggle-making-bubbles.png`; poses on `docs/previews/bending-arms.png`.

**Grey for Nan and Pop (2026-11-14, open).** Tom asked whether Nan's curls and Pop's tufts should have grey streaks. Four options on `docs/previews/grey-hair.png`: A as now, B a few streaks, C salt and pepper, D all grey. Nothing built. Tom chose salt and pepper and asked how to blend it in better; four ways on `docs/previews/grey-blend.png`: 1 a softer colour, 2 tapered locks in two tones that follow the curls (suggested), 3 swept up from the brow (Pop: grey at the tips), 4 faded hair with lighter locks. Tom then asked for short dashes, as Bandit's and Chilli's speckled patches are drawn in Bluey (reference looked at on bluey.tv/characters/bandit; studied, not copied). Three dash versions on `docs/previews/grey-dashes.png`: 5 grey-brown, 6 silver, 7 two tones thinning down from the crown (Pop: onto his temples). Tom was unsure and asked for other references. Seen on bluey.tv/characters/nana: Bluey's Nana is her son's colouring made paler and greyer all over, with the same dashes and half-moon glasses; her age is in the whole coat, not in streaks. Four more on `docs/previews/grey-others.png`, with a row beside Mum and Dad at app size: 8 greyer fur all over, 9 greyer fur with dashes (suggested), 10 pale round the bill, 11 pale round the bill with dashes. Tom liked 8 and 9 but not so pale ("we don't want them to look sickly"), and asked for the edge line to be lightened with the fur. Two warmer steps on `docs/previews/grey-warm.png`, each plain and with dashes: A fur `#8F644A` with line `#6B4833`; B fur `#946E56` with line `#73523E` (the family's are `#8A5A3C` and `#5E3A24`).

**Nan and Pop are going grey (Tom, 2026-11-14, built).** Chosen after the option sheets (`grey-hair`, `grey-blend`, `grey-dashes`, `grey-others`, `grey-warm` in `docs/previews/`):
- **Fur:** the family's brown a little lighter and softer but still warm, so they look older and not unwell: `#946E56`, with its edge line lightened to match, `#73523E` (the family's are `#8A5A3C` and `#5E3A24`). Everywhere they have fur: head, hair, hands, tail and legs.
- **Dashes:** short grey marks through the hair in two tones, grey-brown `#B79F8A` and silver `#D6CDBE`, fanned out from the middle of the head and thinning as they go down. On Nan they are evenly spaced in staggered rows and all much the same length, as a speckled coat is drawn; only the way each one leans is varied (a fixed seed, so she is the same every time). Tom: "They could still be evenly spaced, like in Bluey, but I think the directions could be randomised a bit more." An unevenly scattered version was tried first and was not what he meant. On Pop: three along each cheek tuft and three on each temple, under the brim.
- Only the grandparents have them. Made by `older` in `app/tools/make_cast_rigs.py`. Sheet: `docs/previews/going-grey.png`.

**Glasses and sunglasses (2026-11-14, open).** Tom: Nan's glasses could have no glass in them (Bluey's Nana has none), in red, with Pop's in green; try other shapes; and sunglasses that anyone could wear in summer or hot scenes and in the books. Mocked up, nothing built:
- `docs/previews/glasses-frames.png`: Nan in red with no glass (A round, B half-moon, C oval, D cat-eye, E soft square) and Pop in green (A round, B half-moon, C oval, E soft square, and A with a thicker frame). Thin frames nearly vanish at app size.
- `docs/previews/sunglasses.png`: three ways, because the rule is that glasses never hide the eyes and the eyes carry the feeling: 1 dark lenses (eyes hidden), 2 tinted lenses with the eyes showing through (drawn under the eyes), 3 pushed up on the forehead. Frames in each character's own accent colour.

**Nan's and Pop's glasses (Tom, 2026-11-14, built).** Nan's are red half-moons, flat across the top and round below, resting on her bill so her eyes look over them; the bridge sits above her nostrils. Pop's are green and round, round his eyes. Neither has glass in it, and the frame is thick enough to read when small (6.5). The colours are one step off the brand's (`#E5543B`, `#3C9B5F`) so that a garment's colour swap never repaints the glasses. `spectacles` in `app/tools/make_cast_rigs.py`. (Round red frames were built on Nan first by mistake: Tom's "I like A with the dark lenses" was about the sunglasses.) Options sheet: `docs/previews/glasses-frames.png`.

**Sunglasses styles (2026-11-14, open).** Tom prefers round frames with dark lenses to tinted ("I like A I think with the dark lenses. The tinted is a bit odd") and asked for other styles, such as aviators with a mirror finish. Six on `docs/previews/sunglasses-styles.png`, across eight of the cast: round dark, aviator mirror (thin metal frame, flat silver lens with two glints), aviator dark, round mirror, soft square dark, hearts dark. Nothing built. Dark and mirrored lenses both hide the eyes, which sets aside "glasses never hide the eyes" for sunglasses; to settle: when they are worn and whether she takes them off to react. Tom then showed a reference (a sticker of Bingo from Bluey in oversized sunglasses): far too big for the face, a heavy bar across the brow with no rim below, and lenses in two flat bands, darker above and lighter below. Five of our own in that spirit on `docs/previews/sunglasses-big.png`: sunset lenses with the bar in each character's own colour, night lenses, mirror lenses with a silver bar, big mirrored aviators, and sea lenses with a wattle bar.

**Pop's everyday outfit: a shirt and chinos (Tom, 2026-11-14, built).** His long cardigan read as a dress. It is replaced by a button-up shirt tucked into chinos with a belt: the shirt in the garment's colour with its own collar, breast pocket, placket and three buttons; the belt in the trim colour; the chinos always sand (`#D3BE97`), which no colour swap touches. Four colour pairs as before (shirt and belt change, chinos stay). The trouser legs swing with his legs like the other trousers. His other two outfits (waistcoat, diamond jumper) are unchanged. Nan keeps her cardigan.

**Trousers: a rounded seat (Tom, 2026-11-14, built).** The hips were a box wider than the legs, which left a sharp corner sticking out each side at the bottom of the bum. The seat now curves in to meet the legs. All trousers: Pop's chinos, waistcoat and jumper outfits, Dad's jumper outfit and overalls, Mum's trousers. `docs/previews/trousers-rounded-seat.png`.

**Glasses colours (2026-11-14, open).** Tom wondered whether Nan's and Pop's frames should contrast with their own colours, or swap (Pop red, Nan green). Four options against every colour their clothes come in, on `docs/previews/glasses-colours.png`: A as built (Nan red, Pop green), B swapped, C Nan wattle and Pop red (suggested), D Nan harbour blue and Pop wattle. Nothing changed in the rigs.

**Glasses colours: decided (Tom, 2026-11-14, built).** Nan's half-moons are wattle yellow, Pop's round frames are red (option C). Yellow reads best on brown fur at small size and is none of her coat colours; red is the opposite of his green hat. In the rigs as `#F4BD2C` and `#E5543B`.

**Keep every variant: a Character Builder may come to Play (Tom, 2026-11-14).** Tom: "it's good to keep all the variants and options, as we may also add a Character Builder into the play section, so they could select different outfits and accessories". So options that were not chosen are kept, not deleted, and new work should be made as parts that can be switched, not baked into one drawing. What exists today, and where:
- **Outfits, built and switchable:** three per grown-up and up to three per friend, each in four colour pairs (`dressed`, `PAIRS` and the `-variant` rigs from `app/tools/make_cast_rigs.py`; `Rig.wardrobe.looks`). Weather things by `outfit`: scarf, beanie or earmuffs and mittens; raincoat, rain hat or umbrella; sun hat, parasol, zinc; pyjamas; `bare` for hats off.
- **Things held, built:** book, bubble wand, Puggle's rabbit, Pebble's bottle and dummy, umbrellas (`holding=…` and `outfit`).
- **Hair, drawn as options only:** the parents' and grandparents' hair sheets, Nan's other hair, Pebble's curl variants, Puggle's tuft options (`RefinementSheets.swift`; `docs/previews/parent-hair.png`, `nan-hair.png`, `pebble-curl.png`, `refinements/refine-9-tuft-options.png`).
- **Glasses, drawn as options only:** frame shapes round, half-moon, oval, cat-eye, soft square; any frame colour; with or without glass (`glassesOptions`, `glassesColours`; `docs/previews/glasses-frames.png`, `glasses-colours.png`).
- **Sunglasses, drawn as options only:** round, aviator, soft square and hearts with dark or mirror lenses; tinted; pushed up; and the big two-tone pairs with a brow bar in five colourings (`docs/previews/sunglasses.png`, `sunglasses-styles.png`, `sunglasses-big.png`).
- **Grey, drawn as options only:** streaks, locks, dashes, greyer fur in three steps, a pale muzzle (`greyHair`; `docs/previews/grey-*.png`).
The options that are only on sheets live in debug code. Before a builder, each needs to become a part in the rig files with a `when` of its own.

**Sunglasses (Tom, 2026-11-14, built for the whole cast).** Thirteen styles, each a part of its own in every rig, shown while the face has `shades=<style>` (`none` for no sunglasses). Made by `app/tools/sunglasses.py` (run it for Puggle; `make_cast_rigs.py` calls it for everyone else).
- **Ordinary size**, a little bigger than a pair of spectacles (Tom: "slightly bigger, but not as big as page 3"): `round-dark` (the default), `aviator-mirror`, `aviator-dark`, `round-mirror`, `square-dark`, `hearts-dark`, `flowers-dark` (five petals in the frame's colour round a dark lens; added at Tom's request), `round-tinted` (amber, eyes showing through).
- **Big**, after the reference Tom showed: `big-sunset`, `big-night`, `big-mirror`, `big-aviator`, `big-sea`. A heavy bar across the brow, no rim below, lenses in two flat bands.
- **Colours:** frames in each character's accent colour unless the style has its own (metal, gold, wattle). Every colour is one step off the brand's so a garment's colour swap never repaints them.
- **Eyes come first.** Dark and mirrored lenses hide the eyes, which sets aside "glasses never hide the eyes" for sunglasses only. So each pair has a `lift`: it slides up onto the forehead (44 for ordinary pairs, 52 for big ones, far enough to clear raised eyebrows) whenever her eyes have something to say: a reaction, a feeling (shy), following a finger, or sleep. A move that goes round (walking, reading, bubbles) leaves them down. They are drawn over the whole face, so eyes, eyebrows and shy cheeks all stay behind the glasses (Tom: "Let's make sure facial features stay behind the glasses"), and under hats. In the friends' and family's drawings the closed eyes are brought forward to sit with the eyes for this. The one exception is `round-tinted`, which is under the eyes by design.
- **When:** on Today, anyone dressed for the heat (`outfit == "sun"`) wears `round-dark`, Puggle and whoever is with her, along with their sun hat, zinc or parasol. `Shades.forOutfit` in `Weather.swift`; passed down as `\.shades`. Nan's and Pop's own glasses come off when a pair goes on.
- **For checking:** `-debugShades big-sunset` puts any pair on whatever the weather; `-debugWeather hot` for a hot day.
- Not built: choosing a pair (the Character Builder), and sunglasses in the books.
- Sheets: `docs/previews/sunglasses-built.png` (every style on everyone, in the heat, and pushed up), `sunglasses-on-today.png`.

**First-run demo: no banner (Tom, 2026-11-14).** The yellow "Demo. Nothing here is kept." banner is removed from the first-run demo while the flow is being refined; Tom found it distracting. A small faint cross in the bottom-left corner, below the main button, closes the demo. The current flow as built is on `docs/previews/onboarding/current-flow-1.png` and `current-flow-2.png`.

**First run, revised (2026-11-14, mock-up, open).** Tom asked to revisit the flow and to show more of the features, before setup. `docs/previews/onboarding/revised.html` and `revised.png`, made from real screenshots of the build. Proposal: welcome (plus "Takes a minute. No account." and the invite route always visible); five feature pages before any question, each with a different scene and companion and a real piece of the app (logging, every child on one screen, everyone who helps, the week at a glance, quiet at night and private); then setup as now with a strip of scene over each question and short questions as headings; the heap as the finish. One progress bar for the pages and one for setup; Skip on every page. Left for later tips on Today: Siri and widgets, medicine reminders, Play. Nothing built. Tom then said the headings and text were jumping all over the place between pages. Reworked on one skeleton for every page, feature and setup alike: scene, progress, heading (always two lines, from the same height), text (two lines of room), the piece of the app or the fields (always below the words), button. Only the welcome and the heap have their own layout. Reference looked at: Duolingo's first run (in a UXCam round-up), which keeps mascot, question and button in the same spots on every screen. Tom then: no profile button in first run, so Skip goes top right in its place and the progress bar runs the full width; headings in SF Rounded (heavy). The mock-up shows both. To settle when built: whether SF Rounded is for first-run headings only or replaces the display font everywhere. Tom then asked for the copy to follow the tone of voice, with no widows or orphans and no AI tells. Rewritten to `docs/writing-guide.md`: one message a page, no "we", no "should", buttons start with a verb ("Continue", not "Next"), no slogans or paired opposites. Headings are two lines broken by hand; body text keeps its last words together.

| Page | Heading | Text |
|---|---|---|
| 1 | Log the day / in a tap or two | Feeds, sleeps, nappies and the potty, with one hand. |
| 2 | Every child / on one screen | A baby and a toddler side by side, each with their own sleep timer. |
| 3 | Share the day / with your family | Invite a partner, a grandparent or a carer. You choose what each can do. |
| 4 | Look back / over the week | Totals and patterns for each child, whenever you want them. |
| 5 | Your entries / stay private | Kept on this iPhone and in your iCloud. (Below: No account, no email or password to set up. No ads, nothing is sold or shared. See how your data is kept.) |
| 6 | Who's logging / on this iPhone? | Your name shows beside what you log. |
| 7 | Add your / first child | Their age sets what shows on Today. |
| 8 | Anyone else / to add? | Twins and siblings share one Today. |

Welcome: "It takes about a minute." with "Join with an invite" and "Look around first". When built in SwiftUI the line breaks need the same care: a hand break in each heading and non-breaking spaces before the last words of the text, checked at the larger text sizes.

**First run: scenes or patterns (2026-11-14, mock-up, open).** Tom: the pages cram a scene and a piece of the app into the same space; scenes could be backgrounds, or the repeat patterns could go behind the pieces. `docs/previews/onboarding/backgrounds.html` and `backgrounds.png`: one page five ways (A scene and piece as before, B tone-on-tone soft shapes, C the same with the cast as round portrait badges, D bright shapes, E the scene as a background), then all five pages as C, which is the suggestion: a soft field per page (Sun, Sky, Shell, Mint, Night) with a repeat of the brand's soft shapes, the piece of the app as the one picture, portrait badges on the panel's lower edge, then progress, heading, text and button. Scenes stay for the welcome and for Today. Nothing built.

**Repeat patterns (Tom, 2026-11-14, first solid pass).** Tom chose shapes only (option B) for the first-run pages and asked for a proper pass on the repeats. Seven patterns made from the brand's eight soft shapes by `docs/tools/make_patterns.py`, each one seamless tile, tone on tone (a soft field, shapes a little darker, darker again, or lighter), in six colourways (Sun, Sky, Shell, Mint, Night, Sand): **Toss** (pebbles and quatrefoils in three sizes, turned every way), **Pills** (pills and half pills in a brick repeat with dots), **Bloom** (blossoms in a half-drop with small quatrefoils), **Comb** (hexagons as honeycomb), **Sparkle** (quatrefoils large and small, the brand's stars), **Scales** (scallops in overlapping rows), **Check** (soft squares in two tones). Tiles as SVG in `docs/previews/patterns/tiles/`; sheet `docs/previews/patterns/repeats.png`. On the first-run pages: `docs/previews/onboarding/patterned.png` (Pills on Sun, Toss on Sky, Bloom on Shell, Comb on Mint, Sparkle on Night; setup has a short band, Check on Sand and Scales in the child's own colour). Not in the app yet. **Second pass (Tom, same day):** "more evenly spaced, maybe slightly larger elements", and to go back to the references. The reference images themselves (Amigável by Latinotype; the Nintendo wallpapers) were shared in an earlier session and were not to hand, so this pass follows what was recorded from them and the repeats already on the brand canvas (`design/canvas/gen/shapes.py`, `merch.py`): shapes all one size on an even grid, one in the middle of every square, tone on tone, room left between. Now eight repeats on that one rule: **Mix** (all eight shapes in turn), **Pair** (quatrefoil and blossom, as on the clothing boards), **Pills** (lying and standing in turn), **Bloom** (blossom and pebble), **Comb**, **Sparkle** (large and small quatrefoils in turn), **Scales**, **Check**. The scattered Toss is dropped. Shapes are about a third larger. **Third pass (Tom, same day):**
- **No dark pattern in light mode.** Sparkle on night blue was too dark beside the others, so it is now on Lilac (`#E0D3EE`, already a child colour), and Night is no longer a colourway. Every pattern instead has a **dark-mode version** in each of the six colours: a deep, muted field with shapes a little lighter or deeper (`DARK` in `make_patterns.py`; tiles `*-dark.svg`).
- **Comb:** smaller hexagons on the same spacing, so the gaps are clear.
- **Four outline patterns**, at Tom's suggestion, on the same even grid in one line colour: **Faces** (eight of the cast's heads, taken from the app's own rigs by `head()`, never redrawn), **Things** (the app's line icons: bottle, sleep, nappy, bath, solids, potty, play, a first), **Friends** (heads and things in turn), **Lines** (the eight soft shapes as outlines). Twelve patterns, six colours, light and dark: 144 tiles.
- `docs/previews/onboarding/patterned.png` now shows the five feature pages in light and in dark mode.
- **Polish pass and motion (Tom, same day).** Puggle was missing from the line heads: her head shape sits on the `head` part itself where the others have it on a child, so only her face was drawn; fixed. Outlines are a quarter heavier, heads a touch larger, and the Faces set is Puggle, Kip, Quill, Digby, Sunny, Dad, Mum and Pop (Nan's glasses and curls were a tangle in line; Pebble was too like Mum). **The repeats drift slowly on the diagonal**, down and to the right, about 6 points a second, moving exactly one tile per loop so there is no jump; stopped under Reduce Motion (`css(..., drift=True)` and `DRIFT` in `make_patterns.py`). Clip: `docs/previews/patterns/pattern-drift.mp4` (10 seconds, three pages). In the app this would be a tiled image offset over time, paused with Reduce Motion and at night.
- **Line heads, corrected (Tom, same day).** Sunny's and Digby's mouths were missing: the short line under a friend's nose is drawn in the fur's own dark shade, not Ink, and the line version had dropped every non-Ink stroke. Now every line is kept except grey hair dashes and shines, and noses are solid like eyes. The Faces pattern has nine heads again (everyone but Pebble).
- **Nan's glasses are a fifth larger** (Tom: they read too small): each half-moon lens is 36 wide, where Pop's round ones are 30. In the rig, so in the app too.
- **Outline-only tweaks (Tom, same day): "We can make tweaks to ensure the features are legible."** The line version may differ a little from the character where that helps it read; the characters themselves are untouched. So far, in `OUTLINE` and `head()` in `make_patterns.py`: Nan's lenses are filled so her bill does not show through them, and her glasses sit a little lower so her eyes are clear; everyone's eyes are a fifth larger; nostril dots are twice the size (they were left out at first, but without them a bill reads as an open mouth). Per character and part: `solid`, `down`, `drop`. Added the same day: Pop's frames in a fine line (`thin`), so his eyes inside them do not read as double circles; Dad's cheek tufts were left out, then put back at Tom's request; Quill a sixth smaller (`_size`), as her spines made her far bigger than the rest; Digby's and Sunny's mouths longer and a little heavier (`_mouth`).
- **The pieces of the app, redrawn (Tom, same day): "refine the UI elements used in the flow".** They were crops of screenshots, each a different width with cut edges. Now each is drawn for the page by `docs/tools/make_first_run_mockup.py`, all on one rule: 270 wide, corner 20, one shadow, SF Rounded numbers, the app's own line icons. Logging: four tiles (Feed, Sleep, Nappy, Potty) with Feed chosen, over a bottle stepper. Every child: two cards, Bea awake and Ollie asleep on night blue with "Woke up", so the sleep timer is in the picture. Share: three entries by three people in one card. Look back: one whole chart, "Sleep this week", 91h, seven bars with their days. Private: two ticked rows and a link. Controls: Skip is a 36-high pill top right; progress is five 5-point segments full width; the button is 52 high; fields are 52 high. Privacy text shortened to "Kept on this iPhone and in iCloud." and "No email or password." so nothing wraps to a single word. Light and dark share the same drawing.

**First run: where Skip goes, and what Apple says (2026-11-14).** Tom asked for Skip higher in the top right and what Apple suggests. Apple's Human Interface Guidelines page on onboarding (read 14 November 2026) gives no position for a Skip button. What it does say: make onboarding fast, fun and optional; teach by letting people try things; prefer tips in context over one long flow; keep it brief; if people skip it, do not show it again but make it easy to find later (Help or Settings); postpone setup that is not essential and give good defaults; ask for a permission in the flow only if the app cannot work without it; ask for ratings or purchases only after people have used the app. On position, the limit is the system's: nothing of the app's can sit in the status bar, so the highest Skip can go is directly under it, in the top-right corner where a navigation bar's trailing button sits. The mock-up now draws the status bar to scale and puts Skip there. Follow-ups this suggests: a way to replay first run from Help, and tips on Today for Siri, widgets, reminders and Play (already the plan).

**Example names (Tom, 2026-11-14).** Mock-ups and example screens never use Tom's children's names. Use the sample family: Bea (2½) and Ollie (5 months), with Alex, Robin and Nan as the grown-ups. The first-run mock-ups, the animated prototype and the sleep-for-both sheet were changed to match.

**First run: the feature pages act out their headings (2026-11-14, prototype).** Each page plays once when it appears, two to four seconds, then rests; one thing moves at a time; Continue and Skip never wait for it; with Reduce Motion each page shows its finished state. The pattern behind rests while a page is acting and drifts on afterwards. **A circle shows where a finger taps** (Tom): it arrives, presses and rings out, on every tap of a button or tile.
1. Log the day: a tap on plus (150 to 160 ml), a tap on "Save bottle" (it turns green, "Saved"), then a tap on the Nappy tile, which opens Wet, Dirty, Both.
2. Every child: a tap on Bea's "Start sleep"; her card turns night blue beside Ollie's, and both timers count on.
3. Share the day: entries arrive one at a time, the newest last with a brief wattle glow, as if someone else has just logged it.
4. Look back: the bars grow from Monday to Sunday and the total counts up to 91h.
5. Private: the two ticks draw themselves. Nothing else moves.
Prototype: `docs/previews/onboarding/animated.html` (open with `#2.5` to freeze it 2.5 seconds in; it loops every 7 seconds only so it can be watched). Clip: `first-run-animated.mp4`. Made by `animated()` in `docs/tools/make_first_run_mockup.py`.

**Gaia: more reference screens (Tom, 2026-11-14).** Fifteen screenshots of Gaia in its dark look: Activity (home), History, Trends, Routine, Food, Account, Family and Settings. Not saved in the repo, as they show real names. What they show:
- **Home:** one wide Feed card, then a two-column grid of cards (Sleep, Diaper, Pump, Tummy time, Growth, Health, Baby firsts, Play, Bath), each a line icon with one yellow accent, a title, the last entry and a plus button. A dismissible news card at the top. A small dog peeking over a card. One line at the foot: "Everything here is shared with your family the moment it is logged."
- **Tab bar:** a floating pill with five tabs (Activity, History, Trends, Routine, Food); the chosen tab is ringed with a hand-drawn yellow scribble.
- **History:** a week strip of dates, Today or Last 24 h, filter chips, an empty state. **Trends:** Activity or Growth, a range menu, "Not enough logged yet".
- **Routine:** a shared plan for the day, with "Help me build a routine". **Food (beta):** meal plans and recipes, with a repeat of line-drawn foods behind the set-up card.
- **Account:** a striped, scalloped awning over the list. Import from Nara, Huckleberry or any CSV; export as CSV or a PDF for the doctor; "Connect your AI"; delete account.
- **Settings:** units as two-way pills (ml or oz), switches of their own design, and a paragraph under most settings saying why. Apple Health: the parent's own nursing and pumping go to their Health record; nothing about the baby does.
- **Worth taking:** a line pattern behind a card (it supports our outline repeats); the one-line sharing promise on Today; import from other trackers and a PDF for the doctor (check against ours); Apple Health for the parent's own feeding, which is a real use of Health that needs nothing from a monitor.
- **Not for us:** faces on objects (moon, star, bowl), which our brand rules out; an account and sign-in; em dashes and long paragraphs of explanation (one runs off the screen); nine cards and five tabs on the home screen.

**Gaia: a second batch of reference screens (Tom, 2026-11-14).** Sixteen more: the foot of Settings, the privacy policy on its website, Language, Import, Export, "Connect your AI", Report a problem, the share sheet, the review prompt and two App Store screenshots. Not saved in the repo (real names and contacts). What they show, against what Puggle has today (checked in the code):

| | Gaia | Puggle today |
|---|---|---|
| Import | Nara, Huckleberry (recognised) and any CSV, with columns shown to correct before anything is written; safe to run twice | One source: the "Baby Tracker" app's CSV export. A preview, a backup first, undo, and repeats are skipped |
| Export | CSV of the whole log; a PDF for the doctor over 7, 14 or 30 days with feeds, sleep, nappies by day, growth with WHO percentiles, medicines and temperatures | Export exists; a summary PDF exists (`SummaryView.swift`). Not checked: whether it has a choice of days or percentiles |
| Report a problem | An email with the version, device and the last few screens opened | An email with version, iOS and device. No recent activity |
| Languages | Eight | English only |
| Connect an AI | A read-only connection (MCP) so an AI app can answer from the log | None. It needs a server and an account, which Puggle does not have |
| Privacy | A policy on a website; an account with email and password; optional analytics and marketing email | No account, no analytics, nothing leaves iCloud |
| App Store | A headline over a phone, with a small line drawing: "Who fed her last? Everyone knows." | Not made yet |

Worth taking: import from the trackers people are most likely leaving (Huckleberry, Nara), and a column-matching step for any CSV; a choice of 7, 14 or 30 days on the doctor's PDF; the last few screens in a problem report; App Store screenshots as one plain claim over one screen. Not for us: an account, analytics, marketing email. The AI connection is interesting but only possible with a server.

**Gaia: a third batch of reference screens (Tom, 2026-11-14).** Fourteen more: five App Store screenshots, two reviews, and the Food section (recipes, a recipe, allergen history, Learn). Not saved in the repo.
- **App Store screenshots:** a two-line claim, a small line drawing, then one screen in a phone frame, on alternating pale and dark green cards. The claims: "Her first foods, week by week." "Her own rhythm. Her next nap." "The 3am shift, remembered." "Her progress, from day one." "Bring your history. Keep every entry." One feature each.
- **Features shown that Puggle lacks:** a nap prediction (today's window from recent wake windows, with "Did this timing feel right? Earlier, About right, Later"); a growth chart with WHO percentile bands and "not targets" beside it; History as a day's totals by kind (bottles 3, 450 ml) where ours lists entries.
- **Reviews:** one says they left Nara when it went behind a paywall and found Huckleberry too busy and pushy about paid features. That is the opening for a calm, free, family tracker, and it confirms Nara and Huckleberry as the two imports to add first.
- **Food:** recipe collections, a recipe page (age, iron-rich, freezes well, makes, keeps, allergens, ingredients, method, "Log as eaten", "Add to plan", "Add to freezer"), an allergen history, and guides (gagging and choking, combining foods, batch cooking, stopping breastfeeding). Photos are labelled "AI-generated serving examples", and every page says "Draft, awaiting review by a registered dietitian".
- **Worth taking:** the App Store format; growth percentiles shown as reference bands with "not targets"; a day's totals at the top of History; an allergen log that only records what was tried and any reaction ("can't tell whether she is allergic").
- **Caution:** recipes and feeding guidance are health content. Gaia has shipped them unreviewed, with a disclaimer. Puggle's rule is plainest of all for health, never advice; anything like this would wait for the GP review already on our list, or link to official sources. A nap prediction is also a judgement about a child, so it would need the same care and wording ("due", never "late").

**First run, rebuilt (2026-11-14, built).** The flow in the app now follows the mock-ups.
- **Pages about the app, before any question** (`OnboardingStep.pages`): Log the day, Every child, Share the day (left out of a build without iCloud), Look back, Private. Each is a `FirstRunPage`: a field of repeat pattern with a piece of the app on it, a full-width progress bar, a two-line SF Rounded heading broken by hand, a line or two of text with its last words kept together, and the button. Back and Skip are pills in the top corners, over the pattern.
- **The pieces act out their headings once** (`FirstRunPages.swift`: `LogPiece`, `KidsPiece`, `SharePiece`, `WeekPiece`, `PrivatePiece`), driven by one clock per page (`PageClock`), with `TapDot` showing each finger tap. The bottle's plus and minus are real and can be tried. With Reduce Motion each shows its finished state.
- **Repeat patterns in the app** (`Design/RepeatPatterns.swift`): `PatternTile` (mix, pills, bloom, comb, sparkle, check, scales), `PatternColour` (eight soft fields, each with a dark version) and `PatternField`, which tiles one picture per pattern and drifts it about six points a second. It rests while a page's piece is acting, with Reduce Motion, and in the night look.
- **Setup on the same skeleton:** a short band of pattern, then the question. "Who's logging on this iPhone?" on Check; the child form under Scales in the colour chosen for that child, changing as it is picked; "Anyone else to add?"; "Who else looks after them?". Joining and "Welcome back" use it too.
- **Example names** are the sample family's: Bea and Ollie, with Nan, Alex and Robin.
- **For checking:** `-debugFirstRun 1 -debugFirstRunAll 1 -firstRunStep 3` (3 to 7 are the five pages, 8 the first setup page). Pictures: `docs/previews/onboarding/built-light.png`, `built-dark.png`, `built-setup-light.png`, `built-setup-dark.png`; the logging page playing: `built-logging.mp4`.
- **Not done:** a way to replay first run from Help; the welcome and the family heap are unchanged; the outline patterns (faces, things) are not in the app; larger text sizes drop the piece and were not checked on screen.

**App Store screenshots (2026-11-14, mock-up).** Five cards in `docs/previews/app-store/` (`index.html`, `app-store.png`), each a two-line claim in SF Rounded, one line under it, and one real screen in a phone frame, on that page's repeat pattern: Every child on one screen (Today), Log the day in a tap or two (the bottle sheet), Share the day with your family (History, with who logged what), Look back over the week (Insights), Easy on the eyes at night (Today in the bedroom). The claims are the first-run headings. To fix before real ones: the screens show the yellow "Sample family" banner; the night card is the indoor bedroom in the light look, not the night look; sizes are not yet Apple's (1290 by 2796).

**Activity icons: a refinement pass (Tom, 2026-11-14, redrawn, not yet in the app).** Tom asked for a solid pass on the icon library, guided by how SF Symbols, Fluent System Icons and Lucide are made.
- **What those say** (read 14 November 2026). *Lucide:* a 24 canvas with a 1-point safe zone; one 2-point centred stroke; round caps and joins; corner radius 2 on shapes 8 or more across and 1 on smaller; at least 2 points between elements, inside shapes too; the same visual weight as a plain circle or square (blur test); low density; simple curves; everything on the pixel grid; reuse shapes across related icons. *Fluent:* two themes, Regular for finding things and Filled for the chosen state or small sizes; named for the object, not the job (shield, not security); modifiers filled and bottom right; one solid colour at most, used with care; draw for a size, do not just scale. *SF Symbols:* nine weights and three scales so a symbol matches the text beside it; designed at regular weight first; margins and optical centring to the text's cap height; layers for one-colour, hierarchical and palette rendering.
- **What was wrong with ours** (`docs/previews/icons/audit.png`): a 1.4 line that thins out at 17 points; details closer than a line apart (bottle ticks, ruler marks, pram spokes, three bubbles); uneven sizes (weight and tummy time small, nappy short); points off the grid (7.7, 16.3); a second colour on tummy time; accents that were sometimes a fill, sometimes a dot, sometimes a line; the medicine dropper looked like the feeding bottle.
- **Puggle's rules now** (in `docs/tools/make_icons.py`): a 24 canvas with nothing nearer the edge than 1 point; one 1.5 line, centred, round caps and joins; every point on the half-point grid; keylines (20 circle, 18 square, 16 by 20 upright, 20 by 16 landscape); at least 1.5 clear between lines, or the detail goes; one Wattle accent, a single filled shape; five strokes at most; named for the object; no faces.
- **All twenty redrawn** to those rules: `docs/previews/icons/refined.png` (was and now, on the grid, at 32, 24 and 17 points, in light and dark), SVGs in `docs/previews/icons/after/`. Changes of idea, not only of drawing: medicine is a capsule, not a dropper bottle; milestone is one filled star. `python3 docs/tools/make_icons.py --install` writes them into the app's asset catalogue (light, dark and plain); not run yet.
- **Not done:** a Filled theme for chosen states; the tab bar and other system symbols, which are SF Symbols and unchanged; the weakest redraws are pump and potty.

**Activity icons, second pass (Tom, 2026-11-14, redrawn, not yet in the app).** Tom wanted the first pass refined further: the nappy read as pants; "we shouldn't shy away from having a breast for breast feeding"; and he shared icon ideas ChatGPT had drawn (fuller, sticker-like shapes; a bottle with teat, collar and measure marks; a padded nappy with tabs; poo and wee; a potty with a seat ring; a 2-point line, 20 by 20 safe area; colour, one-colour and selected states). Not to be copied, but to inform. The first pass is kept (`docs/tools/make_icons_v1.py`, `docs/previews/icons/v1/`, `refined-v1.png`).
- **Taken from them:** a 2-point line; fuller, rounder shapes drawn as the whole object; a second fill (Sky) beside Wattle; the padded nappy with tabs; a breast; poo and wee as icons of their own; sparkles for a milestone.
- **Not taken:** blue-violet outlines (ours stay Ink); cream body fills (invisible on our paper cards); three measure marks (they close up at 24 points); faces on the breastfeeding parent.
- **The rules now** (`docs/tools/make_icons.py`): 24 canvas, nothing within 1 point of the edge; one 2-point line with round ends; half-point grid; keylines; at least 1 point clear between lines; Wattle for what the icon is about and Sky for what holds it, Ink for a small solid mark; no faces.
- **Nappy:** one closed, padded shape; flat tabs sitting right above large leg openings, all inside the outline. **Breastfeed:** a breast, in Shell with a darker areola (a brand colour, though one skin tone; a version with no skin colour is on the sheet and reads worse). **Potty:** a small backrest, a wide seat with its opening, a Sky base. **Pump:** a cupped funnel tilted up on its bottle. **Milestone:** a four-point sparkle, the brand's star. **Growth:** a height chart alone. **New:** poo (the one icon with a colour of its own, `#C99668`) and wee, for the kinds of nappy; not wired to anything.
- Sheet: `docs/previews/icons/refined.png` (each on the grid; in the app, first pass and now at 32, 24 and 17 points; in light, dark and one colour; on Today's tiles and a History list). SVGs in `docs/previews/icons/v2/`. `--install` writes them into the app; not run. **A further pass (Tom: "the crescent moon could be slightly thicker"):** the moon's inner curve is shallower, so the crescent is thick through the middle; the scale is now seen from above with its dial, as the tray on a stand read as an hourglass; the bottle's teat has a bigger tip, so its colour shows.

### Breastfeeding icon: a choice of five (14 November 2026)

Tom: the app may be offered anywhere, so breastfeeding needs a few ways to be drawn. Five are drawn, none in the app yet: Breast (as now), Breast and baby (latched, nipple covered), Parent and baby (no breast, no skin colour), Milk drop (a baby tucked inside a drop) and Heart. The two with a breast come in five skin tones. Sheet: `docs/previews/icons/breastfeeding.png`; files in `docs/previews/icons/v2/breastfeeding/`; drawn by `docs/tools/make_icons.py`. Still to decide: which is the default, and where the choice lives (suggested: Settings, with the icon and the tone together). All five are kept.

Second pass on the breastfeeding choices (14 November 2026), after Tom: "we lost way too much detail". The four with a baby are now drawn on a 32 canvas with the same 2 point line, which leaves room for a closed eye (a 1.5 point line, the one place it is used), the parent's fringe and bun, a little areola, and a blanket with a fold. So "no faces" no longer holds for these four. On a tile their line is a quarter lighter than the other icons'.

Third pass on the breastfeeding choices (14 November 2026). The baby in Milk drop and Heart is now a head with a swaddled body. Each of the four has two drawings: a detailed one for tiles (32 canvas, 2.2 line) and a simpler one for lists (no eye or fold, 2.67 line, the set's weight). In Breast and baby the head overlaps the breast. Tried and taken out: a nose on the outline (read as a beak on the baby and a jaw on the parent) and an ear (crowded the eye). Which way a head faces is shown by where the eye sits. Files: `docs/previews/icons/v2/breastfeeding/`, with `-small` for the list drawings.

Fourth pass on the breastfeeding choices (14 November 2026): the parent has an arm around the baby and a smaller bun; one colour rule (skin where there is a breast, otherwise the baby's head is Wattle); the breast alone is redrawn on the 32 canvas; Heart is a baby resting in a cupped hand. The sheet also shows each on a Today tile at 34 points (as now) and at 40. Suggested and not yet decided: three drawings per icon across the whole library (small for lists on 24, regular for tiles on 32, large on 48 for places an icon stands alone), and tile icons at 40 points.

### Icons: three drawings of each (14 November 2026)

Tom agreed to three sizes for every icon. Small (24 canvas, 2 point line) is the second-pass drawing, for lists and anything under 24 points. Regular (the proportions of a 32 canvas, a 2.2 line, details in a 1.5 line) is for tiles, and every icon now has one with a little more detail: `DETAIL` in `docs/tools/make_icons.py`, files in `docs/previews/icons/v2/regular/`, sheet `docs/previews/icons/sizes.png`. Large (48 canvas, for where an icon stands alone) is not drawn yet. Tile icons in the app are already 40 points (`Tiles.swift`); the earlier mock sheets showed 34 by mistake. None of the new drawings is in the app.

Icons, the large drawing (14 November 2026). All 22 icons now have the third size: a 48 canvas, a 2.4 line, details in 1.6, drawn by `docs/tools/make_icons_large.py` into `docs/previews/icons/v2/large/`, sheet `docs/previews/icons/large.png`. Seven are drawn afresh after two more sheets of ChatGPT's ideas that Tom sent: potty (backrest, seat ring, feet), poo (a sleepy face), weight (a baby scale with a tray), solids (a mound, a spoon, steam), bath (foam and a duck), pump (funnel, lever, bottle) and tummy time (a baby with a foot kicked up). The rest are the regular drawing at twice the size. Faces are allowed at this size. Closed eyes in all sizes are now half circles, wider than before: short ones drew as beans. Not in the app.

Potty, large drawing (14 November 2026): Tom asked for the raised bit at the front. The splash guard is drawn as part of the body, coming up in front of the seat ring and its opening. Two earlier tries (a bump inside the ring, then a bump breaking the ring's front edge) read as a ball sitting in the seat. Close-up: `docs/previews/icons/potty-guard.png`. The regular and small potty do not have it yet.

Potty guard, again (14 November 2026). Tom: the raised bit is part of the blue, not the yellow. It is now the blue body itself swelling up into the seat, with no edges of its own, so the yellow seat is a horseshoe open at the front.

Icon colour, under question (14 November 2026). Tom is not sure the icons need two colours. `docs/previews/icons/tones.png` shows the regular set four ways: two colours (as now), yellow only, yellow in two strengths, and line only. Claude's suggestion: yellow only, with the yellow part re-chosen for the icons that lose all their colour (nappy, potty, bath, note). Not decided. Coverage check the same day: all 13 kinds the app logs have an icon, and so do the 7 other assets in the catalogue; poo and wee are extra.

Icon colour from the child's colour (14 November 2026). Tom's idea: the fill in an icon takes the colour chosen for that child. Mocked in `docs/previews/icons/child-colour.png`: one fill per icon, in the child's colour, with Wattle for anything that is not one child's (pump, first run, Settings). Claude's view: yes, and it needs each icon to have one good-sized fill, since the child colours are pale and several icons (nappy, potty, bath) have no fill at all once the blue goes. Not decided.

Play, large drawing (14 November 2026): Tom asked for the blocks to follow ChatGPT's sheet. They now have depth: each shows its front, top and right side, the top block sits across the two below, and the faces carry a sparkle, a triangle and a circle. Close-up: `docs/previews/icons/play-blocks.png`. The regular and small drawings are still flat. Also settled the same day: wee stays yellow whatever the child's colour, like brown for poo and skin for the breast.

### Icon colour: yellow by default, yours to change (14 November 2026)

Tom decided: yellow is the default; Settings can change it to a colour of your choosing, or to each child's colour; the fixed colours stay. Built:

- **One fill each.** The Sky fills are gone from all three sizes. The nappy's tabs, the potty's base and the bath's tub, which had no yellow, carry the fill. Fixed colours: skin on the breast, brown for poo, yellow for wee.
- **In the app.** `make_icons.py --install` now writes each icon as parts the app tints (`icon-x-line`, `icon-x-fill`, `icon-x-fixed`), for the small drawing and the regular one (`-reg`, used from 32 points up). `ActivityIcon` puts them together. So the second-pass drawings are now in the app. The large drawings are not: nothing in the app shows an icon above 44 points yet.
- **The setting.** Settings, Appearance and night, Icons: Yellow, Your own colour (the iOS colour picker) or Each child's colour, with a row of icons that shows the choice. Keys `iconColour` and `iconColourOwn`.
- **Each child's colour** applies where an icon belongs to one child: a Today tile when one child uses it, and the log buttons in a child's panel. Anything else stays yellow, and so does pumping, which is the parent's. Lists keep the one-colour drawing.
- For checking: `-debugAppearance 1` opens the screen; `-iconColour own -iconColourOwn <number>` or `-iconColour child` sets the choice.
- Not done: the breastfeeding choices still use blue for blankets and are not in the app; poo and wee are not in the app; the seven new large designs have not been carried down to the smaller sizes.

Potty, all three sizes (14 November 2026). Tom pointed out the full sheets still showed the potty without its raised front. The small and regular drawings now have it too: the front of the seat swells up in the middle, in front of the opening. The large one's yellow seat no longer shows under the raised bit. Sheets re-rendered: `sizes.png`, `large.png`, `refined.png`. The app has the new small and regular potty.

Tooth and poo, large (14 November 2026): Tom took the eyes and smile off both. The tooth is back to its highlight and yellow dot; the poo keeps its folds and shine marks. The only faces left in the library are closed eyes on babies and parents.

Breast and tooth (14 November 2026). Tom: the yellow dot on the tooth could be a cavity, and should the breast be flat down the left? Both changed, in every size and in the app. The tooth's dot is now a four-point sparkle. The breast is drawn in profile: flat down the left where it meets the chest, a gentle slope above, full below and to the right. The teardrop it replaces is kept in git (commit 15cbaad, `BREAST` in `docs/tools/make_icons.py`), as every unchosen variant is. Close-up: `docs/previews/icons/breast-tooth.png`.

Second pass on four icons (14 November 2026), after Tom: the flat-sided breast lost its shape, and ChatGPT's bath, solids and scales were better than ours.

- **Breast:** the teardrop of the second pass again, with only its left side made flat. The wedge with a sloped top is in git (commit 3cea5e2).
- **Solids:** a deeper bowl with a rim and a foot, a lumpier mound, a spoon with a drawn handle standing in it, and steam in the main line.
- **Bath:** round feet, no ripple, and a bigger duck that faces the foam, with a beak, an eye, a wing and a tail.
- **Weight:** the tray has its dish underneath, then a short neck, and a taller base with a bigger dial and three marks.
- **All sizes:** the small and regular drawings of these three now follow the same designs (a bowl with a mound and spoon; a tub with a bubble and a duck's head; a tray, base and dial), so they are in the app too. Before this they were the older designs: a plain bowl, a tub with bubbles, a scale seen from above.

Close-up: `docs/previews/icons/second-pass-four.png`. Still to carry down to the smaller sizes: pump, tummy time, play and poo.

The last four carried down, and a second pass on two (14 November 2026).

- **Carried down** to the small and regular sizes, and so into the app: the pump has its lever; play is three stacked blocks, with depth and a shape on each at the regular size; poo has shine at the regular size. Every icon is now one design at three levels of detail.
- **Tummy time, second pass.** Tom: the ear was odd, and only the hair should be yellow. The ear is gone, the face is plain, and the hair above the fringe carries the fill. The body is the baby's back and bottom as two soft humps with an arm out in front; the kicked-up foot read as a tail and is in git (commit 14a14f2).
- **Pump, second pass.** The lever is a handle with its own thickness, arcing over and hanging down, and the bottle has three marks.

Close-up: `docs/previews/icons/second-pass-four-more.png`. 51 tests pass.

Tummy time's eye (14 November 2026). Tom asked for one eye, as in the reference, then said the closed-eye arc looked like a mouth. It is now a dot, high under the fringe, in all three sizes. Close-up: `docs/previews/icons/tummy-time-eye.png`.

### App icon: Puggle's current face (14 November 2026)

The icon was still the old face. It is now made from her rig by `app/tools/make_app_icon.py`, so it has the lick of hair, eyebrows, oval cheeks, the smaller bill and the flower clip. It stays an Icon Composer document (`app/Puggle/Resources/AppIcon.icon`), in four layers front to back (clip, features, bill, head) so each part still reads in the clear and tinted looks.

- Glass is on for the head, bill and clip, and off for the eyes, brows and cheeks.
- Dark has its own ground (deep brown) and a darker outline.
- Two things learned about Icon Composer: it cuts an outline off at the edge of its shape unless the layer is made as big as the picture (two near-invisible specks in the corners do this); and a property that changes with the look is a list with the plain value first (`fill-specializations`, `image-name-specializations`), not a plain key plus a list.
- Rendered with Apple's `ictool` (Icon Composer 1.5, in Xcode 26.5), which draws iOS 26's glass. iOS 27's sharper rendering cannot be previewed here.
- Tom asked whether the ground should be Puggle's blue. `docs/previews/app-icon/four-versions.png` shows yellow with glass, yellow flat, Sky and her dress blue, each in all six looks. The app has yellow with glass until he decides; `--ground sky` or `--ground blue` writes the others, and `--flat` turns the glass off.

App icon, softer lines (14 November 2026). Tom: keep yellow, but the lines look too dark. The icon was using the rig's ink outline; the app itself draws Puggle with the coloured outline (each shape edged in a darker shade of itself, about three-quarters as heavy). The icon now does the same, in light and dark, so it matches her in the app. `--line ink` in `app/tools/make_app_icon.py` gives the old outline. Comparison, with glass and flat, in all six looks: `docs/previews/app-icon/softer-lines.png`. The app has the glass version; flat (`--flat`) is not chosen yet.

App icon, settled (14 November 2026): Tom chose yellow and flat. No glass on Puggle: it washed her outline out and gave the bill a raised rim. The app has this icon; `docs/previews/app-icon/` holds its six looks as Apple's tool draws them. The glass version is kept behind `--glass` in `app/tools/make_app_icon.py`, and the blue grounds behind `--ground sky` and `--ground blue`.

### A sweep for old artwork (14 November 2026)

Tom found the lock screen still had Puggle's old face, and asked for a pass through the whole app for anything else like it.

**Fixed.** `PuggleMark` (lock screen, splash, launch screen, Help), `PuggleFace` (on stamps) and `PuggleStill` (her standing: the empty Today, milestones, the play pad) were all the old drawing. `app/tools/make_app_icon.py` now writes all three from her rig, with the app icon, so they cannot drift again. Two stale lines in `app/README.md` are corrected.

**Found, not changed:**
- Widgets, the Live Activity and the Dynamic Island use Apple's symbols (a moon, a heart, a clock), not Puggle's icons. The widget target has no artwork of its own.
- Two menus use Apple's symbols for activities: the choice on a Today tile with more than one kind (Feeding), and the kind filter in History.
- Stamps that carry an activity icon (first food, first steps, the potty) use the flat yellow drawing, so they ignore the icon colour setting.
- The launch picture iOS shows before the app starts is cached by the system. In the simulator it kept the old face after a reinstall. A phone may need a restart to pick up the new one.
- The mark sits a little higher on the launch picture than on the app's own splash, so it moves slightly as one hands over to the other.
- The icon and mark show Puggle with her eyebrows. In the app she only has them when she is feeling something; her resting face has none. Tom approved the icon with them, so they stay until he says otherwise.
- The breastfeeding choices, poo and wee, and the large icon drawings are still outside the app.

Icons in dark (14 November 2026). Tom, from the TestFlight build: the icon lines look too thick in dark mode. A pale line on a dark ground reads heavier than a dark line of the same width, and the breast's skin was nearly the line's colour, so it had no visible outline. Each tinted icon now has a second drawing for dark with the line a fifth thinner (`DARK_LINE` in `docs/tools/make_icons.py`), and fixed colours a fifth dimmer (`DARK_FIXED`). The catalogue picks the drawing by appearance. The one-colour list icons are unchanged. Comparison: `docs/previews/icons/in-app/dark-lines.png`.

Icons finished in three more places (14 November 2026), from the sweep:

- **Stamps.** A stamp that carries an activity icon (first food, first steps, the potty) now draws it with `ActivityIcon`, so it takes the icon colour from Settings. `docs/previews/icons/in-app/stamp-icon-colour.png`.
- **Menus.** The choice on a Today tile with more than one kind, and the kind filter in History, show Puggle's one-colour icons in place of Apple's symbols.
- **Widgets, the Live Activity and the Dynamic Island.** The widget target has its own small catalogue (`app/PuggleWidgets/Glyphs.xcassets`: sleep, bottle, nappy), written by `make_icons.py --install`, and a `Glyph` view. Sleep shows Puggle's moon, a feed shows the bottle (it was a heart), and the nappy button shows the nappy (it was a drop).
- **Still Apple's symbols, on purpose:** the clock for a glance at the day, the sun on "Woke", the undo arrow, and the moon on the Control Centre button, which only accepts Apple's symbols.
- Checked: the app and widgets build, 51 tests pass, and a stamp was seen in the simulator in yellow and in a chosen colour. Not seen: the two menus, the widgets, the Live Activity and the Dynamic Island.

Invite failures say why, in test builds (14 November 2026). Tom, on the first TestFlight build: "It says I can't share a link." The app had two places where an invite could fail and neither kept what iCloud said: starting the invite showed one fixed sentence, and the sharing sheet failing to save showed nothing. Both now show a message, and in builds from Xcode or TestFlight it ends with iCloud's own error (`TesterDetail` in `PeopleViews.swift`). App Store builds do not show it. Suspected cause, not confirmed: Tom's phone moved from an Xcode build (iCloud Development) to TestFlight (Production) with the same local data, so the family or an earlier invite may still be tied to the Development side.

Sharing fails on the first TestFlight build (14 November 2026). Tom's screenshot: Apple's sharing sheet opens, shows him as owner, then "Couldn't Add People. A link couldn't be created for you to share. Couldn't communicate with a helper application." This is Apple's sheet failing, not Puggle's message, and it is the first time sharing has been tried on a real phone. Cause not known. Two suspects: the phone's data moved from an Xcode build (iCloud Development) to TestFlight (Production), so the family or its invite may not exist on the Production side; or the sheet itself, which has had bugs of this kind.

To tell them apart, test builds now have Settings, iCloud check (`CloudCheckView.swift`): the account, whether Core Data believes the family has been sent, the zones iCloud really holds, and whether the invite on the phone exists in iCloud. It changes nothing and reports counts and codes only, with a button to copy it.

Sharing failure, found (14 November 2026). Tom's iCloud check from build 2: his iCloud holds the family's zone, and the phone holds an invite with a link, but iCloud has no such invite ("Record not found" for `cloudkit.zoneshare`). The invite was made while the phone ran an Xcode build, on iCloud's Development side. The TestFlight build uses Production, where Core Data made the zone again but not the invite, because the phone believed it already existed. Apple's sharing sheet then failed trying to change an invite that was not there.

Fix: before showing the sheet, `Persistence.share` asks iCloud for the invite the phone holds. If iCloud has none, it makes a new invite for the same zone and gives Core Data the new one. The family's entries stay where they are; people are invited afresh. Offline, it carries on as before. The iCloud check also counts the family's records in iCloud, by kind, to confirm the entries themselves reached Production. Not yet run on a phone.

### Import with two parents (15 November 2026)

Both parents may bring entries in from the same app, so three things were looked at.

- **Built: one copy after sync.** If two phones import the same file before they have caught up with each other, iCloud keeps both copies of each entry. When entries arrive, copies with the same identity are merged to one. Every phone keeps the same one (the copy made first), so two phones never remove each other's.
- **Built: deleted stays deleted.** Deleting an imported entry leaves an empty mark with only its identity, in the family's iCloud. Importing the same file again, on any phone, leaves that row out and says how many. Bringing the entry back from Recently deleted removes the mark, and so does undoing the import. No change to the iCloud schema was needed: the mark is an entry with no child, no family and the kind "removed".
- **Mocked up, not built:** holding the import while someone who has just joined is still catching up, and showing sleeps and feeds in the file that overlap ones already here, left out unless chosen. See `docs/previews/import/overlaps.png` (`docs/tools/make_import_mockup.py`).
- **Who can import:** parents only. Someone who joins starts as a Helper unless the invite said Parent; whoever holds the family changes this on the person's row in Family.
- **Not tested:** the merge and the marks have unit tests but have not run across two phones.
- **Built later the same day: the three screens from the mock-up.** While someone in another person's family is still receiving entries from iCloud, the import screen says "Catching up with the family" and holds the file button, with "Import now" to go ahead anyway. It never holds for whoever holds the family, with iCloud off, or in the sample family. Once a file is read, sleeps and breastfeeds whose times overlap one already here for the same child, and bottles within ten minutes of one, are counted under "Possibly already here" and left out unless "Bring them in" is chosen. "Look at the N" lists each pair with "Leave out" or "Keep both". The entry already here is never changed. For screenshots: `-uitest 1 -hasOnboarded YES -debugImport overlaps` (or `list`, `catching`).
- **Not tested on the built screens:** two phones; the catching-up signal on a real joined phone (it listens for iCloud finishing a fetch of the shared family, which cannot run in the simulator); choosing a real file with overlaps. The finder has unit tests and the three screens were checked in the simulator in light and dark.

### Brand book brought up to date (15 November 2026)

The brand book is the design canvas's "Characters" and "Brand and world" pages; the PDF in `docs/brand/` is an export of them from 14 November and is now behind the canvas.

- **Model sheet:** rebuilt from the app's current file of her parts. Front only (the three-quarter, side and back views are gone), the lick of hair, pyjamas, the rain hat, and the moves Oh!, hug, read and bubbles.
- **Hair board:** retitled, with a note that Puggle has a lick of hair and the rest of the cast do not.
- **New board, App icon:** light and dark, how clear and tinted are made, small sizes.
- **New board, Activity icons:** the 22 drawings, the three sizes, the colour rule (Wattle by default, a colour of your own, the child's colour, fixed colours), dark, and the breastfeeding choices. The older icon board on the App page is marked superseded.
- **Still behind the app:** boards drawn by the older scripts show Puggle without her lick of hair (expressions, hands, family, the cast line-up, glasses, scenes, wallpapers, books, logos, merchandise, onboarding). "Puggle: three additions" and the motion boards still show the side-on walk. The palette board does not show the icon colour setting.
- Sources: `design/canvas/gen/model2.py`, `brand15.py`, `rig.py` (now reads the rig's newer conditions).

### Wordmark B1 (15 November 2026)

**Decided (Tom, 15 November): v4 is the wordmark.** It has its own board on the brand page of the canvas and opens section 1 of the brand book PDF, which also carries it on the cover. The app uses it on the splash, the welcome page and in Help (the image `Wordmark`, written by `make_wordmark_v4.py`). Not done: the logo variant and clothing boards, and a proof on a label or a cover. The brand book PDF now has every page the same size (1080 by 1527, the proportions of A4): short boards share a page and three tall ones are drawn smaller. The mark that goes with it is still open.

Tom drew a rounded lowercase wordmark with ChatGPT ("B1", v3). A v4 with four fixes is beside it in `docs/previews/logo/wordmark-B1/` (`docs/tools/make_wordmark_v4.py`): each g has a plain round-topped stem in place of a bulge that tapered back in; the e has a taller counter with round corners and a bar of one thickness, keeping its slant; the g tails end lower and further in, so they no longer crowd the bowl; and the gaps are even (7 units between a straight side and a round one, 11 between g and l). The p, u and l are not redrawn. The colour is the palette's Ink.

**Wordmark v5 set aside (Tom, 15 November).** A v5 with the e redrawn (a bigger eye, a wider opening under the bar, a slightly shorter letter) and the p's descender level with the g tails was offered. Tom kept v4. The v5 files stay in `docs/previews/logo/wordmark-B1/` with `docs/tools/make_wordmark_v5.py`.

**Brand book section 7 rebuilt (15 November).** "In the app now" is 19 pictures saved by the app's own build on 15 November (`-debugSheet 1`), kept in `docs/brand/app-now/`: the cast by day and after dark, portraits, Pebble, clothes, under the hats, going grey, sunglasses, feelings, tails, bending arms, the outdoor scenes and rooms (plain and pulled down), the firework, and weather by day and after dark. First run and the repeat patterns are pictures from 14 November. The five pages carried over from the 14 November edition are gone. `build_brand_pdf.py --refresh` copies fresh pictures from the simulator. The PDF is 46 pages. Not included: the option sheets (hair, curls, glasses frames and colours), which are explorations.

### Reading a bottle (15 November 2026)

Tom read a paracetamol bottle with the box thrown out. The label curves, so the last column was lost, and the table came out with five columns and sentences as rows.

- **The reader.** A row counts only when it starts with its age, so "Do not give to babies less than 2 months" is no longer a row. Words with no number join the value before them. "7.5 ml (5 ml + 2.5 ml)" stays one amount. The table is as wide as most of its rows; a row that ran on keeps the extra in its last cell.
- **More photos.** After the directions photo, "Add another photo" reads another part of the same table and joins it on: the same age fills gaps, a new age is a new row, and a row whose age is off the edge joins the row holding the same amount, in order. Nothing already read is replaced, and changed rows need ticking again. The photos are kept as one picture, side by side.
- **The screen.** A table with more than two columns, or with words in its cells, lays each row out down the page (age, then each heading with its value). Headings can be renamed, removed and added. The kept table is shown the same way.
- **Not tested:** on a real bottle. The tests use lines typed to match the label. Joining a row with no age by its amount can pick the wrong row when two rows share an amount and the second photo misses one of them; every row is still checked by a person before saving.

### Live Activity, a pass through every state (15 November 2026)

Tom's feedback from his phone and watch: the open island had a meaningless clock and a number with no label, the watch card showed only a clock and "2 hours", the closed island cut "25 minutes" short and sat unevenly, and it was not clear which child a card was for. Read against Apple's Live Activities guidance.

- **Whose card it is comes first, everywhere:** the child's initial on their own colour, as on Today. It replaces the clock icon in the closed island, the open island and on the Lock Screen, and it is the whole of the small round island when two children's cards are showing. The island's outline takes the child's colour too.
- **Short times that update by themselves:** "25m", "1h 29m". The closed island has a fixed, small width for them, so nothing is cut off and the status bar is not covered.
- **The open island** says what the number is ("Fed", "Asleep", "Left side") above it, with the name and a second fact below.
- **Apple Watch and CarPlay** get a card of their own from iOS 18: the badge and name, then "Fed 1h 29m ago" and "Awake 1h 11m", or "Asleep 1h 12m". No buttons, because CarPlay switches them off.
- **Lock Screen:** Apple's 14 point margin; the badge in place of the icon.
- **Not built:** Clara's point that "Start sleep" on the Lock Screen is not much use. Three ideas are drawn in `docs/previews/live-activity/states.png`: facts only, facts with what is usual for the child, or a time to expect the next feed. The app's rule so far is plain facts, nothing due.
- **Checked in the simulator:** the closed island in three states, the open island for "since a feed", and the Lock Screen for "since a feed" and feeding. **Not checked:** the open island for a sleep and a feed, two children side by side, the watch, CarPlay, and iOS 17.
- Apple's guidance also says a Live Activity is for something with a beginning and an end, up to eight hours. The "since a feed" card runs to that limit by design; worth knowing if Apple questions it in review.

**Lock Screen snapshot (Tom and Clara, 15 November).** Few people know to press and hold the Dynamic Island, so the Lock Screen card now carries the snapshot itself: up to three facts side by side, each a word over a short time. Awake: Fed, Awake, Nappy. Asleep: Asleep, Fed, Nappy, with "Woke up". "Start sleep" is gone from the Lock Screen (Clara: not much use there) and stays in the open island. The nappy is new to the card's data and also shows in the open island and on the watch card. A feed in progress keeps its own layout. Seen in the simulator for awake and asleep; not on a phone or a watch.

**Widgets, on the same thinking (15 November).** Tom's widget cut its status short ("Nothing yet t…") and left half its height empty with two children. The widgets now share the Lock Screen card's snapshot: a badge, the name, and up to three facts (the sleep, the last feed, the last nappy), with short times that update by themselves from iOS 18.

- **Family snapshot** (new; medium and large): a row for each child with the three facts side by side. One child has the widget to themselves, with larger numbers. Three rows fit on a medium widget and six on a large one; the rest are counted.
- **One child** (small): the three facts as lines. It can now also go on the Lock Screen, under the clock or beside the date.
- **Quick log** (was "The family"; medium): the buttons to start a sleep and log a change. Its status is one short fact, and the rows share the height.
- A fact shows only if it is from the last twelve hours.
- **Not seen on screen.** The simulator's widget picker would not take taps reliably, so these layouts have only been built, not looked at.
- The Dynamic Island sitting over the Home Screen's Edit and Done buttons while widgets are being arranged: iOS places those buttons beside the bare island, and any Live Activity widens the island over them. Ours was wider than it needed to be; the narrower one is in the same build.

### The scene follows the clock (15 November 2026)

Tom: the scenes at the top of Today hardly change, and night should come from the time, not from the phone being in dark mode.

- **Sky by the clock.** The sky (dawn, day, dusk, night) now follows the time only. Before, dark mode or the app's night look made it night at any hour, and by day in dark mode she was put indoors. In dark mode by day the sky keeps its time and is turned down by a third so it sits with a dark page.
- **Real sunrise and sunset.** With the weather switched on, the sky follows that day's sunrise and sunset where the family is (from Apple's weather service, kept as two times and nothing else). Dawn runs from 40 minutes before sunrise to 90 after; dusk from 80 minutes before sunset to 40 after. Without the weather it keeps to fixed hours: dawn 5 to 9, day to 5 pm, dusk to 9 pm.
- **Four places a day.** The scene changes with the part of the day (before 9, to 1 pm, to 5 pm, evening), starting from a different place each day. It used to change once a day. From 6 pm she is still indoors, as before.
- **The weather** is off unless switched on in Settings, looks again when the app comes to the front if the last look is over half an hour old, and is dropped after three hours. That is unchanged; if the weather never shows, check it is on and location is allowed.
- Seen in the simulator at noon in light and dark, and at 5 pm and 11 pm. The sunrise and sunset path has not run: the simulator build has no weather service.

### Decisions, 15 November 2026 (Tom, asked one by one)

- **What comes next.** The Lock Screen card and widgets get one line for the soonest of the next feed, sleep or nappy, worked out from the child's own last week: "Next feed around 2:30". Once that time has passed the line goes, and only the facts are left. Nothing ever reads as late. This replaces the earlier rule of facts only.
- **One family card.** With two or more children the Live Activity becomes one card with a row for each child, as drawn in `docs/previews/live-activity/family.png`.
- **Widgets to add:** facts open their log sheet (they do not log on the tap), a tile widget for one child, a large "Family today" widget, and Puggle on the small widget's empty state.
- **Today:** mock up the snapshot rows first, before building.
- **In-app feedback:** build it. A note in Settings, saved with the build number, to copy out later.
- **Order after the sync fix:** the Today mock-up, then the rest.
- Pushed to GitHub the same day.

**Today with the snapshot (decided 15 November, not built).** Drawn in `docs/previews/today/snapshot.png`. Each child's card takes three facts as tappable boxes that open the log sheet for that child. A baby shows Fed, Awake or Asleep, and Nappy; an older child shows Awake or Asleep, Ate, and Potty or Nappy, whichever they use. One line under the facts says what comes next and goes once its time has passed. The sleep button shows only for a child who naps: one with a daytime sleep logged in the last two weeks, and for everyone in the evening. A sleeping child goes first, in night colours. The nappy tile goes; the tiles keep what has no fact. **Held until sync is fixed.**

**Today: where everything else is logged (decided 15 November, not built).** Drawn in `docs/previews/today/tiles.png`. The shared tiles ask what, then who, which is backwards for a family with two or more children.

- **Child first.** Each child's card has its three facts and a plus that opens that child's other actions in place; opening one closes the other. With one child the tiles sit open under the card.
- **Siblings together** (a bath, a meal, a walk): inside the log sheet only, which already saves one entry for several children. No extra row on Today.
- **Which actions show under a child:** suggested by the app from the child's age and what has been logged, and a setting on each child to change them.
- **A choice of layout.** A setting for Today's structure: the new one ("Children first") or the earlier one with shared tiles. The new one is the default for everyone, and the earlier one is the option (confirmed by Tom).
- Held with the rest of Today until sync is fixed.

### Sync between Tom and Clara: where it stands (paused 15 November 2026, afternoon)

**The problem.** Tom's phone cannot send to iCloud. Every send fails with CKErrorDomain 2 (some records refused, so the whole batch is held). Clara's phone is healthy: all her entries are in iCloud. One cause, three symptoms: Tom's entries do not reach Clara; Clara is not in the family list on her phone, because her row is made on Tom's phone and has never been sent; and she cannot import, because without that row she counts as a Helper.

**What is known.**
- iCloud (Production) holds the family zone with 1 family, 2 children, 19 entries, 1 medicine box and 1 person (Tom). So it has accepted every record type.
- Tom's phone reports all 18 of its entries as not in iCloud, including ones that came from iCloud. It has lost track of what it has sent.
- Apple does not give a released app the reason for a refused record: builds 5 and 6 show only the code. Relaunching the TestFlight build from the Mac with logging on gave no log either.

**Leading guess, not confirmed.** Clara's person row uses fields (`lookup`, `invitedAt`) that the Production schema may never have seen, because no one had joined a family when the schema was deployed. If so, the fix is to add every field to the schema and deploy it again; no new build is needed, and Tom's phone should then send by itself.

**Puggle Check** (`app/tools/PuggleCheck`): a separate small app, installed on Tom's phone from the Mac on 15 November with his yes. It reads the family's zone and asks iCloud which fields it accepts, writing only test records to the default zone and deleting them. First run: iCloud refused it with "Invalid bundle ID for container", because the new app's ID is not yet linked to Puggle's iCloud container. A retry four minutes later printed nothing (the phone was probably locked).

**Next, when Tom is back.**
1. Run Puggle Check again with the phone unlocked. If it is still refused, link the ID `com.tomgarton.puggle.check` to the container `iCloud.com.tomgarton.puggle` in Apple's developer site (Identifiers), or fall back to a debug build of Puggle itself pointed at Production.
2. If fields are missing: add them in Development, then deploy the schema to Production in the CloudKit Console.
3. If nothing is missing: the phone's lost bookkeeping is the cause. Take a backup, reset the phone's copy so it loads again from iCloud, then bring back from the backup the entries iCloud does not have.

**Until then:** Clara should not import, and Tom's entries stay on his phone only. Nothing is lost.

## Sync between Tom and Clara: fixed (15 November 2026, 15:48)

The cause was the schema. iCloud's Production side lacked ten fields the model had gained since the schema was
last deployed: Event `note`, `runningSide`, `sideStartedAt`, `wakings`; Guide `photo`, `readAt`, `rows`,
`strength`; Person `invitedAt`, `lookup`. Production refuses a record with an unknown field, and the refusal
fails the whole send, so nothing left Tom's phone. Clara's phone got through only because nothing she had
logged used those fields.

What fixed it, with no new build:

1. The Development build of Puggle Check (`app/tools/PuggleCheck`, target PuggleCheckDev) gave Puggle's model
   to Core Data's `initializeCloudKitSchema`, which added every field to the Development side.
2. Tom chose Deploy Schema Changes in the CloudKit Console.
3. Puggle was closed and opened again. It sent all 21 entries and Clara's person row. The family's zone then
   held CD_Event 21, CD_Person 2.

The rule from now on: when the model gains an attribute or an entity, run PuggleCheckDev and deploy the schema
before that build goes to TestFlight. The Production target of Puggle Check says which fields are refused.

## The Last saved bar goes by itself (15 November 2026)

Clara asked for the Last saved bar to dismiss itself. It now goes after 30 seconds, and so does the Deleted
bar. A new save or delete starts the count again. With VoiceOver on the bars stay, so Undo is not taken away
while the bar is being read out. The time is `FamilyStore.barStays`.

## What comes next, on the Lock Screen card (built 15 November 2026)

`NextUp` (app/Puggle/Data/NextUp.swift) guesses the soonest of a child's next feed, sleep or nappy from their
own last seven days, and the Lock Screen card shows it as one line under the facts: "Next sleep around 16:35".
Seen on the simulator: `docs/previews/live-activity/next-up.png`.

- **Feed and nappy:** the last one plus the usual gap, which is the middle gap of the week. Gaps under 45
  minutes (30 for a nappy) or over 6 hours are left out, so a top-up or the night does not skew it.
- **Sleep:** when they last woke plus how long they are usually awake before the next sleep. No sleep guess
  while they are asleep.
- It needs four gaps before it says anything, rounds to five minutes, and looks no further than six hours ahead.
- **Never late.** The line carries its time. The card's stale date is that time, so iOS draws the card again
  without the line once it has passed.
- Not on a running feed's card. Not yet on widgets, the Dynamic Island or Today.

**Found while checking it: the widget extension stopped on launch.** The One child widget's description had a
value put into it (the word for nappy), and WidgetKit stops the whole extension on that, Live Activities
included. The line came in with the widgets commit (6b71d85) and is in TestFlight build 6, so on build 6 the
Lock Screen cards and widgets very likely do not draw. Fixed by passing the description as plain text. It needs
a new build to reach the phones.

## iCloud sync, in Settings (built 15 November 2026)

Tom asked for somewhere to see sync progress, after Clara's import from Baby Tracker did not show on his phone
and nothing said whether it was still sending. Settings has a row, "iCloud sync", with "Up to date" or
"1,872 to send" beside it. The screen (`SyncView`) shows:

- a headline: Up to date, Sending to iCloud, Waiting to send, or The last send did not go through;
- while anything is waiting, a bar and "1,248 of 3,120 entries are in iCloud";
- the counts (on this phone, in iCloud, still to send) and when it last sent and fetched since opening.

It counts the family's entries on the phone and asks Core Data which of them iCloud has a record of, every
three seconds while the screen is open. It is for everyone, not only test builds; the iCloud check stays for
codes. Drawn with made-up numbers ("-debugSync 0.4"): `docs/previews/sync/`. Not yet seen with a real send.

## Sending to iCloud after the app is closed (built 15 November 2026)

Tom asked whether sync could carry on in the background. Fetching already could: the app has the remote
notification background mode, so iCloud's silent pushes wake it to fetch. Sending had nothing, so a big import
only went up while the app was on screen. `BackgroundSync` (app/Puggle/Data/BackgroundSync.swift) now asks
iOS for time while entries are waiting:

- as Puggle leaves the screen, the half minute or so iOS allows any app that asks;
- a background processing task (`com.tomgarton.puggle.sync`), which iOS runs when it chooses, usually on
  charge and on Wi-Fi, and which asks again if entries are still waiting when its time ends.

Core Data still does the sending; this only keeps the app running. iOS decides when the later task runs, and
it never runs for an app the person has swiped away. Not yet seen on a phone.

**The sync screen, reworked the same day** after two references from Tom (a usage screen: a card with a
figure and a bar, a breakdown that opens, a plain sentence about pace, a refresh button). It now has:

- a card, "Sent to iCloud", with "41% sent", a bar and "1,308 of 3,120 entries";
- a breakdown that opens and closes: Feeds, Sleep, Nappy and potty, Health, Notes and milestones, each with
  its colour in the bar, its total and how many are still to send;
- one sentence about pace, from what has gone up while the screen is open: "At this pace, about 6 minutes to
  go." If nothing has moved for a minute it says so;
- a second card, "Since Puggle was opened": sending now, last sent, last fetched;
- a button in the corner to count again.

**TestFlight, 15 November 2026, 16:20:** the seventh upload of 0.1.0, from commit d6a04c3. It carries the fix
for the widget extension stopping on launch, what comes next on the Lock Screen card, the Last saved bar going
after 30 seconds, iCloud sync in Settings, more time to send in the background, and the sky by the clock. The
data model has no new fields since the schema was deployed, so nothing needs deploying for it.

## After a big import: stutter, and a crash on build 7 (15 November 2026)

Clara imported her Baby Tracker history, and on build 7 Puggle stuttered as it opened and then crashed while
it was off screen. The crash report has not been read, so the cause below is the likely one, not a proven one.

**What was slow.** Checked on the simulator with 150 days of entries for two children (5,400) in a store on
disk ("-debugBig 150"; "-debugBigCold 1" shows it as it was).

- Core Data read entries from disk one at a time, the first time anything looked through a child's entries:
  at launch, and again after every batch from iCloud. About 300 ms of stalls on the Mac for this history, and
  several times that on a phone. `FamilyStore.warm()` now reads them in one go and holds them (about 40 ms).
- Today asked "is this child asleep, feeding, when were they last fed" several times a second, and each
  answer looked through every entry. The answers are now kept until something changes.
- The sync count added in build 7 ran where the screen is drawn. On leaving the screen with entries waiting,
  build 7 counted every three seconds, each count going through every entry. This is the likely crash: iOS
  ends an app whose main thread is busy when its background time runs out. The count is now made away from
  the main thread, reading only ids and kinds, and every ten seconds.
- What comes next now looks at the last eight days only.

Still looking through every entry, on their own screens: History, Insights, Patterns and the growing summary.

**Interpuncts.** Tom: each fact joined by an interpunct starts with a capital. "Awake 3h 2m · Nappy 4h",
"Bottle · 150 ml · Formula", "Slept 2h · Woke once", "Feeding · Left · 12 min". In the writing guide.

**Quick log widget, squeezed buttons (15 November 2026).** On Tom's phone the row with "Fed 44m" showed its
Nappy and Sleep buttons as tall pills with only an icon, while the row with "Nothing yet" was fine. A time
that counts by itself asks for all the width there is, and the words had first call on the row. The buttons
now always keep their own size and the words take what is left. Not seen on a phone since.

**Family snapshot widget, even gaps (15 November 2026).** Tom: the facts in a row were unevenly spaced. Each
fact had a third of the row, so the gap after a short time ("46m") was wider than after a long one
("3h 4m"). Each fact now takes only the room its words need, and the gap between facts is the same (16
points), starting in line with "Nothing logged yet today". The same in the one-child layout. A counting time
is sized by a still copy of its words (`SinceValue`). Not seen on a phone since.

**Family today, on the large widget (built 15 November 2026).** Tom: the large Family snapshot wasted its
room, with two short rows in a tall box. With up to four children the large size now uses the layout drawn
as "Family today, large" in `docs/previews/widgets/family.png`: for each child, their name, the three facts
(larger with up to three children), "Today · 4 feeds, 560 ml · 3h 10m asleep · 5 nappies", and what comes
next beside the name until its time. With five or six children it keeps the short rows. The day so far and
the next line are written into the widgets' summary by the app (`WidgetFeed.today`). A sleep still running
is left out of the day's total. Not seen on a phone.

**TestFlight, 15 November 2026, evening:** the eighth upload of 0.1.0, from commit 90a5be2. It carries the
fixes for a long history (entries read in one go, lookups kept, the sync count off the main thread), capitals
after an interpunct, the Quick log buttons, even gaps between facts, and Family today on the large widget.
No new fields in the data model, so no schema to deploy.

**Weather still failing on Tom's phone (15 November 2026).** Settings shows "Couldn't get the weather just
now", which is the weather service refusing, not the location. The signing profile does carry the WeatherKit
entitlement, so the likely gap is on Apple's side: WeatherKit has to be ticked twice for an App ID, under
Capabilities and again under App Services, and only the first is done by Xcode. Test builds now show the
service's own error under the message. Also reworded "or with us" to "or anyone else" (no "we" in the app).

## Settings, reviewed and regrouped (15 November 2026)

Tom: Settings felt confusing and crammed, the grouping was off, and the copy still read as machine-written,
most of all at the bottom of Weather on Today. Screens in `docs/previews/settings/`.

**What was wrong.** Nine sections, four with no heading. Help text sat under a whole group, so "A small tap
you feel when something is saved" read as describing five rows. "Look and feel" held Reminders and the
weather. iCloud sync was at the very bottom. The You screen repeated half of Settings under "Make it yours"
and "Need help?", with the rest behind "All settings".

**Now.** Seven groups, each with a heading and a small icon: You; Today (Show, Tiles, Weather); Look and feel
(Appearance and night, Units and words, Touch feedback); Away from the app (Last feed on the Lock Screen,
Reminders, Siri and shortcuts); Children (Stamps after the potty); Privacy and data (Lock with Face ID,
iCloud sync, Your data); Help (Help and about, the sample family). Test builds get an eighth.

- A line of help sits inside the row it explains. Only You keeps a line under the group.
- Rows that lead somewhere show where they stand: Weather "Off", Appearance "Same as iPhone".
- More room between groups and taller rows.
- The You screen is the photo, the name, Settings, and Help and about.

**Copy.** Shorter throughout, and no "we" or "us". Weather on Today: the three reassurances with icons became
two plain lines under "Location"; the status is a row ("Now", "Rain"); Apple's credit is one small line, the
Apple Weather mark and a "Data sources" link, which Apple requires. The night look's long notes are one
sentence each.

**Not yet reviewed:** Reminders, Your data, Help and about, Siri and shortcuts, and the tile chooser.

**Settings, second pass (15 November 2026).** Apple's guidance on settings (Human Interface Guidelines,
Settings) in short: ship good defaults, offer as few settings as possible, keep options for one screen on
that screen, and do not repeat what the system already governs. Taken from the iPhone's own Settings: you at
the head, in a card with your photo and name, and everything else beneath.

- **You and Family are one place.** The Family tab opens with a card for the person (photo, name, "Parent ·
  Ollie and Bea's family") that opens their photo and name. Children and Family and friends follow. Settings
  and Help and about are two rows at the foot. Settings no longer has a You group, and the You sheet is only
  the photo and name.
- **Weather on Today** opens with Puggle in her scene (`WeatherPreview`). With the weather off it steps
  through rain, fine, windy, snow and hot as examples, by day. With it on it shows the weather outside now.
  The "Now" row went, since the picture says it.
- **Copy** on Reminders, Your data, Help and about, and Siri and shortcuts: no "we" or "us" ("Contact us" is
  "Send an email"; "We hold none of it" is "Nobody else has a copy"), and the lines that sold ("Never a nag",
  "Nothing to set up", "No ads, no tracking, no analytics") are plain or gone.

Open, from Apple's guidance: Tiles is an option for one screen, and Today already has its own Edit, so the
Tiles row in Settings may not be needed. Appearance repeats the iPhone's own light and dark setting.

**Names and roles on the Family tab (15 November 2026, Tom).** The card at the top keeps to the person's name
and the family. In Family and friends, a person's own row reads "Alex · You", and everyone's role is a small
pill beside their name (Parent, Helper, Viewer), so "You" and the role are said once. The line under a name
is now only for someone still to join ("Invited Tuesday"). A person's own row opens their photo and name.

**Roles on the right, and Tiles out of Settings (15 November 2026, Tom).** The role pills sit at the right of
each row in Family and friends, before the chevron, so they read down one edge. Apple's list guidance puts a
row's value or status on the trailing side and its name on the leading side. Someone still to join has
"Invited Tuesday · Not joined yet" under their name; the yellow "Not joined yet" pill went, so a row never
has two pills. The Tiles row is out of Settings: Today has its own Edit, and Apple's guidance is to keep an
option for one screen on that screen.

## Play pad: first fixes, and what the review found (15 November 2026)

Tom: his son asks to stamp all the time, and the screen fights him. He does not see why the stamp stops, he
leaves the app by the bar at the bottom, there are a lot of buttons, and Draw and Stamp book are muddled.

**Built now.**
- **Ink that runs out is a setting, off unless switched on** (Settings, Children, "Stamps run out of ink").
  Without it every stamp is a full one. It was always on: eight stamps, fading, then nothing until an ink
  pad was pressed.
- **Harder to leave by accident.** On the play pad the bar at the bottom and the status bar are hidden, and a
  swipe from an edge has to be made twice. iOS lets no app stop it altogether; Guided Access does.
- **Puggle's bubbles** on Today no longer cut off flat at the top and bottom of their frame.

**What other apps and the research say** (sources in the session, 15 November):
- Pok Pok: no menus or words, one exit control at the top, eight colours, a slider to wipe the page, grown-up
  things outside the toy behind a gate. It tells parents to use Guided Access.
- Sesame Workshop and Nielsen Norman: tapping is the easiest gesture for this age and pinching the hardest;
  children rest a hand on the bottom edge, so controls there get pressed by accident; targets of about 2 cm;
  pictures, not words; parent controls that look different from the child's.
- Open-ended toys have no way to fail and nothing that runs out.

**Where the pad stands against that.** Around the paper it has a top bar of six controls (close, two page
arrows, the page's name, undo, more) and under it five tools, eight colours, the stamps and the sizes, all
at the bottom where a resting hand lands. The paper is a card with margins, not the whole screen.

**Icons in dark, not solved.** Tom finds them hard to read. A soft body behind each icon was tried and made
little difference, so it was taken out. Two ways on, not yet drawn: solid pale shapes with dark detail, or
the simpler drawing with fewer inner lines.

**Play pad rebuilt (15 November 2026), on Tom's four choices.** Screen: `docs/previews/play/pad-full-screen.png`.

- **The paper is the whole screen.** No card, margins or corners.
- **One strip at the top, pictures only:** stamp or crayon as two large buttons; the eight colours as round
  dots; and, while stamping, the stamps. Nothing is at the bottom, where a small hand rests.
- **Grown-up things are behind one round button that has to be held** (as Close is): the other pages, all
  five tools and the sizes, undo, Save to Photos, a new sheet, and three steps for Guided Access.
- **One door.** Play on Today opens the pad with the stamps ready. The stamp book is on each child's page
  (Family, the child, Stamp book). `PlayShelfView` is kept in the code, unused.

Raised by Tom and not decided: a tab of its own for stamps or achievements. Not yet tried by a child.

**A tab for play, drawn (15 November 2026).** Tom asked whether stamps or achievements could have a tab of
their own, and said books are to come: Puggle and friends' stories, picture books and lift-the-flap books.
Drawn in `docs/previews/play/play-tab.png` (`docs/tools/make_play_tab_mockup.py`): the app as built with four
tabs; a Play tab with what exists now (a big button into the pad, each child's stamp book, stickers earned);
and the same tab once there are books, with shelves of stories and lift-the-flap books. The book titles on
the drawing are placeholders. Not decided: whether to add the tab now or with the first book, which families
see it, and its name.

**Feedback notes, and a speed check (15 November 2026).**

- **Feedback notes** (`FeedbackView`), in Settings under Test builds only: a field, "What did you notice?",
  and Save note. Each note keeps its date and the build it was made on. Notes are listed newest first, can be
  swiped away, and Copy all notes puts them on the clipboard as plain text. They stay on the phone; the app
  sends nothing.
- **History and Insights with a long history.** Measured on the simulator with 5,400 entries on disk. Opening
  History took about 175 ms on the main thread, of which about 50 ms was grouping entries into days; Insights
  took about 125 ms, in drawing its chart. Neither stalls, so nothing was changed. A phone is several times
  slower than this Mac, so History may take around half a second to open on a long history. If it does, the
  grouping into days is the part to keep between changes.

**TestFlight, 15 November 2026, 19:20 or so:** the ninth upload of 0.1.0, from commit 635fb99. It carries
Settings regrouped, the card and role pills on the Family tab, Puggle on the weather page, the full-screen
play pad with endless ink by default, the bubbles fix, and Feedback notes. No new fields in the data model.

**Next, in order (planned with Tom, 15 November):** let build 9 settle on both phones; dark icons, two
options drawn to choose from; Today rebuilt child-first, its own build; the family Live Activity card, facts
that open their sheet and the tile widget, its own build; the first book for Play; documenting flows in
Figma once Today has landed. Parked: the Play tab until there are books, an iPad version, the reference
pages and screens PDF, the tile chooser and Help answers, updating Xcode.

**Icons in dark, options drawn (15 November 2026).** Tom: they need thinner lines in dark, and the yellow
should follow the dark palette, since yellow beside the pale line lacks the contrast it has in light. Sheet:
`docs/previews/icons/dark-options.png` (`docs/tools/make_icon_dark_options.py`). As now (line at 0.8 of its
light weight, Wattle); A, line at 0.62; B, line at 0.62 with a deep mustard `#B8861B`; C, line at 0.62 with
dark amber `#86641A`; D, line at 0.5 with deep mustard. Not installed.

**Icons in dark: option B, and the potty (15 November 2026).** Tom chose B. In dark the icons' line is now
0.62 of its light weight (`DARK_LINE` in `docs/tools/make_icons.py`; it was 0.8), and the default yellow is a
deep mustard, `#B8861B`, with `#8F6A18` at night (`Palette.iconYellow`). Light is unchanged. A colour of the
person's own, or each child's colour, is left as chosen in dark. The mustard is new and not yet in the brand
book.

The potty's colour is now the opening alone, as a filled oval; the whole base was in yellow, which Tom found
too much. The highlight line on the base went with it. In the app: `docs/previews/icons/in-app/dark-mustard.png`
and `light-potty.png`.

**The nappy's middle (15 November 2026).** Tom: the upright line looked odd; look back at the reference sheet.
The larger drawing now has two short curved creases across the front, as the reference has, and the
waistband seam and upright fold are gone. Risk noted: with the two tabs above them, the curves can read as
eyes and a smile. Two short straight dashes would avoid that if it bothers.

**The nappy, with a waistband (15 November 2026).** Tried after looking at how a nappy maker draws one
(Tooshies; looked at only, nothing copied): a waistband joining the tops of the two tabs, and nothing in the
middle. The curved creases are gone, and with them the face. Tooshies' own SVGs are only interface icons;
its drawn icons are PNGs.

**The nappy, with tabs past its sides (15 November 2026).** After looking at how others draw one (Kit & Kin,
Tooshies, The Honest Company and the first of some 1,200 on the Noun Project; looked at only): nearly all
have a waistband, tabs at the top corners and two leg curves, and leave the front clear. Many of the clearest
have tabs that stick out past the sides. Ours now does: the body is a little narrower and drawn in two
pieces, top and bottom, so each tab lies over the edge. The waistband between the tabs stays.

**The nappy's tabs, pulled in (15 November 2026).** Tom: the overhang was a bit too much. The tabs now stick
out by a little over one unit of the 24 (it was two and a half), and the body is wider again to meet them.

**The nappy's waistband at full weight (15 November 2026).** Tom: the waist line should be as thick as the
other lines. It was drawn at the fine weight kept for small details; it is now one of the icon's own lines.
It appears on the larger drawing only (32 points and up), as before.

## Icons that move, after Apple's symbol effects (15 November 2026)

Tom asked what could be taken from SF Symbols for animation and colour. Apple's guidance in short: a bounce
says something happened; a breathe or pulse says something is going on; a replace says a state changed;
variable colour shows a value that changes; a wiggle calls attention; use each sparingly, for one purpose.
Puggle's icons did not move at all. Three effects are built, the three that work with the icons as layered
pictures:

- **Bounce on save.** A tile's icon bounces once when an entry of its kind is saved (`ActivityIcon.bounce`).
- **Breathe while running.** The colour inside the feeding tile's icon fades down and up while a breastfeed
  is running. Only the colour moves; the line stays steady (`ActivityIcon.breathing`).
- **Moon to sun.** The sleep button has an icon: a moon on Start sleep, a turn-back arrow on Cancel, a sun on
  Woke up, changing with Apple's replace effect. These three are Apple's symbols, not Puggle's drawings.

With Reduce Motion on, the bounce and the breathe do not play. Not seen in motion by anyone yet.

Not built, and why: drawing an icon on stroke by stroke, and colour that rises inside a shape (a bottle
filling), need the icons as shapes the app draws, not pictures. Making them true custom SF Symbols would give
every effect, and is a project of its own.

**Drawing on (15 November 2026).** Tom's favourite of Apple's effects, and it is built. When an entry is
saved, its tile's icon draws itself on, stroke by stroke, in under a second, and its colour comes in once the
outline is nearly there. It takes the place of the bounce wherever the app has the icon's strokes, which is
the larger drawing of every icon (32 points and up); smaller icons still bounce.

How: `make_icons.py --install` now also writes each icon's path data to `app/Puggle/Resources/IconStrokes.json`.
The app reads it (`IconStrokes`), turns the path data into paths (`SVGPath`, which handles the arcs the icons
use) and draws them as far as a moving point (`IconLines`). Each stroke takes time in step with its length.
In dark the drawn line is thinner, as the picture is. Reduce Motion: nothing plays.

Recordings from the simulator: `docs/previews/icons/motion/draw-on.gif` and `bounce-breathe-replace.gif`,
made from a screen that plays the effects by themselves ("-debugFx 1").

## Drawing on, second pass, against Apple's guidance (15 November 2026)

Tom asked for a second pass on the draw animation against SF Symbols' Draw, reading the guidance closely.
Read: the Human Interface Guidelines page on SF Symbols, the Symbols framework's Draw On and Draw Off, and the
whole WWDC25 session "What's new in SF Symbols 7".

**What Apple says, and what was wrong with the first pass.**

| Apple's guidance | First pass | Now |
|---|---|---|
| Each path has a start and an end, so a direction, chosen for the symbol's design and meaning | Whatever order and direction the generator happened to write | Set by hand for all 20 icons (`DRAW` in `docs/tools/make_icons.py`) |
| By layer is the usual playback: each layer starts a little after the last, overlapping | One stroke at a time, in a line | Motion groups that start staggered; whole symbol and one at a time also there (`DrawPlayback`) |
| Something symmetrical can draw from its middle, both ways | No | Yes: the nappy's top, the waistband, the bottle's teat |
| A closed shape draws one way round, clockwise by default | As written, some anticlockwise | Clockwise, from a chosen starting point; the moon alone runs the other way, as a C is written |
| Parts that are not drawn "appear in" | The colour faded in late; filled details (the moon's sparkles) vanished and popped back | Colours and filled details fade and grow into place in turn; a level or a thermometer's column rises from its foot |
| Draw On brings a symbol into view, Draw Off takes it away; a bounce says an action occurred | Draw on from nothing to mark a save, leaving the tile blank | On a save the line fades to a faint copy and is drawn over, colours staying: the look of Apple's Variable Draw. The tile never goes blank |
| Draw Off can follow the same direction or go back the way it came | None | Both (`IconDrawView.Phase.off`) |
| Use animation judiciously, each for a clear purpose | One use | One use: a save. Capped at 1.1 seconds by layer, about 0.6 to 0.85 on a save |

**The rules the annotations follow.** The main shape first, then what sits on it. Top to bottom and left to
right, as a hand would. Something symmetrical from its middle. A closed shape clockwise. A direction that
says what the thing does where it has one: steam rises, a level fills, ticks are counted down a ruler. A
stroke that joins another starts from the end where the other already is, so it never begins in mid-air.

**How it is built.** The generator writes each icon's strokes, in drawing order with their group, track and
way of drawing, and its colours, to `IconStrokes.json`. The app (`app/Puggle/Design/IconStrokes.swift`)
turns each stroke into points, arranges them (`IconDrawing.arrange`), works out a timeline for the playback
asked for (`timeline`), and draws the icon at a moment on it (`IconDrawView`). At rest the icon is still its
picture; the drawn version is the same shapes from the same source, and was checked against the picture for
all 20 icons in light and dark.

**The sleep button** uses Apple's real Draw effects on iOS 26, since its moon and sun are Apple's symbols:
the old one is drawn off, then the new one comes in (`DrawnSymbol`). Seen on the simulator: the sun's ring and
rays draw off; the moon fades in, because Apple's moon is not annotated for drawing. Before iOS 26 it uses
the replace effect.

**Not matched, and why.** Apple gives no timings, so the pace and easing are chosen. A filled detail does not
travel along a stroke as Apple's attachments do. There are no weights to keep in step. Variable Draw as a
value that can be set (for progress) is not offered. Apple says to draw whole shapes and not cutouts; the
nappy's body is two pieces with gaps for the tabs, drawn one after the other so it reads as one stroke.
Apple's own answer for "an action occurred" is a bounce; drawing over is used here because Tom prefers
drawing, and it is the nearest thing in Apple's vocabulary. Nothing in the app yet draws an icon on as it
arrives, which is what Draw On is for; the new row in Today so far when an entry is saved would be the
place, and needs the small drawings' strokes.

**To look at.** `docs/previews/icons/motion/draw-second-pass.gif` (draw on and off; the three playbacks;
Apple's Draw on the sleep button; the two ways to answer a save), `draw-every-icon.gif`, and
`draw-guides.png`: every icon as its picture, drawn whole, at 25, 50 and 75 per cent, and with its strokes
marked as Apple marks guide points (a ring where a stroke starts, a dot where it ends, a colour for each
group). Made from "-debugFx 1", "-debugFx 2" and "-debugDrawSheet 0" (and 1).

## Breastfeeding icon, after the International Breastfeeding Symbol (15 November 2026)

Tom asked whether the International Breastfeeding Symbol could be an alternative for breastfeeding, drawn to
match the set. The symbol is by Matt Daigle (2006) and its maker gave it to the public domain, so it can be
used, redrawn and sold in an app.

**What was drawn.** Four versions, `SYMBOL` in `docs/tools/make_icons.py`, on the 32 canvas at the set's
weight with round ends and one colour:

- **Symbol, in line.** The parent's head, a closed body, and a forearm under the baby. The baby's head is a
  plain disc of colour with no outline.
- **Symbol, in colour.** The same, with the parent in colour and the baby's head cut out. Nearest the symbol.
- **Symbol, baby outlined.** The baby's head drawn as the parent's is. Kept, not recommended: with colour
  inside an outline it can read as an eye when small.
- **Symbol, one stroke.** The body as one stroke that hugs the baby, open where the hands pass.

Under 24 points the forearm is left out. None carries a breast or a skin colour, so the skin tone setting
has nothing to do for these.

**Not decided.** Which version, and whether it replaces the current drawing or sits beside it as a choice.
Nothing is installed in the app. The figure is narrower than the other icons, so on a tile it looks a little
smaller than the bottle beside it; if one is chosen it is worth drawing it a touch larger.

**To look at.** `docs/previews/icons/breastfeeding-symbol.png` (each beside the bottle, nappy, sleep and
solids icons on tiles, in light and dark) and `breastfeeding.png` (all the choices). The sheet is made by
`docs/tools/make_breastfeed_symbol_sheet.py`.

**A parent holding a wrapped baby (later, 15 November 2026).** Tom sent a stock line drawing of a parent with a
swaddled baby and asked whether it was too detailed. As drawn, yes: the neckline, the sling's folds, the ear
and the baby's face would close up at 40 points and vanish at 17. Its idea is drawn afresh for the set as
`HELD` in `make_icons.py` (the stock drawing is not copied or kept): a head with a parting in a fine line,
shoulders, one arm that runs on under the baby, and a wrapped baby. Three versions: the wrap in colour, the
whole baby in colour, and in line with one fold. Under 24 points the parting and fold are left out. On a
tile these are busier than the symbol versions; large, they are warmer. Not decided; on the same sheets.

**The short list (later, 15 November 2026).** Tom still rates the earlier "Parent and baby" (from the first
five choices). Three are in the running: Parent and baby, Symbol in line, and Held with the wrap in colour.
`docs/previews/icons/breastfeeding-runners.png` shows them with the current icon. Not decided.

**The symbol with tummy time's baby (later, 15 November 2026).** Tom asked for Symbol in line to use the
baby's head from tummy time (outlined head, hair in colour, a dot for an eye). Two more in `SYMBOL`:
"baby with hair" and "baby with hair and eye". Tummy time's head is large for its line; held inside a body it
has to be smaller, so the body is wider, the fringe has no line of its own, and the forearm stops at the
baby. With the eye, a ring with a dot inside the body can read as an eye or a lens; without it, it reads as a
head with hair. Both are on `breastfeeding-runners.png`. Not decided.

**Parent and baby without the blue (later, 15 November 2026).** Tom: Parent and baby still works, but drop
the blue; the yellow can be for the hair alone. Two more in `ALTERNATES`: "hair in colour" (the parent's
fringe and bun only) and "both with hair" (the same, with a little hair on the baby, as tummy time has).
One colour now, like the rest of the set. The first drawing, with blue, is kept. On
`breastfeeding-runners.png`. Not decided; nothing installed.

**Chosen: Parent and baby, hair in colour, refined (later, 15 November 2026).** Tom chose Parent and baby
with colour on the parent's hair only, and asked for cleaner lines, the eyes touching edges above all.
`ALTERNATES['held-refined']` in `make_icons.py`:

- The fringe sits higher and the parent's eye is lower and smaller, so the eye touches neither the fringe nor
  the edge of the head.
- The baby is tucked under the parent's chin. The neck line and the wrap line are gone.
- The body is one line: down the back, round, and up the baby's far side, so it reads as the holding arm.
- The near forearm stops short of the baby and the body. Nothing piles up under the baby now.

The drawing before is kept as `held-hair`. Not yet installed in the app: that needs the stroke order for
drawing on, the small drawing, the widget glyph, and a decision on the skin tone setting, which this
drawing has no use for. `breastfeeding-runners.png` shows it with the current icon and the one before.

**The body line, and the faces (later, 15 November 2026).** Tom: the parent's bottom line can finish under
the baby's head, not wrap up its far side; and should the faces have eyes or smiles? The body line now ends
under the baby with a small lift (`NURSE_BODY`; the wrap is kept as `held-wrap`). Faces: a closed eye is a
small arc, open side up, and one alone in the middle of a round head reads as a smile. Five faces are in
`NURSE_FACES`: closed eyes turned to each other (now the drawing's face: the baby's eye moved to the
parent's side of its head), the baby's eye in the middle, open eyes, parent closed and baby open, and eyes
with smiles. At 24 points and under no face is drawn. `docs/previews/icons/breastfeeding-faces.png`.
Not decided; not installed.

**Closed eyes that are not mouths (later, 15 November 2026).** Tom: closed eyes, but they still look like
mouths. A single half circle on a face is a smile wherever it sits. Three answers in `NURSE_FACES`, drawn
with `lid` (a shallower curve than `eye`): two closed eyes on the baby and one tilted lid on the parent (now
the drawing's face: a pair cannot be a mouth), two on each, and one flat tilted lid each.
`docs/previews/icons/breastfeeding-eyes.png` shows the three; `breastfeeding-faces.png` has all eight.
Not decided; not installed.

**Tummy time's eye (later, 15 November 2026).** Tom: take the eye from the tummy time baby. That is a dot
set to the side the head faces. Two more in `NURSE_FACES`: the dot on both (now the drawing's face), and
the dot on the baby with the parent's closed lid kept. A dot cannot be read as a mouth, and it ties the
drawing to tummy time. `breastfeeding-eyes.png` shows the two. Not decided; not installed.

**The eyes, side by side (later, 15 November 2026).** Tom is unsure about the eyes. `NURSE_FACES['none']`
adds the drawing with no faces, and `breastfeeding-eyes.png` now sets five side by side (no faces, dot on
both, dot on baby, pair on baby, pair on each), large in light and dark and on a tile. Not decided.

**Settled, bar installing (later, 15 November 2026).** Tom: no faces, and the baby's head must not touch the
parent's. `NURSE_APART` in `make_icons.py` is now `ALTERNATES['held-refined']`: hair in colour, no faces, the
baby a little smaller, lower and further out, clear of the chin by about a line's width, the body line
running on under it and the forearm stopping short. The tucked-in version is kept as `held-tucked`, and the
face options keep the tucked-in baby they were drawn on. `breastfeeding-runners.png` shows it with the
current icon. Not installed: that needs its draw-on stroke order, the widget glyph, and a decision on the
skin tone setting, which this drawing has no use for.

**Where the colour goes (later, 15 November 2026).** Tom asked how Apple would handle this in SF Symbols.
From memory, not re-checked: their figures have no faces, no hair and no gender; heads stand clear of
bodies by a gap about a stroke wide; and the accent goes on the subject. There is no breastfeeding symbol
to copy. Two more in `ALTERNATES` try the last point: `held-baby-colour` (the baby's head in colour, the
parent's fringe and bun in line only) and `held-baby-plain` (the same with no hair at all).
`docs/previews/icons/breastfeeding-accent.png` sets them beside hair in colour. On a tile the baby's head
gives a clear spot of colour where the hair is a sliver. Not decided; not installed.

## Breastfeeding icon: a parent and baby, in the app (15 November 2026)

Tom, after trying the colour on the baby: the parent's hair in yellow works better; go with that for now.
So the chosen drawing (hair in colour, no faces, the two heads apart, the body line finishing under the
baby) is now the app's breastfeeding icon, in place of the breast.

- `ICONS['breastfeed']` in `docs/tools/make_icons.py` is `NURSE_APART` brought from its 32 canvas to the
  set's 24 with `place` (scaled by 0.75 and centred). The small and regular drawings are the same lines at
  the set's two weights.
- It draws on in this order: the parent's head, the hair, the body down and round, the forearm, the baby.
- It has no skin colour, so no icon has a fixed colour any more. Installing now removes a layer a drawing
  no longer has (the two `-fixed` image sets went), and the footers under Icon colour in Settings no longer
  say "Skin tones stay as they are."
- The breast is kept as `ALTERNATES['breast']`, and every other option stays on the sheets.

76 tests pass. Seen in the simulator on the every-icon sheet in light and dark
(`docs/previews/icons/in-app/breastfeed-parent-and-baby.png`): the picture and the drawn version match.
Not seen on a phone, on the feeding sheet with a feed running, or in a widget. "For now": Tom may change
it again.

## Backlog (started 15 November 2026)

Parked by Tom, to come back to. Not planned work.

- **Draw animation.** Left as it is: on a Today tile when an entry is saved (drawn over a faint copy), and
  Apple's draw on the sleep button. Still open: drawn over a faint copy or from nothing; drawing on the new
  row in "Today so far" (needs strokes for the small icons); drawing on when a screen first appears; a
  partly drawn icon as a value.
- **Play tab.** On hold until there are books to put in it.
- **Documenting the flows in Figma.** After Today is rebuilt.
- **The "What was logged" ring on Insights: a second pass.** Tom, 16 November 2026: leave it untouched for
  now, but revisit it; he likes the style. It counts entries, which is about the logging and not the baby.
  Ideas for the pass: keep the ring's look and give it something that means more (the day shared out
  between sleep, feeding and awake time; or the week's sleep by day and night), or keep the tally and move
  it under a quieter heading.

**TestFlight, 15 November 2026, 22:28:** the tenth upload of 0.1.0, from commit 24ffe0a, pushed to GitHub
the same evening. It carries the icons in dark (thinner line, Banksia for Wattle), the potty and nappy
redraws, icons that move (draw on a save, breathe while a feed runs, Apple's draw on the sleep button) and
the parent-and-baby breastfeeding icon. No new fields in the data model. Banksia's naming and the palette
board came after and are not in it; they change no behaviour.

## Today, children first: built (15 November 2026, late)

Built from the two decisions above ("Today with the snapshot" and "where everything else is logged") and
their drawings. Not on a phone yet; build 10 does not have it.

**What Today is now.**

- **A card for each child** (`ChildCard` in `Features/Today/ChildCard.swift`): the avatar, name and age (tap
  for their day so far, as before), the sleep button, and a plus.
- **Three facts, each a button.** A baby: Fed, Awake or Asleep, Nappy. An older child: Awake or Asleep, Ate,
  and the potty if they are training, else the nappy. "A baby" follows milk: a bottle or breastfeed in the
  last two days, or under a year old and taking either. Tapping Fed, Ate, Nappy or Potty opens that log
  sheet for that child (Fed asks bottle or breast when the child takes both, and opens the timers while a
  feed runs). Tapping Awake opens a past sleep; tapping Asleep sets when they woke.
- **One line under the facts.** A medicine that is due comes first; then a running feed; then what comes
  next ("Next nappy around 22:50"), which goes once its time has passed. Nothing while asleep.
- **The plus** opens the rest of that child's actions inside the card, four across, and turns to a cross.
  Opening one child closes the other. What the facts already log is left out of the grid.
- **One child:** no plus. Their actions sit open under the card as tiles, three across.
- **A sleeping child goes first**, in night colours.
- **The sleep button** shows while asleep, from 5 pm to 7 am, for a child with a daytime sleep in the last
  two weeks, and for any child under 18 months. That last part is an addition to the decision: without it a
  new baby with nothing logged would have no sleep button at midday.
- **Siblings together** stays inside the log sheet, which still offers the other children and Everyone.
- **The date has gone from the top** (Tom, the same evening: "is today's date actually useful? I don't
  think so"). The greeting is the heading ("Afternoon, Tom") and the line about the day sits under it.
- **Settings, Today, Layout:** "Children first" (the default for everyone) or "Shared tiles", which is the
  earlier Today unchanged, with its tile chooser.

**Not built.** The setting on each child for which actions show under them: for now it is everything the
child uses, by age and their setup answers. The shared tiles' "Tiles on Today" chooser has no part in the
new layout.

**Checked.** 80 tests pass (four new, for which facts show and when the sleep button shows). In the
simulator with the sample family: both layouts, light and dark, a child asleep, the plus opening, and a fact
opening its sheet for the right child (`docs/previews/today/built.png`, `built-open.png`). Not seen: a
family of one child, three children, the largest text sizes, a viewer, "Just logging", a running
breastfeed, or anything on a phone.

## Milk today, and reading a tin (15 November 2026, night)

**Why.** Clara: it is useful to see how much milk the baby has drunk through the day. The family goes by the
tin: at 6 months theirs says 210 ml of water and 7 scoops a feed, 4 feeds in 24 hours, so about 840 ml and
28 scoops a day. Every baby is different, but it gives a rough figure to see a day against, and so to
notice when something is off (unwell, a regression, a milestone). Tom tried to read their tin and sent the
result: the reader "needs a lot of work".

**What went wrong with the tin.** Tom's two photos of the tin were run through the same text recognition
the app uses. On a round tin:

- The right-hand columns (scoops, feeds) sit higher than their rows, by most of a row in the wider photo. Put
  back into rows by height alone, numbers landed in the row above or below.
- Some single digits out there were not read at all.
- The tin's headings are on three lines, so the first row of the table ("Birth-1 week", an age the reader
  did not know) was taken for the headings.
- "7lb" was marked as doubtful, as a 7 followed by a letter that looks like a digit, and so was every weight
  with a decimal point. Most of the table was highlighted.
- A second photo of the same table was joined on as if it were another part of it, which made a row of its
  own from a misread age and ran three cells together.

**The tin reader now** (`Puggle/Data/FormulaReader.swift`; the medicine box keeps the plain reader).

- Each piece is told apart by its unit: "210ml" is water, "8.0 kg" and "18lb" are weight, a bare number is
  scoops or feeds. The columns are always Weight (if the tin has one), Water, Scoops, Feeds in 24 hours.
- **Scoops are worked out, then checked.** The tin says how much water a scoop takes ("1 level scoop to
  each 30ml"); if the photo missed that, the usual amounts are tried against the scoops that were read. A
  scoop count that was not read is filled in from the water and marked for checking.
- **The slant is measured** from the scoops that were read: the slant at which the most of them agree with
  their water. The feeds are then put in their rows with the same slant.
- **A feed count that was not read is left empty and marked.** It is never guessed. On Tom's photos three or
  four of the seven were not read, so those are typed in from the photo.
- **Two photos of one table** fill each other's gaps. Rows pair up in order when both found the same number,
  so a misread age cannot add a row. Where they disagree the first stays and the cell is marked.
- A weight is never marked. "Birth-1 week" is an age that starts at birth.

**Milk today** (`Features/Today/MilkToday.swift`).

- On a child's card on Today, once there has been a bottle: "510 ml today · Tin suggests about 900 ml".
- At the top of the child's day: the total and the number of bottles, a quiet bar against the tin, and the
  tin's own figures ("The tin suggests about 900 ml a day at 3 to 5 months: 5 feeds of 180 ml, 30 scoops.
  Every baby is different."). The bar stops at full: there is nothing to go over.
- The tin's figure comes from the row for the child's age, and only if that row has both water and feeds.
  A tin saved before today has no feeds column, so it gives no figure until it is read again.
- Bottles only. A breastfeed has no amount. "Just logging" shows none of it.

**Checked.** 87 tests pass. Seven are new and use the text read from Tom's two photos: every row gets its
water and scoops in both, the feeds that were read are in their own rows, and the two photos together make
seven rows. In the simulator with the sample family: the line on Today and the card in the day
(`docs/previews/today/milk-today.png`). **Not checked: reading a real tin on a phone.** The full photo on the
phone is sharper than the screenshots used here and may read more digits or different ones; other brands'
tables have not been tried.

## The top of Today: greeting and one line (15 November 2026, night)

Tom, asked one by one before the next build:

- **Heading:** a greeting by time of day, with the name when it is set. "Morning, Tom" from 5, "Afternoon,
  Tom" from 12, "Evening, Tom" from 5 pm, and a plain "Hello, Tom" from 10 pm to 5 am. No date.
- **The line under it** says one thing at a time, in place of "22 things logged today". Tom chose last
  night's sleep, the day in numbers, who is asleep or feeding, and "anything else important to see at a
  glance". Not chosen: what comes next (each card has its own line for that).
- **An empty day** shows the weather, if it is switched on.

**Built** (`Features/Today/TodayHeading.swift`). The line is the first of these that applies:

1. A regular medicine that is due: "Due for Ollie · Calpol · 14:00". This is the "anything else important".
2. Who is asleep: "Bea has been asleep for 40 min.", or "Bea and Ollie are asleep."
3. Who is feeding: "Ollie is feeding."
4. From 5 to 10 in the morning, last night's sleep: "Ollie slept 9h 20m last night · Woke twice".
5. The day in numbers, a line for each child with anything logged, three at most: "Ollie: 6 feeds, 510 ml ·
   1 meal · 8h 57m asleep · 4 nappies". The same counts the widgets show.
6. Nothing logged yet: the weather, if it is on and under three hours old: "18° and raining outside." The
   temperature is now kept with the weather for this. With the weather off, nothing.

"Just logging" says only who is asleep. 92 tests pass (five new). Seen in the simulator at 8 am, 2 pm and
11 pm with the sample family (`docs/previews/today/heading.png`). The weather line has not been seen: the
simulator build has no weather service. With two children the numbers run to three lines of text, which
pushes the cards down; that may want shortening once it has been lived with.

**The line stays on one row (later the same night).** Tom: with two children the day in numbers could show
them one after another, or scroll like a long song title in Music. It does both (`GlanceLine` in
`Features/Today/GlanceLine.swift`): each child's line takes its turn, fading to the next after about four
and a half seconds; a line too long for the row waits, slides to its end at reading pace, rests, then gives
way. The edge it runs off is soft. A single line that fits stays still. With Reduce Motion on, or at the
largest text sizes, nothing moves and every line is shown in full, wrapped. VoiceOver reads all of it at
once. Seen in a recording from the simulator (`docs/previews/today/heading-line.gif`); Reduce Motion and
the largest text sizes not seen.

## History after the import: slow to scroll, and entries with no child (15 November 2026, late)

Tom, on build 10 with Clara's import synced to his phone: many imported entries show no child and no "by",
and History gets laggy as it scrolls.

**Slow to scroll: fixed.** Two causes, both in `HistoryView`.

- The days were worked out afresh every time the screen was drawn, twice: every entry filtered, grouped by
  day and sorted. After an import that is thousands of entries on each redraw, and the screen redraws
  whenever anything in the store changes, which during a sync is constantly. The days are now worked out
  when something changes (the number of entries, a filter, or a change in the store, once the flurry has
  ended) and kept in between.
- Each row went back to the disk for its child as it scrolled into view. The entries are now read whole,
  with who each is for, in one go.

**No "by": by design, now said.** The export file does not say who logged an entry, so an imported entry
has no author. The row now says "Imported" where "by Tom" would be.

**No child: not fixed, cause not confirmed.** The importer attaches the child to every entry it makes, so on
Clara's phone they have one. An entry and the link to its child are separate records in iCloud, and after an
import of thousands the links can arrive after the entries, or a batch of them may not have gone up. The
iCloud sync screen now counts entries on this phone with no child (of the kinds that always have one), so
the two phones can be compared: if Clara's says none and Tom's number is falling, it is still arriving; if
Tom's stays put, links were lost and need sending again. If that is what it turns out to be, the lasting fix
is to keep the child on the entry itself as well, which is a new field and so a schema deploy.

92 tests pass. Seen in the simulator on a long sample history. The speed on a phone with the real import is
not measured.

**TestFlight, 15 November 2026, about 23:25:** the eleventh upload of 0.1.0, from commit afa4656, pushed to
GitHub first. It carries Today children first, the greeting and its one-row line, milk today beside the
tin, the reader for formula tins, and Banksia's name. No new fields in the data model. It does not carry
the History fixes (sorting once, "Imported", the count of entries with no child), which came after.

## Questions for Tom (started 15 November 2026)

Open questions, kept here so they are not lost between sessions. Ask them when he is back; strike one out
with its answer and the date when it is settled.

1. **On Clara's phone, do the imported entries show the Sam chip in History?** For example the 02:57 bottle
   on Saturday 14 November, which has no child on Tom's phone. Tom will check on 16 November. If yes: the
   links are still arriving on Tom's phone, or were lost on the way; compare the "entries with no child"
   count on the iCloud sync screen on both phones (needs a build with it, 12 or later). If no: the import
   itself left them off, and the importer is where to look.
2. ~~Build 12?~~ Uploaded 16 November 2026.
3. **Did the Kendamil tin read properly on build 11?** Which cells were left empty or wrong.
4. **The weather line on an empty day:** does it show on a phone, and read well?
5. **On a save, the tile's icon:** drawn over a faint copy (as now) or from nothing.
6. **The setting on each child for which actions show under the plus:** still wanted, or is "everything
   they use" enough?
7. **Sleep button for any child under 18 months:** an addition to his decision. Keep it? *Answered
   19 November 2026: Tom found it missing for a 2½-year-old with no naps logged. Now any child under four.*

## Stories: research, a story bible and a first book (16 November 2026)

Tom asked for research on books for children up to five (Miffy, Spot, The Very Hungry Caterpillar, Zog,
Mr Men, Richard Scarry, Bluey, The Gruffalo), then story outlines, character profiles and a start on the
stories. This is the "first book for Play" from the plan.

- **Research:** `reports/Picture books for under fives.md`, from five sets of notes in `research_notes/`.
  Several sources could not be opened; the report marks what is unverified.
- **Tom's choices:** the first stories are for toddlers of 2 to 4; the first book is a lift-the-flap search;
  plain prose with a refrain; the friends are neighbours along the creek.
- **Drafts**, now in the puggle-book repository: `story-bible.md` (what the stories are for, the engine, the creek and its five
  homes, the rules, profiles for all ten characters, twelve outlines) and `one-boot.md` (the
  first book, eleven pictures, about 190 words).
- **Agreed to try:** the new characters for Kip, Digby and Sunny (see the note under Character names).
- **Not done:** nothing drawn, nothing built in the app, nothing read aloud to a child, and no name or
  trademark search.

## Insights, reviewed (16 November 2026)

Tom asked for a review of Insights before build 12, going back to the references he gave for charts:
Gentler Streak, Apple Fitness and others.

**What could be found of the references.** One message on 13 November carried four pictures and two Mobbin
links: Apple Card's weekly spending (Week, Month, Year; one big figure; a bar for each day; a list by
category), the Apple Card home screen, and a "category breakdown" ring with a figure in the middle, which is
the pie chart Tom liked. Insights as built follows those. Gentler Streak and Apple Fitness were named in
words in that and other messages, but no pictures of them are in the record, so their charts were looked at
afresh on Gentler Streak's own site.

**What Gentler Streak does that Insights does not.**

- **Your own usual range.** Its main chart, the Activity Path, is a soft band showing what is usual for you,
  from your own history, with a dot for each day. There is no target. A day is inside the band or outside it.
- **"Above typical", in words, beside the number.** One plain phrase says how today stands.
- **A recap in cards.** Each card is a short sentence, one big figure, a small note against the month
  before, and a small chart of its own kind: stacked bars, a ring, an area, rows. Apple's award citation
  praised this view as "less about hard comparisons and more about progress".
- **A ring as a clock,** with a marker for now (its cycle view).

**What Apple Fitness adds.** Trends: a short list of what is changing against your own past, each with an
arrow, in a sentence.

**What is weak in Insights now.**

- The week's figure is a total ("88h"). A parent thinks in days.
- Nothing shows what is usual for this child, so an odd day cannot be seen.
- Nothing is set against the week before.
- The ring counts entries logged. That is about the parent's logging, not the baby.
- Today's bar is a part-day and reads as a drop.
- Nothing shows when in the day things happen.

**Drawn, not built:** `docs/previews/insights/next.png` (`docs/tools/make_insights_mockup.py`), beside
Insights as it is. A chart of the week against the child's own usual range, with "Within Ollie's usual" in
words; a recap in cards (nights, day and night, milk beside the tin, feeds, nappies, firsts), each against
last week; the child's usual day round a 24-hour clock; and "What is changing", three sentences with
arrows. The ring Tom liked is kept, for splits that mean something (bottle and breast). All of it is the
child against their own past: nothing to reach and nothing to beat. Waiting on Tom to say what to build.

**Built (16 November 2026).** Tom chose all four parts, and "plainly, no colour change" for a day outside the
usual range. He was not sure which ring the question about the count meant, so "What was logged" stays for
now, moved to the foot of the screen, until he says.

- **The usual-range chart** replaces the bars. Each day is a dot on a soft band of what is usual for this
  child: the middle half of their own four weeks before. The figure is the average for a day, not the
  week's total, with "Within Ollie's usual", "More than Ollie's usual" or "Less than Ollie's usual" under
  it, in the same colour whichever way. Tap a day to read it. With under a week of earlier days there is
  no band, and a line says it shows after a week or so.
- **Whole days only.** The stretch ends yesterday ("9 to 15 Nov"). Today is not over, and a part-day
  beside whole ones read as a drop; today is on the Today tab.
- **The recap in cards,** each set against the stretch before: nights (the longest stretch), day and night,
  milk beside the tin, feeds (a ring of bottle and breast where there are both), nappies or potty as a
  tally, and firsts. "About the same" within a twentieth.
- **The usual day:** a 24-hour ring from the last two weeks, with the night, the naps, where feeds usually
  fall, a marker for now, and "Asleep" or "Awake, about now, most days".
- **What is changing:** the sentences Patterns already works out, each with an arrow. Neither way is good
  or bad.
- The sums are in `Puggle/Data/InsightStats.swift`, worked out once when the entries change; the views in
  `Features/Insights/InsightCards.swift`. Year is not built; Patterns stays as the third choice.

100 tests pass (eight new). Seen in the simulator on a long sample history, in light
(`docs/previews/insights/built.png`). The sample is very regular, so its usual band is a thin line; a real
child's will be wider. Not seen: dark, Month, a child with a few days of entries, the largest text sizes,
or a phone with a real history.

## The rounded San Francisco, everywhere (16 November 2026)

Tom, after seeing the Apple Card screens again: switch the app's font to the rounded San Francisco, as it
is more legible. Done with one line at the app's root (`.fontDesign(.rounded)`), so every piece of text in
a system style follows it, sheets included. The navigation titles and tab labels are drawn by UIKit and do
not follow that, so they are given the rounded face in `PuggleApp.init`. The three widgets and the Lock
Screen card have it too. Headings in the display type (the greeting, "This week") are unchanged. The
Dynamic Island keeps the system's own. 100 tests pass; the app and the widgets build. Seen on the four tabs
in the simulator in light (`docs/previews/rounded-font.png`); the widgets and Lock Screen card not seen.

**The ring's edges (16 November 2026).** Tom: refine the "What was logged" ring so the edges of each section
meet up cleanly. Each section's ends were cut along a spoke, so the space between two sections opened out
like a wedge, narrow inside and wide outside. They are now cut parallel to the line between the two, half
the gap to each side, so the space is the same width all the way across (`RingBlock` in `InsightsView.swift`).
The small ring in the Feeds card uses the same shape. Before and after:
`docs/previews/insights/ring-before-after.png`. Nothing else about the ring is changed.

**Icons on a sleeping child's card, in light (16 November 2026).** Tom, on build 11: with the phone in light
and a child asleep, the icons under the plus were drawn in dark ink on the dark card and could hardly be
seen. An icon chose its drawing from the phone's appearance, not from the card it sits on. Icons inside a
sleeping child's card now take their dark drawing (a pale line, Banksia for Wattle) whatever the phone's
appearance. Seen in the simulator in light (`docs/previews/today/asleep-open-light.png`). Also: a sleep
under a minute old now reads "Ollie is asleep.", not "asleep for 0 min".

**TestFlight, 16 November 2026, about 07:40:** the twelfth upload of 0.1.0, from commit 50aab91, pushed to
GitHub first. It carries Insights rebuilt (days against the child's own usual, recap cards, the usual day,
what is changing, the ring's even gaps), the History fixes (sorting once, "Imported", the count of entries
with no child on the iCloud sync screen), the rounded San Francisco throughout, and the pale icons on a
sleeping child's card in light. The board book is in the code but cannot be reached. No new fields in the
data model.

## Build 12 stopped on Insights (16 November 2026)

Tom opened Insights on build 12 and the app stopped. The crash report was read off his phone
(`Puggle-2026-11-16-082442.ips`): a trap in `DateInterval.init(start:end:)`, reached from a view being drawn.

**Cause.** `Event.asleepPieces` built the stretch of sleep before each waking without checking there was any.
Asked about a window that ends before the sleep begins (Insights asks every sleep about every day), or with
a waking logged after the sleep's end, the stretch ran backwards, and Foundation stops the app on a
backwards interval. It needs a sleep with a waking logged, which the sample family does not have, so the
simulator never showed it. The fault is old; the count ring at the foot of Insights still asks this way,
and build 12 was the first time Tom opened Insights with such a sleep in the week.

**Fix.** A stretch is only added while there is sleep left before the end. The same guard is in the new
day sums. A test builds the sleep that stopped it: a waking inside, a waking after the end, windows before
and after, and an end before the start. 101 tests pass. Not in a build yet: build 12 still stops on
Insights for a child with a waking logged in the last week or month.

**TestFlight, 16 November 2026, about 08:45:** the thirteenth upload of 0.1.0, from commit ced3a4c, pushed to
GitHub first. Build 12 with the fix for the crash on Insights, and nothing else.

**TestFlight, 16 November 2026, about 11:35:** the fourteenth upload of 0.1.0, from commit a7aa190, pushed to
GitHub first. Build 13 plus the first board book, One Boot as a rough storyboard, opened from Settings under
Test builds only. Flaps follow the finger, and pages fade instead of turning when Reduce Motion is on. The book
reads nothing from the store and writes nothing to it.

### Lock Screen and widgets, the family build (16 November 2026)

Tom chose this next. It builds three of the decisions from 15 November.

- **One family card.** The Live Activity is now one card for the whole family, not one per child. With one
  child it looks as before: the badge, the three facts, what comes next. With two or more it becomes a row for
  each child: the badge, the name over one quiet line ("Since 21:20" beside the moon, "Awake 40 min",
  "Feeding, left"), and the number that matters at the right ("1h 12m", "Fed 2h 5m"). Order: a running feed,
  then a running sleep, then whoever was fed longest ago. Only the first row has a button. Three rows fit, or
  two under a feed with its Left, Right and Finish; the rest read "and 1 more in Puggle". A child over two with
  nothing running still has no row, as before. Seen in the simulator for one child, three, four, and a feed
  beside a sleep: `docs/previews/live-activity/family-built.png`.
- **The Dynamic Island and the watch** follow: the closed island shows everyone's badges overlapping, the first
  child's on top beside their number; the open island and the watch card add a line for each other child.
  Not seen.
- **Why one card always:** iOS only lets a card start while the app is on screen, but lets it change at any
  time. A single card can go from one child to two in the background without needing the app. Cards from
  before this are swapped for the family card the next time Puggle opens.
- **Facts open their sheet.** A fact tapped on the Lock Screen card, a row on the family card, or a fact on the
  Family snapshot widget opens Puggle at Today with that sheet open for that child: Fed opens the feed, Nappy
  the nappy, Awake adds a past sleep, Asleep sets when they woke. Nothing is logged by the tap. Anything open
  is closed first. A viewer just gets Today. Checked in the simulator from Insights: it switched to Today and
  opened the nappy sheet for Ollie alone. The small One child widget still opens the app as a whole, since a
  small widget can only take one tap.
- **Log for one child, the tiles widget** (medium, new). Four tiles for the chosen child, from the drawing in
  `docs/previews/widgets/family.png`: the sleep (Awake, or Asleep in night colours), Fed, the nappy or the potty
  for a child in training, and Solids. Each shows how long since, with a plus, and opens that sheet. Only what
  the child uses. The widgets' summary now also carries the last meal, the last potty and what the child uses,
  and the widget target has the meal and potty icons. Built, not seen: the simulator's widget picker does not
  take taps reliably.
- 107 tests pass, six of them new (the order, the room, old cards still reading, the links). Not on a phone yet.
- Still to do from that list: Puggle on the small widget's empty state.

**TestFlight, 16 November 2026, about 22:40:** the fifteenth upload of 0.1.0, from commit 47a707a, pushed to
GitHub first. Build 14 plus the family card, facts that open their sheet, and the tiles widget.

### The pulled-down sky on grey days (17 November 2026)

Tom saw a hard line across the sky on Today when he pulled it down in the rain. Reviewed every scene in every
weather, by day and at night, pulled down 260 points (`docs/previews/scenes/pulled-sky-weather.png`, before
and after).

- **The seam.** On a grey day (rain, storm, snow, fog) the scene's own sky takes the weather's wash twice: once
  over the whole sky, and again over the far scenery so it doesn't glow. The second wash stopped at the top of
  the scene, so the sky pulled down above it was lighter and a line showed where they met. The pulled-down sky
  now takes the second wash too. Fixed in all four scenes; no seam on fine, hot, windy or cold days, or at night.
- **The clouds in the pulled-down sky** stayed white on grey days. They now take the weather's grey like the
  scene's own clouds.
- Rooms after dark were already right: the wall is drawn from the top of the pull.
- Left as it is, for Tom to say: the rainbow still turns up in a storm, and the fireworks and stars still turn
  up at night in the rain.
- `-debugSheet 1` now also writes `weather-pulled.png` and `weather-night-pulled.png`. 107 tests pass. Not on
  a phone yet.

### More weather, the seasons and the night sky (17 November 2026)

Tom asked for a thunderstorm and picked the rest from a list. Drawn in `docs/previews/scenes/sky-events.png`
and `docs/previews/scenes/seasons.png`.

- **Thunderstorm.** Storm is now called Thunderstorm. Every 8½ seconds there's a small zigzag of lightning in the
  far clouds, in its own place and shape each time, inside the soft glow that was there before. Still no flash
  of the whole screen, so it's safe at 3 am. Just after each strike Puggle ducks a little (her shy pose) and
  peeks out again, only outdoors, awake and without Reduce Motion.
- **Sun showers**, a new weather. Light rain with the sun out, a little grey, and a rainbow across the sky away
  from the sun, behind the far scenery. Real weather's "sun showers" now shows it, where it showed plain rain
  before. Today says "showery". Puggle wears her rain things.
- **The rainbow in the pulled-down sky** at the beach now needs the sun: on a grey day a kite goes up instead.
- **The four seasons**, by the phone's region (the south of the world has summer in December):
  - Spring: jacaranda and blossom petals drifting down (not in the rain), the big tree on the hills a
    jacaranda in flower, and a wattle in flower in the bush.
  - Summer: long grass at the front and a cicada on a stalk by day; a striped umbrella on the beach.
  - Autumn: fallen leaves on the ground, clear of where Puggle stands. Not on the beach.
  - Winter: the trees on the hills are bare, and frost lies along the hill before 10 am.
- **Willy-willy.** On a hot or windy day in the bush, a little whirl of dust spins across the far paddock every
  26 seconds.
- **Full moon** on the real nights it is full, a day and a half each side, with two faint seas on it.
- **Meteor showers** on the real peak nights and a night either side (January, April, May, July, August,
  October, November and December): a shooting star every second or two. The Leonids peak tonight.
- Checking: `-debugMoon full` and `-debugMeteors 1`; `-debugSheet 1` also writes `seasons.png` and
  `sky-events.png`. 110 tests pass, three new (the moon, the meteor nights, the lightning's timing).
- Not seen moving or on a phone: the pictures are single frames. Puggle's duck after a strike is untested
  in the running app.

**Lightning, second pass (17 November 2026).** Tom felt the bolts could look better, with clouds in layers that
light up. Drawn in `docs/previews/scenes/storm-strip.png` (frame by frame) and `thunderstorm.gif` (moving).

- A thunderstorm now has its own sky (`StormSky`): a bank of storm clouds high up, drifting, and two lower,
  darker clouds in front of it.
- A strike lights its cloud from inside, brightest in the middle, and the clouds near it less. The near clouds
  catch the light along their tops, as a rim.
- The bolt comes out from under its cloud and strikes behind the far hills, with a thinner fork partway down.
  It's bright where it leaves the cloud and fades into the rain lower down.
- Each strike is two quick strokes down the same path, the second a touch fainter.
- Halfway between strikes, a cloud lights up on its own with no bolt.
- The light is drawn twice: once with the clouds, and again above the grey that dims the far scenery, so a flash
  is bright without anything lighting the whole screen.
- 110 tests pass. Not seen on a phone. Puggle's duck after a strike is still untested in the running app,
  because the simulator ignored the launch settings this session (Today opened with no family). That needs a
  look.

**The struck cloud, toned down (17 November 2026).** Tom: the cloud the lightning comes from looked too light and
stood out on top of the other clouds. It was being lit twice, once in each layer, and pale right to its edges.
Now it's lit once, in a softer grey-lilac, from low down where the bolt leaves it and fading towards its top
and edges, so it keeps its storm colour. The near clouds stay in front of its light. The rim on the near clouds
is softer and in the same light, so it no longer reads as an outline. `storm-strip.png` and
`thunderstorm.gif` redrawn. 110 tests pass.

**Lightning, a storm of its own each time (17 November 2026).** Tom asked whether the bolts were random; they
were, but the same series played every launch, a strike every 8½ seconds exactly. Agreed to vary both:

- Strikes now come 5 to 13 seconds apart, never closer, so it stays calm. About one in five is followed within a
  second by a second bolt from the cloud beside it. Most gaps have a flash inside a cloud, with no bolt, at a
  random moment well clear of the strikes either side.
- The cloud, the bolt's shape, its fork and the timing all mix in the launch's seed, as the clouds already did, so
  each opening of the app is a new storm. For a given moment it's always the same, so Puggle ducks in time.
  She ducks at each first bolt, not the second.
- `docs/previews/scenes/thunderstorm-rhythm.gif`: 26 seconds at the beach at night. 112 tests pass, two new (gaps
  between 5 and 13 seconds with real variety, about one in five doubled, nothing overlapping the next strike, and
  a different storm for a different launch).

### Rain that lands (17 November 2026)

Tom asked for little rain "pops" on the characters, objects and animals, then drips. Drawn in
`docs/previews/scenes/rain.gif`: the backyard in rain by day, the bush in a thunderstorm at night.

- **Pops.** Where a drop lands, a tiny crown: a flat splash and three droplets thrown up and falling back, gone in
  about a fifth of a second. On Puggle's hat brim, crown and shoulders (measured from her drawing, and moving with
  her when she's walked); on the bird's back, the snail's shell, the kookaburra and his branch; along the fence
  rail and the picket tops; across the ground in pale blue, so they show on the sand; and on the sea as small
  rings. A few a second: more in a thunderstorm, fewer in sun showers.
- **Drips.** Water gathers into a drop on an edge, hangs and stretches a little, lets go, falls and pops where it
  lands. Off both ends of Puggle's brim, under the fence rail clear of her, off the washing line, and off the
  kookaburra's branch.
- **Rain in depth.** A far layer behind the scenery, thinner, slower and fainter, and a few long near drops in
  front of Puggle, so the rain falls through the scene and not only over it.
- **Gusts in a thunderstorm.** The rain's slant swings slowly with the wind; the speed stays the same.
- Rain, thunderstorms and sun showers only, never snow. With Reduce Motion nothing lands or drips.
- Not on the friend who stands with Puggle on Today: they often hold an umbrella, whose shape needs measuring
  first. A follow-up if wanted.
- 115 tests pass, three new. Not seen on a phone.

### One Boot, at the house (17 November 2026)

Tom chose **the house** as Puggle's home (from the ChatGPT world pack) and asked to bring the pack into the
book already built, keeping build 14's approach: flat SwiftUI pages turned in 3D, not RealityKit.

- **The pack is filed** in `handoff/` in the puggle-book repository: its specification (world bible, dummy decisions, spread
  plan, storyboard, the RealityKit notes for the record), the six concept pictures, the cast crops and the
  interactive dummy. The manuscript in it is word for word `one-boot-story.md`.
- **Home is the house.** A cream house with a coral roof, a round coral door and a garden with a white gate;
  the app's rooms are its inside. The story bible and world kit say so. **The burrow is kept, unchosen,** in
  both. Nan and Pop's is now the green-roofed house with a veranda along the path before the creek.
- **Eleven openings, one beat each, in the pack's order:** the front step; the logs; the hole; the big gum
  with the creek far off; Nan and Pop's washing line; their veranda; their outdoor table; the wet path; the
  creek picnic; Pebble and the boot on the rug; the shallows. The words are unchanged.
- **Seven flaps, as the pack lists them.** Six are **raised**: card stuck on top of the page, standing proud
  with its edge showing and a shadow, cut to the thing's own shape (a pile of six logs, a clump of leaves, a
  striped towel pegged on the line, Pop's hat, the tin lid, the blanket over the basket). Lifting one shows
  what is printed on the page beneath. One, **the dirt, is cut into the page**, with a notch for a finger and
  a recess as deep as the card.
- **The places are redrawn** the app's way (`BookPlaces.swift`): flat shapes, no outline, the scenes'
  colours, and bottlebrush, wattle, gums and paperbarks in place of the pack's tulips and daisies.
- The first storyboard, at the burrow, is kept in code as `Book.oneBootBurrow`.
- Pictures: `docs/previews/play/one-boot-1-house.png`, `-2-`, `-3-` (each flap page shut, then open).
- Still open from the pack, written in the world kit: whether the roof is an attic room, which side of the
  house the creek is on, whether the bridge crowds the last page, and the village (not visited yet).
- 115 tests pass. Storyboard quality, placed by eye. Seen in renders only, not on a phone.

### Three leftovers (17 November 2026)

- **A cloudy night hides the sky.** In rain, a thunderstorm, snow or fog after dark, the pulled-down sky has
  no stars or shooting stars, and the Southern Cross, aurora, sky lanterns and fireflies give way. Night-tinted
  clouds drift in instead, as they do by day. Fireworks on the beach still go up in rain, a little softer, as
  if seen through it, but not in a thunderstorm, where the lightning is the show. The owl, balloon, flying foxes
  and sugar glider still come out. Sun showers keep the stars, as the sky is not covered. Easy to change if
  fireworks in the rain feel wrong. Picture: `docs/previews/scenes/weather-night-pulled-cloud.png`.
- **Rain on the friend's umbrella.** When whoever is with Puggle holds an umbrella in the rain, drops pop
  along the top of the canopy, and drips fall off its two outer points. They fall clear of the friend, not
  through their face. Measured from the canopy that every rig with an umbrella shares. Hidden with Reduce Motion.
  Picture: `docs/previews/scenes/umbrella-rain.png`.
- **Launch settings in the simulator were not being ignored:** an old copy of the app from 11 November was
  being installed. "Puggle Local" builds into `DerivedData/Build/Products/Local-iphonesimulator`, not
  `Debug-iphonesimulator`. With the right copy, `-debugSheet 1` writes every sheet again.
- 115 tests pass. Seen in the simulator and in renders, not on a phone.

## Looking after: baths, teeth, nails, haircuts, the dentist (17 November 2026)

Tom asked to track the things that come round again for a child. His choices: baths, haircuts and nails; the
dentist and the doctor; brushing teeth, which earns a stamp; and anything a family adds of its own. On Today, a
quiet "since" list. How often is learned, and a parent can set it. Reminders are optional, per item.

- **Logging.** One new kind of entry, Looking after. The log sheet picks the item from a row of chips (Bath,
  Brushing teeth, Nails, Haircut, Dentist, Doctor, then the family's own), for one child or Everyone. The save
  button names it: "Save bath".
- **Booking ahead.** The dentist and the doctor have "Booked for later": a date in the future, saved as
  "Book dentist". A booked visit shows on Today with a Done button, and stays out of History and Today so far
  until it is marked done. Marked done early, it counts as happening now.
- **Today.** A card, Looking after, under the children. It lists only what has been logged or booked, each
  with one line per child: "Bea · 9 days ago", "Bea · Twice today" for brushing, "Bea · Booked · Friday 10:30".
  When something has gone a quarter past its usual gap, a small Wattle dot and "· usually every 7 days". Never
  red, never "overdue". Before anything is logged, one quiet row: "Bath, teeth, nails, haircuts". Tapping a
  row opens the log sheet on that item. Edit opens the settings.
- **How often.** Each child's gap is learned from the middle of their last six gaps once there are three
  entries, so one long gap doesn't pull it. Before that, a starting guess by age (bath every 2 days under one,
  then daily; nails weekly under one, then every 10 days; haircut 6 weeks; dentist 6 months). A parent can set
  it for the whole family with "Set it myself".
- **Your own.** Add a name and pick an icon ("Swimming lessons", with a swimmer). Swipe to remove one. They
  share between parents like everything else.
- **Brushing earns a stamp.** After brushing is logged for one child, the stamp screen opens, as after a potty
  try. Brushing and potty share one stamp book.
- **Reminders, on this iPhone only.** In each item, a switch per child. For a booked visit, 6 pm the evening
  before: "Booked for tomorrow at 10:30." For the rest, 6 pm on the day the usual gap is up: "Last time was 9
  days ago." Off by default.
- The sample family has baths, brushing, nails (Ollie's past usual), a haircut 5 weeks ago and a dentist visit
  booked for Friday.
- Fixed while checking: tapping a row first opened the sheet on Bath, whatever was tapped.
- Pictures: `docs/previews/care/today-card.png`, `log-brushing.png`, `settings.png`, `item-nails.png`.
- 126 tests pass, 11 of them new. Seen in the simulator, not on a phone. Reminders were not switched on in
  the simulator (the permission prompt), only tested.

## The night sky follows the hemisphere (17 November 2026)

Tom: account for the aurora borealis as well as the aurora australis, depending on where the family is.

- **Where.** From where the weather last looked, when the weather is on: only which side of the equator,
  kept as whole degrees of latitude. Otherwise from the phone's region. The seasons use the same answer now,
  so they also follow a family's real place when the weather is on.
- **North:** the aurora borealis, mostly green with a faint lilac top, and the Plough (the Big Dipper)
  instead of the Southern Cross, which can't be seen from there.
- **South:** the aurora australis as it is usually seen from Australia and New Zealand, low and pink over
  purple, with a thin green base. The Southern Cross stays.
- For checking: launch with `-debugSouth 1` or `-debugSouth 0`.
- Picture: `docs/previews/scenes/night-sky-north-south.png`.
- 129 tests pass. Seen in renders, not on a phone.

## Special days in the scenes: decided, not built (17 November 2026)

Tom asked about scenes for key days, wary of tying in too many religious holidays. For reference, Animal
Crossing: New Horizons mostly renames religious days into secular ones (Bunny Day for Easter, Toy Day for
Christmas Eve, Turkey Day for Thanksgiving), keeps Halloween and the New Year countdown by name, and leans on
nature seasons (cherry blossom, fireflies, mushrooms) and some regional festivals, many depending on the
hemisphere. That is from memory, not checked against the game.

**Decided:** secular, by place. Celebrations without the religion: fireworks, eggs, lights, pumpkins. Shown
only where the day is marked, in the right season for the hemisphere, with a switch to turn them off.

**First days, as proposed:**
- **New Year's Eve:** fireworks over every scene on the night, the finale at midnight. Everywhere.
- **Bonfire Night (5 November):** a bonfire, sparklers and fireworks in the backyard after dark. UK only.
- **Halloween (31 October):** pumpkins by the door, Puggle in a soft costume. Where Halloween is marked (UK,
  US, Ireland, Canada, Australia, New Zealand). In the south it falls in spring, so no autumn leaves.
- **Easter, as an egg hunt:** painted eggs hidden in the grass over the Easter weekend. Autumn in the south.
- **Christmas, as lights and presents:** fairy lights, a small tree and a present from 24 to 26 December.
  Summer in the south: on the beach, with a Santa hat on the umbrella.
- Still to settle: the costume, whether the friends join in, and how many days before each one it starts.

## Special days: built (18 November 2026)

Built as decided the day before: secular, by place, a switch to turn them off. One at a time.

- **When and where** (`Design/SpecialDays.swift`, from the phone's region):
  - New Year's Eve: all of 31 December and the first two hours of 1 January. Everywhere.
  - Bonfire Night: 5 November. Britain, the Isle of Man, Jersey, Guernsey and New Zealand.
  - Halloween: 29 to 31 October. Britain, Ireland, the US, Canada, Australia and New Zealand.
  - Easter: Good Friday to Easter Monday, Western dates. Places that keep the Orthodox Easter (Greece, Cyprus,
    Romania, Bulgaria, Ukraine) are left out rather than shown on the wrong weekend.
  - Christmas: 24 to 26 December, where it is a public holiday. The region lists are a starting point.
- **Outdoors**, at the side away from the scene's friend:
  - Halloween: two round pumpkins. After dark they glow, with round eyes and a small smile, never teeth.
  - Easter: painted eggs in the grass or sand.
  - Christmas: fairy lights across the top of the picture, a little tree with a star, and presents.
  - Bonfire Night: a bonfire after dark, with sparks, and fireworks in the sky. She is out with a grown-up
    that evening, to see it.
  - New Year's Eve: fireworks in the night sky. Not in a thunderstorm; softer through rain.
- **Indoors:** fireworks through the window on New Year's Eve and Bonfire Night, and fairy lights along the top
  of the wall at Christmas.
- **Settings → Today → Special days**, on unless turned off.
- For checking: launch with `-debugDay halloween` (or `newYearsEve`, `bonfireNight`, `easter`, `christmas`).
- Pictures: `docs/previews/special-days/` (hills and beach by day, backyard, bush and bedroom by night).
- Not done, still open: Puggle's costume, the friends joining in, starting any day early (lights all of
  December?), and Christmas on the beach in the south. The beach is just one of the four scenes, not chosen
  for the day.
- 133 tests pass, 5 of them new. Seen in renders, not on a phone.

## Build sent to TestFlight (18 November 2026)

Uploaded with `zsh tools/testflight.sh` and accepted for processing; App Store Connect numbers it (16, if the
count has held). It carries: Looking after (baths, brushing with a stamp, nails, haircuts, the dentist and the
doctor, a family's own), the night sky by hemisphere, the five special days, cloudy nights, rain on the
friend's umbrella, and One Boot at the house. No new synced fields, so no CloudKit deploy is needed; a phone
still on an older build shows care entries as notes. Apple warned that from April 2027 uploads need the iOS 27
SDK (Xcode 27).

## Speed pass, and carrying Puggle (19 November 2026)

Tom found the app laggy, and dragging Puggle stuttery. Measured by sampling the app in the simulator on Today,
idle, scrolling and dragging, then fixed what showed up most:

- **The room's wallpaper** was drawn as a separate layer for every shape, dozens of them twenty times a
  second: the single slowest thing on Today. Now the whole repeat is drawn into one layer and coloured once.
- **The characters** re-read every outline from text on every frame. Each outline is now read once and kept;
  each drawing file is read once too.
- **Scrolling Today** rebuilt the whole page on every frame, because the scroll position was kept in Today's
  own state. Only the soft edge under the clock reads it now.
- **Looking after** went through every entry for each child several times per item each time it drew. It now
  goes through them once per child.
- **Dragging Puggle** rebuilt the sky, the room and her friend on every finger movement, and asked several
  times whether it was night. Now only she follows the finger, and the scene changes once when she is picked up
  and once when she is put down.
- **Today's special day and the sky's part of the day** were worked out many times a frame; now once a minute.
- **The sample family** saved after each of several hundred entries, and opened in about fifteen seconds in
  the simulator. It saves once at the end now, in about six.

**Carrying Puggle.** Picking her up lifts her off the ground: arms out and hands up, legs kicking in turn,
tail swinging, happy eyes and raised brows (a new looping move, `held`, in her rig). She swings a little
behind the finger, more the faster it moves, and hangs straight when it stops. Her shadow stays on the ground,
smaller and fainter. Put down, she lands with a small squash, a wag and a tap. She is no longer dimmed while
pressed. While the children are asleep she stays asleep when carried: lifted and swinging, without the kicks.
With Reduce Motion she moves along the ground as before, without the lift or the swing.

Not yet checked on a phone: the frame rate there, and how the held move feels under a real finger.

## Tea, bedtime, sleepovers and the entrance (19 November 2026)

Tom asked for Puggle to go to bed in her bedroom at night, for her not to eat alone at the tea table, for
bedtime to follow the real children, for sleepovers now and then, and for a better entrance.

**Tea with the family.** At tea time Puggle sits at the table between Mum and Dad, each with a plate and a cup,
her bowl steaming. Some days a guest joins: Nan or Pop one day in three, or the friend sleeping over. The
table runs the width of the room and its cloth hides everyone's feet.

**Bedtime follows the children.** If the family has logged a sleep in the last two days, Puggle follows the
logs: she reads in bed while any child is still up, and sleeps once they all are, even straight after tea. If
not, she follows a usual bedtime for the oldest child's age: about 19:00 for a baby, 19:15 under three, 19:45
under six, 20:00 after that. She reads in bed for the half hour before. In the night, for a few minutes after
something is logged for a child, she sits up, sleepy, then settles again. Asleep, she is tucked in with the
quilt to her chin and her rabbit beside her, upright like everyone in the cast, since their faces are drawn
from the front.

**Night company.** While she reads, a grown-up sits in the armchair (Mum, Dad, Nan or Pop, in turn). Once she is
asleep, Mum and Dad leave; Nan or Pop dozes in the chair until late. One evening in five a friend comes for tea
and stays the night, in a sleeping bag on the floor: sitting up while she reads, asleep when she is.

**The entrance.** Everyone arrives with weight now, one after another: whoever is with her first, Puggle a
moment later, then she glances over at them.
- Outdoors they mostly come up from behind the hill: a crouch, a stretch on the way up, a squash as they land.
  One day in four they walk in along the ground instead.
- Indoors, standing, they walk in, each from the edge of the screen nearest where they will stand. With a
  friend there, Puggle comes from the other side, so the two walk towards each other.
- Sat at the table or in bed, they fade in where they are.
- Back within twenty minutes, she is already there: a blink, and she looks up.
- With Reduce Motion, everyone fades in.

For checking, in the Developer launch arguments: `-debugArrive walk` or `rise` (and every return plays the full
entrance), `-debugBed reading|asleep|stirring|up`, `-debugSleepover kip|none`, `-debugTea nan|none`,
`-debugMinute`.

Not yet checked on a phone: the entrance's timing as the app opens from cold, which in the simulator is held
up by the sample family loading.


**The sleep button for toddlers (19 November 2026).** Tom noticed there was no sleep button on a 2½-year-old's
card at midday: the button showed in the day only for children under 18 months or with a nap logged in the
last two weeks, and none had been logged. Most children still nap until three or four, so the age is now under
four. Older children keep the rule as it was: in the day only if they have napped lately, and always in the
evening and at night.

**Under a child's facts (19 November 2026).** Each line under the three facts now starts with its activity's
icon: the bottle before the milk today, the moon or bottle or nappy before "Next … around", the medicine
before a dose that is due. Chosen by Tom from four layouts (one line, a line each with its icon, under the box it
belongs to, inside the boxes).

**Learning the potty, still in nappies (19 November 2026).** For a child learning the potty who still wears
nappies (under three, or not training), Tom chose from four ways and then refined one:
- **The box** stays Potty, with the time since the last nappy small underneath, beside its icon, so both show
  at a glance. The three boxes in a row stay the same height.
- **Its sheet** has a nappy row (Wet, Dirty, Dry) above the potty row (Wee, Poo, Tried, Accident). Pick from
  either or both, then Save ("Save both" when both). Both are logged at the chosen time, the nappy a second
  earlier, as it is checked first. This costs one more tap than before when only one thing happened, for the
  usual check of a dry nappy and then a wee on the potty. Editing an entry is as before.

## The armchair, further back (19 November 2026)

Tom, on the rebuilt evening scenes: the grown-up in the armchair looked cut off at the legs. The cast has no
sitting pose, so whoever sits there is drawn standing and lowered behind the seat.

- **The chair now stands further back,** in the corner by the wall: three quarters of the size and higher up,
  and whoever is in it is drawn at the same size. The seat still hides their legs, but at that distance it
  reads as sitting in the chair.
- **The table by the bed** is now right beside the bed, with its lamp and tonight's book. Her lamplight comes
  from nearer.
- **The old layout is kept** (`BedroomLayout.front`, the chair at the front on the right). Launch with
  `-debugBedroom front` to see it, or `back` for the new one.
- **Then their legs (Tom, the same day):** "they should be visible". The chair's skirt is gone: a seat cushion
  lies across their lap and the chair stands on short wooden feet, so their legs and feet hang down under the
  cushion to the floor. The skirted chair at the back is kept too (`-debugBedroom backSkirted`).
- **Then a sitting pose (Tom, the same day):** "Pop's legs should be in front of the chair", with a new pose for
  sitting. Tom chose a newly drawn lap over reusing the standing legs. Each grown-up (Mum, Dad, Nan and Pop, in
  all three outfits) has a new part, the lap: a knee on each leg, seen from the front, in whatever covers their
  thighs (trousers, shorts, a skirt, a dress, an apron). While sitting, their upper half comes down onto it and
  their feet peek out below. The chair's seat and feet are now behind them. Made by `app/tools/sitting_lap.py`,
  run from `make_cast_rigs.py`; shown when the face says `seat=sitting` (the `seat` environment value).
  Standing is unchanged. The legs-under-the-seat chair is kept (`-debugBedroom backUnderSeat`).
- For checking: `-debugSitter mum` (or dad, nan, pop) picks who is in the armchair.
- Not done: the same pose at the tea table, where the cloth still hides everyone's legs.
- Pictures were sent to Tom, not kept in the repo. 138 tests pass. Seen in the simulator for all four
  grown-ups, one outfit each, reading time only; not dozing, not on a phone.

**TestFlight, 19 November 2026, about 18:48 UTC:** an upload of 0.1.0 from the second Mac, from commit 96eb56b,
pushed to GitHub first. App Store Connect gives it its number (probably build 17). It carries the seven commits
from the first Mac, rebuilt from patches (the speed pass, carrying Puggle, tea, bedtime and sleepovers, the
entrance, the sleep button under four, "2½y", icons on fact lines, potty and nappy together), and the armchair
with the grown-ups' new sitting pose. No new synced fields.

## The one-child Lock Screen card, rearranged (19 November 2026)

Tom, from his phone: move what comes next to the top right, so the three facts have more room and the name
lines up with the badge. The badge and the name now share a row, the name level with the middle of the badge,
and "Next sleep around 19:35" sits at the right end of that row. The three facts run below, lined up with the
left of the name (Tom asked to keep that), with the room the line used to take. While a child is asleep the top right keeps the Woke up button, so what comes
next stays under the facts there. A running feed is laid out as before, under the name's row. The family card
is unchanged. Seen on the simulator's Lock Screen with the sample family (`-debugLive glance`), not on a phone.

## Sitting at the tea table (19 November 2026)

Tom: use the sitting pose at the tea table too. After a first try (the cloth hid every lap, so people only
sank lower) and a look at how picture books and children's TV stage a family table, he chose to try a bare
table with everyone seated.

- **The table is bare wood** on a leg at each end, a little lower than before so heads clear it once everyone
  sits down. Under it: each person's knees and feet, and the legs of the chair they sit on.
- **Puggle sits too.** Her own rig now has a lap (her legs' brown, since her dress ends at her hips), added by
  `python3 tools/sitting_lap.py puggle`. The copy in `design/canvas/gen/puggle.rig.json` is updated to match.
  The lap's size now follows each character's leg, so one rule fits her and the grown-ups.
- **The friends sit too (Tom, the same evening).** Kip, Quill, Digby and Sunny, in every outfit, have a lap
  from `sitting_lap.friend_lap`, run by `make_cast_rigs.py`. With legs of their own (a dress, a jumper, a
  tee), their knees are their fur, like Puggle's, and they come down onto them. In dungarees, which are drawn
  to their feet with no legs, their knees are the dungarees' colour over the bottom of them, and they stay at
  their height, since brought down the dungarees would cover their feet. Seen at tea: Kip in her dress and
  dungarees, Quill in his tee, Digby in his tee, Sunny.
- **The cloth is kept** (`TeaTable.cloth`; launch with `-debugTable cloth`).
- Pictures were sent to Tom, not kept in the repo. 138 tests pass. Seen in the simulator with Nan, with Kip, and
  with no guest, in light; not in dark, not on a phone.

## The tea lamp swings (19 November 2026)

Tom asked whether things in the scenes could have a little physics you can tap or drag, starting with the
lamp hanging over the tea table.

- **Drag the lamp** and it follows the finger on its cord, from the middle of the ceiling. **Let go** and it
  carries on at the finger's speed, swinging back and forth, slowing until it hangs still (a few seconds). A
  **tap** pushes it away from the side tapped. One light haptic tick when let go or tapped.
- **Gentle:** it never swings past about 34°, it settles in a few seconds, and nothing flashes. A longer cord
  (Today pulled down) swings a little slower.
- **Reduce Motion:** the lamp takes no touches, and a drag on it pulls Today down like anywhere else. Reduce
  Motion already stops the scene redrawing as time passes, so a swing could not be seen (found checking it).
- **Only the lamp catches touches:** a patch over where it hangs. A drag anywhere else on the scene still pulls
  Today down.
- `Design/LampSwing.swift` (the swing, worked out each time the room is drawn, and the patch that takes the
  touches); the lamp is drawn turned about the top of its cord (`RoomPainter.hangingLamp`).
- **Puggle watches it** (Tom, the same evening): from her place at the table her eyes follow the lamp while it
  swings, and she looks back down once it hangs still. Subtle at this size.
- Not yet: the other ideas (the bedroom mobile, a Hills Hoist that spins, washing and
  branches that bounce, a picture that tips). Seen moving in the simulator with a drag and a tap; not on a
  phone, not with Reduce Motion on, not in dark.

**TestFlight, 19 November 2026, about 20:44 local time:** an upload of 0.1.0 from the second Mac, from commit
d006065 (not yet pushed to GitHub when it was sent). App Store Connect gives it its number. It carries the
rearranged one-child Lock Screen card, everyone seated at a bare tea table (the grown-ups, Puggle and the
friends, each with a lap), the tea lamp that swings when tapped or dragged, and Puggle watching it. The first
attempt stopped at "Failed to Use Accounts" until Tom signed in to Xcode on this Mac again. No new synced fields.

## Checks, and three fixes (19 November 2026, evening)

Tom asked for the evening's work to be checked in the simulator before the build reached him.

- **Seen and fine:** the tea table and the armchair in dark; Nan dozing in the armchair at 21:00, in light and dark;
  Quill in dungarees and his jumper, Digby in dungarees and Kip in her jumper at tea; the one-child Lock Screen card
  while asleep (Woke up at the top right, what comes next under the facts) and while feeding.
- **The empty bedroom at 19:00** seen earlier was the phone being locked: going to the background hides everyone so
  they can arrive again on return. Not a fault.
- **Fixed: the lamp under Reduce Motion.** It never moved, since Reduce Motion stops the scene redrawing. Now it
  takes no touches there, and a drag on it pulls Today down. The spec above is updated.
- **Fixed: Digby's hat** (Tom). The pompom reached above the top of his drawing and was cut off. Any drawing that
  reaches above its top now gets room made for it by `make_cast_rigs.py` (`top_of`); only Digby's two rigs changed,
  by 11 units. He is the same size.
- **Fixed: the hellos** (Tom: randomise them). Everyone used to wave the same wave 1.4 seconds after arriving, so a
  tea table waved in step. Each now picks their own hello (a wave with either hand, a nod, for the children
  sometimes a hop, and now and then none) at their own moment, between 1 and 2.6 seconds (`CompanyView.hello`).
- Also seen: asleep, Puggle's feet poke out below her quilt. Left for Tom to say.
- Not seen: pulling Today down from on the lamp (the screenshots come after letting go).

## 20 November 2026: the avatar stays put, and the same Zs for everyone

- Your avatar on Today no longer moves down as Today is pulled down. Only the sky stretches.
- Zs and sparkles are now one shared set (`app/tools/air.py`), placed from the middle of each character's eyes and carried by their head. Everyone who dozes now has Zs, where only Puggle had them before. A celebration brings the same sparkles for a friend as for Puggle.
- Splashes in puddles stay Puggle's alone, as they belong to her boots rather than to a feeling.

## 20 November 2026: lying down in bed, and more in the air

- Asleep in bed, Puggle's head lies over on her pillow (22°, turning at her neck), and the quilt rises over her body and feet along the bed. Nothing below the quilt shows, so her feet no longer poke out. A friend asleep in a sleeping bag lies their head over the same way, a little higher, so the bag comes to their chin. Chosen by Tom over drawing everyone side-on, which is kept as an option.
- The shared set in the air (`app/tools/air.py`) now has, besides Zs and sparkles:
  - two hearts: when a grown-up answers Puggle's tap with a nod;
  - two notes: when Puggle starts her bubbles, and now and then as a friend digs;
  - a "!": for a moment as anyone wakes with a start;
  - a "?": while anyone's eyes follow something (an arrival, the swinging lamp).
- Speech bubbles are left out: a bubble reads as talking and puts a box over the scene. A small thought bubble showing what someone wants (a bottle when a feed is due) is kept as an idea.
- For checking: `-debugAir heart|notes|oh|wonder|sparkle` shows one on everyone awake.

## 20 November 2026: the first Apple Watch app

Tom asked for a first Watch version, taking a lead from Granola's Watch app (one tap to start, and the whole screen changes colour while it runs). He chose to send everything through the iPhone over a Watch app with its own iCloud, which is kept as a later option.

- **How it works.** The Watch keeps no database. The iPhone sends it the widgets' summary (`WidgetSnapshot`, with four new fields: a feed running, its side, whether the child is breastfed, and their last bottle) whenever it is written, and the Watch sends back what was tapped (`Shared/WatchLink.swift`, `Puggle/App/WatchBridge.swift`). The iPhone saves it the usual way, so the family sees it through iCloud. A tap can wake Puggle on the iPhone in the background.
- **Timers need the iPhone there and then.** Starting or ending a sleep or a feed is put back, with "Can't reach your iPhone", if the iPhone cannot be reached. A nappy or a bottle waits and is delivered later, saved at the time it was tapped.
- **One page per child, swiped sideways.**
  - Awake: badge and name, then "Fed 1h 35m ago", "Awake 1h 11m", "Nappy 40 min ago"; a big "Start sleep" in the child's colour; and below it "Start feed" (breastfed children: choose a side), "Log nappy" (Wet, Dirty, Both) and "Log bottle" (the amount starts at the last one and turns with the Digital Crown, 10 ml a click).
  - Asleep: the whole screen night blue, the sleep counting up large, and "Woke up".
  - Feeding: the whole screen a deep honey, the feed counting up, "Start left"/"Pause left" and "Start right"/"Pause right", and "Stop feed".
  - Each tap answers with a tap on the wrist.
- **On the watch face:** circular, corner, inline and rectangular shortcuts showing whoever is asleep or feeding with the time counting up, or otherwise how long since the first child was fed. They read the summary from the App Group on the Watch.
- **For checking:** the Watch app with `-preview 1` shows the sample family; `-previewChild 1` opens on the second child and `-previewFeed 1` has Ollie feeding.
- **Not yet checked:** the link between a real iPhone and Watch (the simulators were not paired for it), the watch-face shortcuts on a face, and signing the two new Watch targets for TestFlight, which needs Xcode's account on the Mac.
- **Not in this version:** history, charts, the scenes, editing past entries, and Watch use without the iPhone nearby.

**Alignment pass (Tom, 20 November).** The awake page is one column with even margins: the big "Start sleep" and the other buttons ("Start feed", "Log bottle", "Log nappy") are all the full width, so their edges line up, with room left above the page dots. The nappy and bottle sheets use the same full-width capsules. The pages sit in a navigation stack, so what scrolls up fades under the clock rather than running behind it. The Watch's clock is always white, so the feeding screen is now a deep honey with cream words in place of the light yellow, which left the clock unreadable. For checking: `-previewScroll 1` opens at the foot of the page, `-previewSheet nappy|bottle|side` opens a sheet.

**TestFlight upload, 20 November (afternoon).** Build 0.1.0 with the Watch app went up from Xcode's Organizer (App Store Connect method), which also registered the two Watch bundle IDs and made their signing profiles. Xcode's command line could not do that first setup, with the Apple Account or with an App Store Connect API key, though the key itself answers the API correctly. `app/tools/testflight.sh` now signs in with the key when `~/.appstoreconnect/puggle.env` and the key file are there (both outside the repository); whether it uploads by itself now that the profiles exist is still to be seen on the next build.

**Tucked in, and the Watch timer card (20 November, evening).**
- Asleep, Puggle's quilt now comes up to her chin, with its turned-back top wide enough to cover her shoulders as her head lies over, so neither her pyjamas nor her feet show.
- Tapping the timer card in the Watch's Smart Stack, or its small icon at the top of the watch face, now opens the Puggle Watch app instead of a page offering "Open on iPhone" (the Watch app declares `WKSupportsLiveActivityLaunchAttributeTypes` = `TimerAttributes`, watchOS 11.1 and later). It opens on the child last shown, not yet on the card's own child. Not checked on a real Watch: a simulator cannot show a Live Activity from a paired iPhone.

**Looking after: lines and two new icons (Tom, 20 November, evening).**
- The lines between rows now stop 16 points short of the card's right edge, the same margin as on the left of the words, rather than running into the edge.
- "· usually every 7 days" sits on the same baseline as the rest of its line, and a booked line with its "Done" button sits as close to the name as any other line.
- Brushing teeth has its own toothbrush icon (a tilted brush with three tufts and a curl of toothpaste in yellow); the Dentist keeps the tooth.
- Nails has scissors of our own in place of the system's: round finger loops, gently curved blades, and a yellow pin where they cross.
- Both are drawn by `app/tools/make_care_icons.py`, which writes the six versions the app reads (colour with a dark copy, plain, fill, line, and finer large ones).
- Haircut still uses the system's comb; ours could follow the same way.

**The moon follows its phases (Tom, 20 November, evening).** The moon used to be a fixed crescent, or full for about three days a month. Now it is drawn as it really is each night, worked out from the date: a crescent growing to half, gibbous, full, then shrinking back. The dark part shows faintly, as it does by earthshine, and the glow around it is brighter the fuller it is. In the south the whole moon is seen upside down, so it grows on the left and its seas are turned over (Tom). The moon in the bedroom window follows too; the toy moon on the bedroom mobile stays a crescent. For checking: `-debugMoon new|crescent|half|gibbous|full|waning`, or a fraction of the month such as `0.3`, with `-debugSouth 1` or `0`. Not done: the moon rising and setting through the night, or its tilt nearer the equator.

**Warnings tidied (20 November).** The eight places Xcode 27.2 warned about: `@preconcurrency import Vision` in the two text readers, Core Data imported in the three screens that list children, and two unused values and some unreachable code removed. A clean build now shows none.

**The little house on the hills (Tom, 20 November, evening).** It floated a little above the far hill; it now stands on it, placed from the hill's own curve (`Hill.top(at:)`) with its foot just into the grass, so it stays put whatever the scene's height. After dark it was only a lit window on dark walls; it is now moonlit, with pale walls and a dusky red roof, so it reads as a house.

**The moon moves and lies as it does where you are (Tom, 20 November, evening).**
- It crosses the sky through the night, east to west: left to right in the north, where you face south to see it, and right to left in the south. It is highest about 50 minutes later each night (noon when new, 18:00 at first quarter, midnight when full, 06:00 at last quarter) and is up for about six hours either side, so some nights it has set or not yet risen, and the sky has only stars. Low, it sinks behind the far hills. The moon on the sea at the beach follows it, and so does the moon in the bedroom window, crossing the glass.
- It leans by latitude: its lit side tips down by however far from the poles you are, so on the equator a crescent lies on its back, and nearer the poles it stands upright. The latitude is where the weather last looked, if the weather is on, otherwise a typical one for the phone's region (`Hemisphere.latitude`).
- For checking: `-debugLatitude 0`, `-34`, `51`.

**Every scene, for testers (Tom, 20 November).** Settings → Test builds only → Every scene, in builds from Xcode and from TestFlight but never the App Store one (`TesterDetail.on`). Choose a place (the four outdoor scenes, tea, the living room, the play room, the bedroom), the weather, the season, the moon (tonight's or any phase) and where in the world, and it shows that place at 7:00, 13:00, 18:00, 21:00, midnight, 3:00 and in dark mode by day. The choices are passed to the pictures directly, so Today is untouched. The Developer page's "Every scene" opens the same page. For checking: `-debugBrowser 1`. The rooms are shown empty of their fronts (the quilt, the tea table).

**The Lock Screen card's facts, bigger (Tom and his wife, 20 November).** Five mock-ups in `docs/previews/live-card/bigger-facts.html`; option E chosen, the others kept. With one child the card is now a small top line (badge, name, and what comes next at the right, or "Woke up" while asleep) over the three facts in columns, each time large (26 points, about twice what it was) over its word, with a thin line between them. Asleep, what comes next sits centred under the facts. Feeding is unchanged apart from the smaller top line. The mock-up's smaller "h" and "m" are not possible on the real card: the times count up by themselves, so each is drawn by iOS as one run of text. Long times ("12h 05m") shrink to fit. Seen in the simulator awake, asleep and feeding; the family card with two or more children is unchanged.

**Every Live Activity presentation, against Apple's guidelines (20 November).** `docs/previews/live-card/all-presentations.html` (with pictures 1 to 4 beside it) draws the Lock Screen, the Dynamic Island compact, limited-width, minimal and expanded, the Watch's Smart Stack and CarPlay at Apple's sizes, with option E carried through, and lists where the card meets the Human Interface Guidelines (updated 13 October 2026) and where it does not yet: no limited-width form; the minimal view shows an initial rather than live information; the expanded island no longer matches the Lock Screen; some regular-weight small text; Always-On contrast unchecked; no choice to hide names on the Lock Screen; the all-day "since" card against Apple's eight-hour guidance; three feeding buttons where Apple prefers one; no StandBy layout. Three ways to use Puggle are drawn: P1 none, P2 her face as the mark where there is no room for a name (limited width, minimal), P3 a StandBy layout at night with her asleep. Nothing built yet beyond option E and the centred times.

**The Live Activity, every presentation made to match (Tom, 20 November; P2 and P3 chosen).**
- **Feeding, Lock Screen:** the feed's time as large as the facts, the side named at the top right, and two buttons: the other side and Finish (both sides and Finish while paused). Pausing is in the app now.
- **Two or more children:** a row each with the badge, the name and the same three facts in columns, smaller, three columns kept even so rows line up. The first child's button ("Woke up", or the feed's buttons) takes their third column. Up to three rows, then "and 2 more in Puggle".
- **Open island:** the badge and name at the left, the button at the right ("Start sleep", "Woke up", or the side while feeding), then the facts in columns (or the feed large), then other children in rows. Regular-weight small text made medium.
- **Puggle's face (P2):** a mark drawn from her own picture, awake, asleep, or with a bottle while feeding (`glyph-puggle-*` in the widget's glyphs). It is the minimal view beside another app's activity, and the closed island's left side in landscape (iOS 27's limited width), where the right side is left empty so the system hides it.
- **StandBy (P3):** when the card fills the screen, Puggle's face large beside the sleep or feed time large, or beside the three facts.
- **Watch and CarPlay:** a small name line and the three facts in columns (the feed's time while feeding); no buttons.
- Seen in the simulator: the one-child card awake, asleep and feeding, two children, the closed and the open island. **Not seen:** StandBy, landscape and the minimal view (the simulator cannot show them), the Watch's Smart Stack and CarPlay.
- Still open from the guidelines check: Always-On contrast on a phone; a setting to show initials only on the Lock Screen; restarting the all-day card cleanly at Apple's eight-hour limit.

**Toddlers' facts, the potty switch, and one order for everyone (Tom, 20 November, evening).**
- **The same three places at every age:** food, then sleep, then the nappy or potty. A baby's card reads Fed, Awake, Nappy; a toddler's Ate, Awake, Potty (or Nappy). Before, a toddler's card began with Awake, so the boxes moved as a child grew. Today, the Lock Screen card, the open island and the Watch all follow it.
- **Toddlers on the Lock Screen:** a child past milk (the rule Today already used: no milk logged in two days and over a year old) gets Ate, Awake and Potty or Nappy on the card, asleep or awake, up to age four. Before, a toddler had a card only while asleep, and it showed Fed.
- **Moving between the nappy and the potty:** one tap, from the child's card on Today. Open the child's actions (the plus) and tap "Start potty" or "Stop potty", shown from 18 months, or touch and hold the Nappy or Potty box. The card's third box, the Lock Screen and the Watch follow at once. The setting in the child's details is unchanged.
- For checking: `-debugLive toddler` (Bea alone), and `-debugLiveTwo 1` now makes Bea a toddler asleep.
- The occasional test failure today was the simulator, not the code: the test runner hangs if Puggle is already open in the simulator. Closing it first, every run passed.

**A bedtime story (Tom, 20 November, evening).** When Puggle sits up in bed and a grown-up is in the armchair, they read her a story: the grown-up holds the book open and turns its pages (their `read` move), while she looks over at them and nods along now and then. After about forty seconds the book closes, she hugs her rabbit (her `hug` move, with hearts; the rabbit on her pillow is hidden meanwhile), the grown-up looks over at her, and after a quiet moment the next story begins. Both keep to one clock (`StoryTime`), so they stay together. Looking at each other here brings no "?". On her own in bed she still reads her own book. Not with Reduce Motion.

**The grown-ups, bigger and nearer (Tom, 20 November, evening).** Sitting, the grown-ups looked no bigger than Puggle. Two changes, chosen from pictures: every grown-up is 15% bigger in every scene (Nan 1.09, Mum 1.13, Dad 1.15, Pop 1.12 of her scale), and the armchair by the bed comes forward (drawn at 0.92 of full size with its feet at 232, from 0.76 at 212). The children are unchanged. For trying other sizes: `-debugGrownScale`, `-debugChairScale`, `-debugChairFloor`.

**Steam from Puggle's bowl (Tom, 20 November, evening).** Three short white strokes rose straight over her bill. Now three soft wisps, each one smooth line that sways as it rises, fades towards its top and leans to the right, staying below her eyes. They take turns, so there is always a little steam and never a crowd of it.

**The launch screen hands over to the splash without a jump (Tom, 20 November, evening).** Two causes:
- **Height:** iOS centres the launch screen's mark on the whole screen, but the splash centred it inside the safe area, about 16 points lower. The splash now ignores the safe area too.
- **Colour:** the launch screen shows its image without colour management, so Puggle's mark came out a stronger yellow and browner than in the app. It now uses `LaunchMark`, a copy of the mark with each colour converted so it shows as the app's own.
- Checked frame by frame in a recording. The phone keeps a picture of the launch screen from the last install; a fresh install or a restart shows the new one.

## Objects in Puggle's line, and the family card in Today's order (20 November 2026)

- Every outlined object (the rabbit, the cat, birds, crab, snail, butterfly, kookaburra, balloon, kite, beach ball,
  plane, glider, owl) takes Puggle's coloured line: a darker shade of its own colour, 2.2 points showing, as hers
  does on Today (`Outline.width` in `Rig.swift`). The things in front of Puggle in a room had kept the old dark
  line; they now follow the chosen style too. Furniture, scenery and the sky stay flat, without a line, so the
  characters and their things stand forward.
- More definition: the rabbit has pink inside his ears, a pale tummy and a stitched mouth; the cat has ginger
  stripes and a pale muzzle; the birds a paler breast.
- The armchair's back reaches down behind its seat, so no floor shows between them, and its shadow sits where its
  feet meet the floor.
- Today has no scroll bar.
- The family Live Activity: each fact keeps its column (food, sleep, then the nappy or potty), so a second child's
  Asleep sits under the first child's Asleep even with no feed logged. Rows run in Today's order; whoever is
  feeding or asleep still runs the island, but their row sits in its place. Anyone asleep has their own Woke up
  button. The open island shows the same rows as the Lock Screen.
- The Watch shows a sleep as "1h 2m", as the Lock Screen does; only a feed ticks in seconds.

## Log sheets, second pass (20 November 2026)

- Opened for one child, the sheet has no child picker; their name is in the title ("Ollie's nappy", "Looking
  after Ollie"). With more than one child to choose from, the picker stays.
- Each sheet opens at the height of what is in it, so nothing waits below the edge; a form taller than the screen,
  or the largest text sizes, open full height.
- Nappy and potty: everything optional comes first (colour, time, note) and the one-tap buttons last, nearest the
  thumb, so the time and note can be set before it saves.
- Time shortcuts say what they do: Now, 15 min ago, 1 hour ago, Yesterday. The day reads Today or Yesterday, and a
  date only further back; tapping it opens a calendar, keeping the time of day.
- Nappy colours are six labelled dots, all in sight.

## Every sheet fits what is in it, and the Live Activity outlasts eight hours (20 November 2026)

- `fittedSheet()` (in `Theme.swift`) opens a sheet at the height of its contents, measured with
  `measuredForSheet()` on a scroll view's contents or `measuredListForSheet()` on a list or form (iOS 18 and later;
  before, half and full height). Taller than the screen, or at the largest text sizes, it opens full height. Used
  by the log sheets, the day sheet, entry details, pump, milk on hand, play, the drawing pad's grown-ups panel,
  the data promise, reminders and the invite. Sheets that are a whole screen of their own (backups, a person, the
  feed timer, the sticker showcase) stay full height.
- iOS keeps a Live Activity for eight hours. Past seven, a fresh card takes over whenever one can be started (the
  app on screen, or a button on the card pressed), and the old one ends only after the new one is up.

## Pictures and interactions, another pass (20 November 2026)

- Only things that give light glow: the moon, the sun, lamps, lanterns, fairy lights, fireflies and fireworks. The
  painted wall stars and the constellations have no halo, and the television's light shows only after dark.
- The repeat patterns are a little looser, as if placed by hand: each mark turned a few degrees and a touch larger
  or smaller, the middle ones a point or two off centre. The tile still meets itself at its edges.
- Everyone with Puggle is turned a little towards her, and now and then looks over at her properly.
- Tap anyone: a grown-up nods with a heart, a friend waves, Pebble bounces, and a dozing one stirs; Puggle turns to
  see, with an "Oh!".
- A grown-up arriving gets a hug from her, with a heart.
- When she hops, a friend may hop back, as in a game of copy-me, instead of waving.
- Pulling the sky down far enough to show its surprises, she looks up: "Oh!".
- Pebble, six months and sitting, has baby moves of his own: a bounce where he sits with his arms up and feet
  kicking, a two-armed flap for hello, and now and then a kick (`baby_moves` in `tools/make_cast_rigs.py`).

## Always On, and initials only (20 November 2026)

- Always On, the card's buttons are outlines instead of filled blocks, and the words under the times are brighter,
  so nothing glares and everything stays readable on the dimmed screen.
- Settings → "Initials only on the Lock Screen": a first letter instead of each child's name on the Lock Screen,
  in the Dynamic Island and on the Watch's Smart Stack. Off unless chosen; the app shows full names.

## The next dose on the Live Activity (22 November 2026)

- When a medicine with a gap or a daily limit set by the parent was given in the last day, the card shows the
  soonest next dose as one line under the facts: "Paracetamol for Bea from 14:16", with the time left counting
  down. It goes when the time passes (the card's stale date is the sooner of what comes next and the dose). On the
  family card it takes the room of one row. Only the gap the parent set is used; the app never suggests a dose.
- A medicine waiting on its gap brings the card up even when nothing else would.
- For checking: `-debugDose 1` with `-debugLive`.

### Checking what had not been seen (22 November 2026)

- **Nothing in the air over Puggle had ever shown.** Her face names "none" for the air where the cast's leave it out, and the rig only filled an empty slot. Both now count as empty, so her heart for a grown-up, her "Oh!" and her "?" show. Looking up at you on coming back to Today stays calm, with no "?".
- **The looser patterns only showed on the eight-shape mix.** A one-square tile repeated the same small turns everywhere, so it looked ruled. One-square tiles are now laid out four by four before they repeat.
- Seen working: the dose line in the open island, the hug and heart for Nan, Nan's nod, Pebble answering a tap, Quill waving back.
- Not checked: Always On (the simulator has none).
- **Puggle hugs the grown-up, not her rabbit** (Tom, 23 November 2026). New moves `hug-right` and `hug-left` (`tools/bend_arms.py`, written with `--moves-only` so the arms are not bent twice): a small step towards them, a lean from the waist with her feet planted, both arms out to them, a squeeze and a rock, then upright again. The rabbit hug stays for story time.
- Seen once on the simulator: when the sample family first opens, Today can be rebuilt as it appears, and her glance and hug are then missed. It happened before this change too, and coming back to Today plays them as it should.
- **The island's badges are set apart by a black ring** (Tom, 23 November 2026). Each badge sits on a black disc a little wider than itself, so the front one cuts a clean gap into the one behind, and they overlap less, so the second initial can be read. On the watch, a sleeping child's line shows the island's moon in place of "Asleep", and a long name is shortened before the time is.

## Five small fixes on Today, from a look through the app (23 November 2026)

- **A card's + menu is brought into view.** Opening a lower card unfolded its choices under the tab bar. Today now scrolls the opened card to the middle of the screen.
- **Looking after entries show their own icon** in Today so far, History and the entry's page (`EntryIcon`): a toothbrush for brushing teeth, not the bath that stands for the kind.
- **The fade under the clock covers the clock.** It ended at the clock's height because the inset read as nothing where the sky runs up under the status bar, so words showed through. It is now near solid behind the clock and comes in sooner.
- **A child of a year or more has meals, not solids** (`Child.eatsMeals`): the sheet is "Bea's meal", "What did Bea eat?", "Save meal", and lists say "Meal · Porridge". A baby keeps "Solids" and "What did they try?".
- **Stop and Start potty are out of the + menu.** Among the things to log they read as an entry. The switch stays on the child's page and on a long press of the Nappy or Potty tile. The tile's code is kept, off (`ChildActions.pottySwitchInGrid`).

## Insights, a pass over what was wrong or hard to read (23 November 2026)

- **The heading says what the stretch is.** It ends yesterday, so "This week" on a Monday was all of last week. Now "The last seven days" and "The last thirty days", or "Since 10 November" when the entries began inside the stretch; the cards compare with "the week before".
- **The day everyday logging began is left as a gap** (`InsightModel.make`). A few hours of sleep beside whole days read as a drop and squashed the chart. "Everyday" is sleep, feeds, food, nappies and the potty: a haircut noted weeks earlier doesn't start the days. A stretch that reaches back before then starts where the entries do, a week at least.
- **One rule for "usual"** (`InsightModel.usual`): the four weeks before the stretch, or, where there aren't seven days there, every day there is once there are ten. Week and Month no longer disagree about whether a usual is known.
- **The usual-day ring's arcs end where the sleep ends.** Their round ends were drawn outside the run, about 25 minutes each way, so the marker for now could sit on a nap while the middle said "Awake". The "6 am" and "6 pm" labels now start at the ring's edge and run away from it.
- **The band's label keeps clear of the line:** above the band when the first days fall below it.
- **Meals can be charted** (`InsightMetric.meals`): "Meals" for a child past weaning, "Solids" for a baby.
- **The day being read wears a ring** on the chart. Tapping a day already showed its figure.
- **Patterns, with only a few months:** each bar has its figure above and "5 mo" below, and each bedtime its time. Bars are wider. The bedtime note says earlier is at the top.
- **A large title that scrolls away**, with the soft edge History has. The small fixed one sat on whatever scrolled under it.
- Left as they are: "What was logged" (already last, until Tom says whether it stays), and "Around 19:20, most nights between 19:05 and 19:20", which is what the nights were.

## The plus opens a sheet (23 November 2026)

Tom wasn't sure about the grid that opened inside a child's card. A sheet was built beside it, and he chose
the sheet after seeing the two side by side.

- The plus on a child's card opens a sheet, "Log for Ollie", with large tiles three across (`MoreToLogSheet`).
  The card doesn't grow, so nothing on Today moves.
- The sheet lists everything that can be logged for the child, including what the card's facts already log
  (a bottle, a nappy, a meal, the potty). The food tile says "Meal" for a child past weaning.
- Choosing a tile closes the sheet and then opens that entry's own sheet.
- With one child there is still no plus: their tiles sit open under the card.
- The grid in the card is kept. Launch with `-debugPlusGrid 1` to see it (`ChildActions.asSheet`).

Not built, and still there to try: a pop-up menu, or one plus for the whole family.

## The Watch app as pages (26 November 2026)

Tom sent screens from Apple's Sleep and Activity apps on the Watch, and from a tides app and a workout app,
to take a lead from. A paged version was built as a trial; he saw it and said to make it real.

- **Each child has four pages, turned with the Digital Crown** (`PuggleWatch/ChildPages.swift`). Children
  are still side by side. The single page is kept: launch with `-singlePage 1`.
- **Taken from those apps:** one idea a page, with dots down the right edge; the page's name under the
  clock; the child's badge in the corner, which goes back to the first page; a small coloured label, a large
  figure and a grey line under it; a strip for the day with a line every six hours; two weeks of bars with a
  line at each week's average; a colour at the top fading to black.
- **Left out:** a score or a verdict ("69, OK", "Consistent"), sleep stages, and Apple's colours.
- **Now.** "Awake 1h 11m" large with "Start sleep" in view under it, then Fed and Nappy, then the other
  buttons. Asleep and feeding keep their timer and button here.
- **Sleep today.** A strip from midnight to midnight with a block for each stretch asleep, a gap for each
  waking and a line at now. Under it "Asleep today", the total, and "Up at 6:40 · 2 naps".
- **Next.** The two soonest guesses from `NextUp` (sleep, feed or nappy), the first bright. While they are
  asleep it says so.
- **Last 14 days.** The fourteen whole days before today, a week each side, each with its average, and
  "Asleep a day" for the last seven. A day with no sleep logged is a gap and is left out of the average.
- **What the iPhone sends** (`WidgetSnapshot.Child`, written in `WidgetFeed`): `sleepsToday`, `sleepDays`
  and `coming`. A Watch whose iPhone has an older Puggle says "Open Puggle on your iPhone to see…".
- **For checking:** `-preview 1` fills the pages with made-up figures; `-previewPage 2` opens on the third.
- **Not checked:** the figures arriving from a real iPhone (the simulators aren't paired).
- **The page names are the child's colour** (Tom, 26 November): Ollie's in his blue, Bea's in her peach.
  The title is given as a view, which the Watch lets an app colour.
- ~~**Not right yet:** the fourteen days are as they were
  when the iPhone last wrote the summary, so after midnight they are a day behind until something is logged.~~
  Fixed 26 November: see "The fourteen days keep up with the date" below.

**Motion and the crown (Tom, 26 November).** He liked how smoothly a tides app and a depth app move with the
Digital Crown, and chose three things to build.

- **The crown along the day.** Tapping the strip on Sleep today opens it (`DayScrub`, in
  `PuggleWatch/Scrub.swift`). Turning the crown moves a marker along the day, the time under the clock
  follows it, and the words say what was happening: "Night, 11h 10m, 19:06 – 6:40", "Awake in the night,
  24 min", "Nap", "Awake". The sleep the marker is on stays bright and the rest dim. A tick on the wrist at
  each falling asleep and each waking. It opens first because on the pages the crown turns the page.
- **The crown day by day.** Tapping the bars on Last 14 days opens them as one row (`FortnightScrub`). The
  crown moves a day a click; the day it is on is bright, with its date and its hours.
- **Charts draw in, figures roll.** The blocks on Sleep today fill from the left and the bars on Last 14
  days rise one after another as the page arrives. Figures roll to a new value, on the pages and on the
  bottle amount.
- **A sleep starting is a change of scene.** The colour behind crosses to night over a moment, the timer
  fades in and a moon rises above it. Waking and feeding cross the same way.
- **Reduce Motion** leaves all of it still.

**Feeds and nappies on the day, and two fixes (Tom, 26 November).**

- **Marks under the sleep blocks:** a row of yellow dots for feeds and meals, and a row of sea-green squares
  for nappies and potty trips. A line under the figure says what they are and how many: "● 3 feeds, 1 meal
  ■ 3 nappies". The iPhone sends them as `marksToday`.
- **In the opened view** the mark the crown is on grows, the line under the figure says "Fed at 6:48",
  "Ate at…", "Nappy at…" or "Potty at…" in the mark's colour, and there is a lighter tick on the wrist.
- **The title no longer doubles the clock.** At now it says "Now"; turned back, it says the time it is on.
- **The cross that closes** is white on a dark disc. It took the child's colour, and white on pale pink or
  blue couldn't be read.
- Sleep today scrolls on a small Watch, where the strip, the figure and the key are taller than the screen.
  Checked on the 46 mm and 40 mm simulators.
- **For checking:** `-previewSheet day` with `-previewScrub 600` opens the day at 10:00;
  `-previewSheet days` with `-previewScrubDay 5` opens the days on the sixth.
- **Checked on the simulator** from recordings: the change of scene and the bars rising. **Not checked:**
  the strip filling in (the same method as the bars), the crown itself, which the simulator can't be turned
  by script, and how the ticks feel.

## The Watch's day view: a faster crown and one kind of tick (26 November 2026)

Tom, after trying it on his Watch: turning the crown along the day "feels incredibly slow" beside the tides
and depth apps.

- **Why.** The crown's sensitivity is how far it turns between two whole numbers of the value. Each whole
  number was one minute, at medium sensitivity, so a morning took hundreds of steps.
- **Now** each whole number is half an hour, at high sensitivity, still landing on single minutes
  (`DayScrub.step`). Chosen by reasoning, not by feel: the simulator's crown can't be turned by script.
  If it is now too quick, `step` is the one number to change.
- **One kind of tick, never two together.** A sleep's edge and a feed or nappy each played their own tick
  from their own place. The Watch stops one tick to start the next, so two at once were felt as none, and
  the one used for feeds was a longer "value went up" pattern. Now there is one light tick from one place,
  with at least a tenth of a second between ticks.

## The book moved to its own repository (26 November 2026)

Tom: "These are still in the hello-world repo. We should move to its own repo instead." He chose to move
the documents only.

- Everything that was in `docs/stories/` is now in the private repository `tomgarton/puggle-book`
  (https://github.com/tomgarton/puggle-book), with its history. The paths there are the old ones without
  `docs/stories/`: for example `handoff/specification/ONE_BOOT_MANUSCRIPT.md`.
- `docs/stories/` is removed from this repository, with the line in `.gitignore` that was only for it.
- The mentions above and in the Play tab's code now name the file in puggle-book.
- The board book in the Play tab stays here (`app/Puggle/Features/Play/`). It reads nothing from those
  documents: they were only named in comments.

## The Watch's fourteen days keep up with the date (26 November 2026)

The iPhone writes the summary only when something
changes, so after midnight Last 14 days was a day out until the next entry. Now the iPhone also sends the
day it wrote them for (`sleepDaysEnd`), and the Watch moves them on itself (`WidgetSnapshot.Child.sleepDays(now:)`):
the oldest days drop off and the day just ended is added from that day's sleeps, which the Watch already has,
counting a sleep still running up to midnight. A sleep that runs through more nights fills those too; a day
nothing covers is a gap, as on the iPhone. The pages are drawn again at midnight and on coming back to the
app in a new day. Five tests in `WatchPagesTests`. A summary from an older Puggle on the iPhone is shown as
it was. **Not checked:** midnight passing on a real Watch.


## The Watch after testing: taps, pages, stale figures and the small Watch (26 November 2026)

Tom: "I found a few things felt odd, and the haptic engine didn't engage with taps when I would expect them
to." Four agents tested the Watch app; Tom chose to fix everything listed.

**Taps**
- **One tick a tap.** Start feed, Log bottle, Log nappy, the badge, the day strip and the fourteen days now
  tick lightly (`Haptic.tap`). A saved nappy or bottle plays "success", a paused side a light tick, a start
  and a stop their own. A tap that fails plays only the failure, never two at once.
- **"Which side?" is a sheet** with Left and Right. As a dialog it stayed up over the feed it had started.
- **A timer tap waits up to four seconds for the iPhone** (`WatchModel.held`). Just after the app opens or
  the wrist is raised the link is not up yet: the tap used to show as done and never be sent, or be refused
  at once. Now it is sent when the link comes up, and put back with "Can't reach your iPhone" if it does not.
- **A nappy or bottle waiting to be delivered stays on the Watch** (`WatchModel.waiting`, kept between
  launches) and is put back on top of each summary until the summary has it, so it cannot flip back and be
  logged twice. The iPhone saves a tap once however many times it arrives (`watchTapsTaken`).

**Getting around**
- **A page that fits does not scroll** (`Fitting`), so one swipe turns it. It scrolls only on the small Watch
  or with larger text. Pages used to be a few points taller than the Watch's margin above the dots.
- **The badge goes to the top of Now**, from anywhere, including Now's own foot.
- **Swiping to the other child arrives on their Now page.** Unchosen: keeping the same page across children.
- **An arrow beside the figure** on Sleep today and Last 14 days shows they open, and the whole block is the
  button. Opened, "Turn the crown" shows until the crown is turned.
- ~~**Not changed:** swiping back up to Now lands at its foot, as the Watch's own paged apps do. Moving it to
  the top as the page was left stopped the page turn half way.~~ Fixed 26 November: see "Back up to Now
  arrives at its top" below.

**Figures**
- **The Watch asks the iPhone for a fresh summary as it comes to the front** (`WatchLink.refreshKey`), since
  the iPhone only sent one when something was logged. With the iPhone out of reach, Sleep today drops
  yesterday's sleeps after midnight, and Last 14 days moves on by itself (the section above).
- **A tap on the Watch shows on every page at once** (`WidgetSnapshot.Child.apply`): the day strip, the
  marks, and the guess it has answered goes.
- **The evening bedtime is the night, not a nap.** A sleep that starts from 17:00 to 05:00 is the night, the
  rule Patterns uses (`WidgetSnapshot.isNight`). In the evening the line reads "2 naps · Bed at 19:30".
- **Next only shows what is ahead**, checked every half minute, with "Around now" in the last minute. With
  nothing to show it says whether they are asleep, the iPhone has sent no guesses, or none is due.
- **A feed counts the time fed, without the pauses** (`feedBanked`, `feedSideSince`), and a paused feed shows
  that time over "Feed paused".
- **The opened day view keeps up with the clock** while it is open, staying at "Now" if it was left there.
- **The opened fourteen days say "14-day average"**, beside the page's "Average, last 7 days".
- **Under a minute is "just now"** for Awake and Asleep, as for Fed.
- **Log bottle only for a child who has bottles** (`usesBottle`), in ounces when the iPhone is set to them,
  half an ounce a click.

**Small Watch and larger text**
- The large figures grow with the text size (`rounded(_:_:)`); pages that no longer fit scroll, which keeps
  them clear of the title and the badge. The bottle sheet's hint is "Turn the crown". The closing cross on
  every sheet is on its own dark circle. Every bar in the opened fourteen days is the same width.

Five new tests in `WatchPagesTests`. **Not checked on a Watch:** every tick, the crown, the wait for the
link, a nappy waiting for delivery, and the refresh on coming to the front. The simulator has no iPhone
link and its crown cannot be turned by script. **Left as they were:** a sleep hides a running feed; the
running feed's counter sits close under the name on the small Watch.

## Back up to Now arrives at its top (26 November 2026)

From the Watch testing, sent on by Tom ("Yes, send to Watch"): swiping back up to Now from Sleep today
arrived at the foot of Now, among the buttons, not at "Awake" and "Start sleep".

- **Why.** Now is longer than the screen, so it is left from its foot, where the swipe to the next page
  starts, and it kept that place while out of sight.
- **Now** it goes back to its top once the page turn is over and Now has left the screen, without animation,
  so nothing moves that can be seen and the turn is not held up (`ChildPage`, on disappearing). Moving it as
  the turn began was what stopped the turn half way before. It is aimed at a mark at the top of the page;
  aimed at the edge it stopped about 20 points short, under the title.
- The badge's tap back to Now uses the same mark.
- **For checking without a swipe:** `-previewTurn 1` with `-previewScroll 1` opens Now at its foot, turns to
  Sleep today after four seconds and back four seconds later. `-previewScroll 1` now opens at the foot the
  first time only, where before it went to the foot each time Now appeared.
- **Seen on the simulator**, 46 mm and 42 mm: back at the foot without the change, at the top with it.
  **Not checked:** a real swipe and a crown turn on a Watch, where the turn is driven by the finger.


**TestFlight, 26 November 2026, 16:46 ACDT:** an upload of 0.1.0 from the Watch branch, `claude/watch-9e2c52`
at `cc1adcc`, pushed to GitHub first. App Store Connect gives it its number. It is the first build since
`eedff95` and carries all of 26 November's Watch work: the pages with the crown, charts that draw in, the feed
and nappy marks, the fixes after the four testing agents, the fourteen days keeping up after midnight, and
the swipe back up to Now arriving at its top. With it, the iPhone work in the Phone session's `44a5e9a8`.
`tools/testflight.sh` uploaded it by itself with the App Store Connect key, Watch targets and all, so the
Organizer is no longer needed.

## The Watch: a day view that holds, earlier times, double tap, Undo, meals and the potty (27 November 2026)

Tom, after using it: "The sleep today now scrolls too fast and skips over some of the nappies", and "logging
a bottle or nappy on the watch doesn't allow you to select the time it was logged, especially if you wanted
to adjust it earlier." He was asked, and chose each of these.

- **The day view holds at each event.** Why it skipped: each half hour of turning moved the marker 30
  minutes, and a feed or nappy only showed when the marker stopped within eight minutes of it, so a quick
  turn went past, and a nappy just after a feed was hidden by the feed. Now the day still goes by as fast in
  between, but the marker stands still at each falling asleep, waking, feed, meal, nappy and potty trip for
  two thirds of a step of turning (`DayScrubbing.hold`), with its tick. Two close together each get their
  own hold, so neither hides the other. A tick also plays for any passed in one quick turn.
  - Not chosen, kept: one event per click; just slower (10 minutes a step); faster the quicker you turn.
- **An earlier time, over the day strip.** Under Wet, Dirty and Both, under the bottle's amount, under the
  potty's choices and the meal, and under Left and Right for a feed, a line says "Now". Tapped, it opens the
  day strip with a marker, and the crown moves the time back five minutes a click, as far as 12 hours, on the
  last whole five minutes (`When.swift`). "Use this time" goes back to the choices, and the line then says
  "10:20, 25m ago". A feed goes back no further than the last feed.
  - Not chosen, kept: quick choices (Now, 5, 15, 30 minutes, 1 hour); change it after saving.
- **Start a sleep earlier.** Under Start sleep, "Start earlier" opens the same strip with Start sleep under
  it, going back no further than they last woke. The iPhone also never starts it before the last sleep ended.
- **Double tap** (finger and thumb, twice) presses Start sleep or Woke up on the child showing.
- **Undo after any tap.** For six seconds a bar at the foot says what was done ("Wet nappy saved", "Sleep
  started", "Feed paused") with Undo. Undo puts the screen back at once and tells the iPhone, which takes
  back that tap only: the entry at that time, the sleep it started, the sleep it ended (running again), the
  feed it started or the side it changed, or the feed it stopped (back, paused). An undo that reaches the
  iPhone before its tap means the tap is not saved when it arrives.
- **Meals and the potty for a toddler.** A child past milk has Log meal in place of Log bottle, and one
  training on the potty has Log potty (Wee, Poo, Tried, Accident, as on the iPhone) in place of the nappy.
  A meal is saved without its food, which can be added on the iPhone. In the sample family that is Bea.
- **For checking:** `-previewSheet` takes `potty`, `meal` and `earlier` as well; `-previewWhen 6` opens the
  time six clicks back; `-previewAwake 1` has Bea awake; `-previewUndo 1` shows Undo and leaves it up.

**TestFlight, 30 November 2026, 17:16 ACDT:** an upload of 0.1.0 from the Watch branch, `claude/watch-9e2c52`
at `e5846ff`, pushed to GitHub first. App Store Connect gives it its number. It carries 27 November's Watch
work: the day view holding at each event, earlier times over the day strip, Start earlier, double tap, Undo,
and meals and the potty for a toddler. To feel for on the Watch: the stops while turning the crown on Sleep
today, the crown going back in the "When?" strip, double tap starting and ending a sleep, and Undo.

## The Watch after a second round of testing (7 December 2026)

Tom: "It definitely feels better than it did, but it might still be a bit clunky." Three testers went over it:
one on the 42 and 46 mm simulators, screen by screen; one through the logic, with throwaway tests; one
counting taps and checking haptics, the dimmed screen, complications and VoiceOver. He was asked, and chose
to fix every bug found and to add the four below. The Now page and how Undo looks are still with him, as
drawings: a 2×2 grid with no scrolling, the log buttons straight under Start sleep, and Fed beside Awake;
and Undo as today's bar, a small pill at the top, a full-screen tick, or a button in the corner.

**Bugs fixed.**
- Undo now takes back what its tap did, and nothing else. The iPhone keeps a note of what each tap from the
  Watch changed (`WatchTaps`), and Undo reverses that note. Before, it guessed from how things stood when the
  Undo arrived, and testing found that:
  - undoing a switch to the other side paused the feed;
  - a sleep started earlier than they woke could not be undone;
  - Woke up on a sleep under a minute old could not be undone;
  - Undo of a tap that had changed nothing (a partner had already done it) ended or deleted the partner's.
- Each tap carries an id of its own. Two taps alike at the same chosen time, or two undos, were taken for one,
  and the second was dropped without a word.
- Double tap acts only on the child on screen. Before, every child's Now page listened for it.
- After "Can't reach your iPhone", Undo goes: nothing was saved to take back.
- The time picker never goes past the earliest time allowed. With the last wake or feed under five minutes
  ago, the crown had one click too many.
- On the days the clocks change, the day strip is 23 or 25 hours wide, so its hours sit where they should.
- A feed or nappy logged in the last half minute is now a stop on the day view.

**Added.**
- **Log during a sleep or a feed.** Under Woke up: Log nappy (or Log potty) and Log bottle (or Log meal), so
  a change or a dream feed in the night doesn't mean ending the sleep. Beside Stop feed, a round button logs a
  nappy.
- **Quick times in the time picker:** 5m, 15m, 30m and Woke, a tap each, with the crown for anything in
  between (going back two hours took 24 clicks). The time and how long ago now sit at the top right, beside
  the close button, so the strip is clear of it on the small Watch.
- **The side.** Which side to start on is marked "Right, next" after a feed on the left only, and the Start
  feed button says "Right next". After a feed on both sides the Watch cannot tell which came last, so it says
  "Last feed: both sides" and suggests neither. During a feed the other side reads "Switch to right", not
  "Start right". Double tap stops a feed.
- **The dimmed screen.** With the wrist down, the big buttons become outlines, the log buttons and Undo
  hide, and only the figures stay lit.

**Undo after logging: a tick that fills the screen.** Tom chose the full-screen tick of the four drawn. After a
nappy, bottle, meal or potty trip the screen shows a tick, what was logged ("Wet nappy", "Bottle, 150 ml"),
whose and when ("Ollie, 8:58"), and Undo, for three seconds or until tapped (`SavedTick`). It names the child
because a nappy for Ollie can be logged from Bea's sleep screen. A timer's tap (a sleep or feed started,
ended or changed) keeps the bar at the foot for six seconds, for now.
- Not chosen, kept: today's bar for everything; a small pill at the top; Undo in the top-left corner for timers.
- For the Now page he asked how other Watch apps fit several actions on a screen. Drawn for him: four big
  tiles (Workout's controls), a big button over three round icons (a call screen), corner buttons (Workout
  in watchOS 26), the 2×2 of capsules, and the list reordered (Medications). Not chosen yet.

**Still open:** the Now page layout; Undo for timers still covering the main button; the feed counter on the watch face counting its
pauses; a sleep hiding a running feed; timers needing the iPhone there and then; VoiceOver unable to change
the bottle amount, the time or the day view; complications for a chosen child.

## The Watch as a scroll of actions (7 December 2026)

Tom, shown the Now page drawn several ways, sent screenshots of Workout, Medications and Granola, and asked
whether Workout's way was better: "the activity option … where you can scroll between them like the
different exercises", noting that a chosen exercise "does have other actions on the page until you start
scrolling". It was tried first as a web prototype with the sample family, changed three times from what he
found, and then built (`ActionScroll.swift`).

- **One action to a screen, turned with the crown:** Start sleep, Start feed, Log bottle (or Log meal), Log
  nappy (or Log potty), always in that order with Start sleep first. Each shows whose it is and its own
  fact ("Ollie, awake 1h 11m") and, where the iPhone has a guess, what is due ("Sleep due 12:18").
- **Its buttons are on the page,** so most sheets are gone: a round Start sleep; Left and Right for a feed,
  the next side the large one; Dirty, Wet and Both; minus, a tick and plus for the bottle, starting at the
  last amount (a tap on the amount opens the old sheet, where the crown turns it a long way); a tick for a
  meal; and Wee, Poo, Tried and Accident as two rows of two, since four circles do not fit the small Watch.
- **A sleep or feed that is running is the first stop,** in night blue or honey, with Woke up, or the sides
  and Stop feed. The other actions are a turn away, so nothing needs logging from the sleep screen itself
  (he asked whether it did; the buttons added there on 7 December are not in this layout). A feed and a
  sleep running together are two stops, so the sleep no longer hides the feed.
- **The corners.** With a button in each top corner the Watch puts the time in the middle, as in Workout.
  Top left, a chart opens the child's day: Awake, Fed and Nappy together (which the scroll no longer shows
  on one screen), today's entries of that stop's kind, and Sleep today, Next and Last 14 days as they were.
  Top right, a clock sets an earlier time, with the quick times. The time is for the action showing: it goes
  when another action or child is turned to.
- **No Undo button for a sleep or feed.** He asked whether Undo was in the best place. For a minute after a
  tap the main button takes it back: Cancel sleep after Start sleep, Resume sleep after Woke up, Cancel feed
  after a feed starts, Resume feed after Stop feed. A double tap is not taken for two seconds after a
  change, so the gesture made twice does not start and then cancel. A nappy, bottle, meal or potty trip
  keeps the tick with Undo.
  - Not chosen, kept: the pill in the top-left corner; a round Undo beside the main button; the tick for
    timers too.
- **Removing an entry later.** In the chart's list, a swipe on a feed, meal, nappy or potty trip removes it
  (`WatchLink` `remove`). The iPhone moves it to Recently deleted as usual. Sleeps are not in the list yet.
- **Kept beside the pages.** "Use the earlier layout" at the foot of the chart's sheet goes back to the pages
  of 26 November, and "Use the new layout" at the foot of their Now page comes back. `-actionScroll 0`
  launches on the pages.
- **Not chosen, kept:** a 2×2 of tiles; a big button over round icons; corner buttons only; the list
  reordered; the scroll ordered by what is due; each action on a tile.
- **For checking:** `-previewStop nappy` opens on a stop; `-previewToday 1` opens the chart's sheet;
  `-previewDo startSleep` makes that tap a moment after launch.
- **Not yet tried on a wrist:** how the crown feels from stop to stop, double tap, and the dimmed screen.

**TestFlight, 7 December 2026, 11:35 ACDT:** an upload of 0.1.0 from the Watch branch, `claude/watch-9e2c52`
at `cd89273f`, pushed to GitHub first. It carries the scroll of actions, the tick after logging, the fixes to
Undo, the quick times and the dimmed screen, with the Phone branch's work as merged that morning. To feel
for on the Watch: the crown from stop to stop, double tap on the main button, Cancel sleep and Resume sleep
within the minute, a swipe to remove an entry behind the chart, and the screen with the wrist down.

**Larger words on the scroll of actions (7 December 2026).** On his Watch Tom found the words very small to read. The page was leaving the space under the buttons empty, and with a "due" line the words above were squeezed and shrank. Now the page runs down to just above the dots that count the children; the action's name is the title size, and the fact ("Ollie, awake 1h 11m") and what is due ("Sleep due 15:01", in the child's colour) are the body size; the picture is smaller, and goes where it and the words do not all fit (the bottle, and the feed on a 42 mm Watch). Button words are larger too. Seen on the 42 and 46 mm simulators for every stop; not yet on a Watch. Still open: where "what is due next" for the whole child is seen on opening the app, which the earlier Now page gave. The watch face piece and the Smart Stack do not show what is due.

**One plus for the family (7 December 2026, mock-up, open).** Tom asked for the plus to come out of each child's card, with one plus in the top right that opens a sheet where the child is chosen. Nothing built. Two pictures in `docs/previews/today/`, drawn over simulator screenshots of the sample family:

- `one-plus-where.png`, where it goes. Now: a plus on each card. A: beside the You button in the sky, made the same way. B: level with the greeting, above the cards, which is a shorter reach and leaves the scene clear. In both the card's sleep button moves to the edge.
- `one-plus-opens.png`, what it opens. Now: "Log for Ollie", the child known from the card. 1: one sheet with the children along the top, and a tap on a name changes the tiles to theirs. 2: a short sheet asks which child, then the sheet as it is now.

To settle: which place, which sheet, which child the first sheet opens on, and what a family with one child sees (they have no plus today, their actions sit open under the card). The plus on each card is kept whichever is chosen.

**A "Due next" card for the Smart Stack and watch face (7 December 2026).** Tom chose it from four ways to see what is due without opening the app (the others: open on the action due soonest; a Next screen one turn above the first action, which he wants drawn as options first; the due lines alone). A second Watch widget, "Due next" (`PuggleNextWidget`), in the rectangular and inline sizes: up to three lines, soonest first across the children, "Sleep 15:01", with the child's name when there is more than one, and "now" for twenty minutes once something is due. A sleep is left out while they are asleep and a feed while one is running. It asks the Smart Stack to raise it from twenty minutes before a due time until twenty minutes after. The first widget is unchanged. It builds; it has not been seen on a watch face or in the Smart Stack, which the simulator needs taps to set up, so the look and whether it rises are for Tom's Watch to show.

**One plus for the family, built as a trial (7 December 2026).** Tom chose B, the greeting's line: it clears the children's cards, and a tap on a child's name already opens their day with the same things to log, so the plus on each card was saying it twice.

- **Off unless asked for.** Launch with `-debugOnePlus 1` or `-debugOnePlus 2`. Without it each card keeps its plus, as before.
- **The plus** sits at the end of the greeting's line, in ink, level with the cards' edge. It shows for a family of two or more children, for anyone who can log, on the children-first layout. The cards lose their plus and the sleep button takes its place.
- **1, names along the top** (`FamilyLogSheet`): the tiles of "Log for Ollie" with the children above them. It opens on the first child who is awake, and a tap on a name changes the tiles and the title.
- **2, who first:** the sheet asks which child, then shows their tiles.
- **Pictures** from the simulator, sample family: `one-plus-built.png`, `one-plus-built-names.png`, `one-plus-built-who-first.png` in `docs/previews/today/`.
- **Still to settle:** 1 or 2; which child sheet 1 opens on; whether this becomes the layout for everyone. A family with one child is unchanged.

**The bottle screen after the Stand goal (7 December 2026).** Tom sent the Activity app's Stand goal screen as a better way to lay out the bottle and choose the amount. The bottle stop now has the amount large in an outlined box, with less and more either side and "ml" or "oz" under it, and one wide "Log bottle" button below, which double tap presses. The title and picture are gone from this stop, since the button names it; the fact and the due line stay above. Tapping the number still opens the amount to turn with the crown. Not done: turning the crown on the screen itself to change the amount, as the Stand goal does, because the crown turns between actions here. Seen on the 42 and 46 mm simulators; not yet on a Watch.

**"Both" on the family's plus (7 December 2026).** Tom chose the names along the top, and asked for a "Both" option that Settings can turn off.

- **The chip** comes after the children's names: "Both" for two children, "Everyone" for three or more. It carries the children's avatars, overlapping, so it reads like the names beside it (Tom, same day). It shows the tiles every child uses, without Past sleep, which is one child's. A tile opens the log sheet with every child ticked (`LogSheet.everyone`).
- **Settings, Today, "Log for both":** on to begin with. The row shows only while the plus is on trial.
- **Checked in the simulator,** sample family: Both, then Medicine, opened with Ollie and Bea ticked; with the setting off the chip is gone. Picture: `docs/previews/today/one-plus-built-both.png`.
- **Medicine and Vaccination are never under Both (Tom, same day):** "Medicine and vaccinations shouldn't be offered if the both chip is selected". With a child chosen they are there as before. Under Both the tiles are left out (`ChildActions.oneChildOnly`), and three things stand behind that: who a tile's entry is for is worked out at the tap and is nobody for these two under Both (`FamilyLogSheet.people`); Today will not open either for everyone; and the log sheet will not start either with everyone ticked. The sheet keeps no kind of its own, only who is chosen, so changing to Both has nothing to carry over. A medicine sheet opened from here is given one child, with no other to tick. Tests in `FamilyPlusTests`.
- **Not changed:** the log sheet's own "Everyone" button, where it opens for the whole family (the tiles layout), can still tick several children for a medicine.
- **Temperature and Weight are out of Both too (Tom, same day):** each is a reading of one child, and the sheet took one number for every child ticked. They join `ChildActions.oneChildOnly`, behind the same guards and tests. For Ollie and Bea, Both now offers Solids, Nappy, Milestone, Looking after and Note.

**The Next screen, one turn above the first action (7 December 2026).** Tom saw four places for "what is due next" running in the Watch app itself (screenshots from the simulator) and chose the first, with the large drawing. The app still opens on Start sleep. One turn of the crown upwards shows "Ollie, next": the soonest thing large ("Sleep 15:37", "in 1h 09m") and the next two small beneath (Feed, Nappy), each the soonest of its kind. A line tapped goes to its action. A sleep is left out while they are asleep, a feed while one runs; with nothing guessed it says "Nothing due yet". The places not chosen are kept behind launch options, for looking at again: `-nextOption b` (Next as the first screen, rows with chevrons), `c` (at the top of the chart's sheet, with a dot on the chart when something is within twenty minutes), `d` (a line at the top of every action), `none`; `-nextLayout 1` draws a list of three rows. Seen on the 42 and 46 mm simulators. Not exercised: tapping a line to go to its action, and the turn of the crown itself, which need a Watch. For the bottle screen Tom chose to keep the tap that opens the amount, so the crown turns between actions everywhere.

**The Next screen with nothing due (7 December 2026).** Tom found the bare "Nothing due yet" could be better. With nothing guessed, the screen now shows how the child is, drawn the same way: "Bea, now", the sleep fact large ("Asleep 50 min" or "Awake 1h 11m") with "Nothing due yet" under it, and the last meal or feed and the last potty or nappy small beneath. Each goes to its action when tapped. With nothing logged at all it is a moon, "Nothing due yet" and "Turn the crown to log". Seen on the 42 and 46 mm simulators with Bea.

**The one plus is the layout (7 December 2026).** Tom, asked whether to make it the layout for everyone: "Yes, for everyone". It is on without any switch, for a family of two or more children on the children-first layout. A family with one child is unchanged: their actions sit open under the card.

- **Kept:** the plus on each card, with `-debugCardPlus 1`; the sheet that asks which child first, with `-debugOnePlus 2`.
- **Settings, Today:** "Log for both" ("Log for everyone" with three or more) shows for a family of two or more. Seen in the simulator: `docs/previews/today/one-plus-setting.png`.
- **Today as it is now:** `docs/previews/today/one-plus-built.png`.
- **Not yet checked:** dark mode, the largest text sizes, three children, and a phone.

**TestFlight, 7 December 2026, 17:30 ACDT.** Uploaded from the Watch branch at `af351864`, pushed first with Tom's yes: the larger words on the scroll of actions, the bottle screen after the Stand goal, the Next screen one turn above the first action (and how the child is now when nothing is due), and the "Due next" card for the Smart Stack and watch face. For Tom's Watch to show: the crown turn up to Next, tapping a line to go to its action, the card's look and whether it rises in the Stack.

**Looking after in each child's card, and touch-and-hold menus (trial, 7 December 2026).** Tom chose "layout 2" from four sketches, and all four menus as sketched, to try behind a switch.

- **Off unless asked for.** Launch with `-debugCareInCards 1`. Without it Today is as it was: the Looking after card, what comes next under the tiles, and only the potty switch on a hold. There is no debug screen in the app, so the switch is a launch option like the others.
- **What comes next** ("Next sleep around 20:15", or the next feed or nappy if that is sooner) sits under the child's name, beside the sleep button. A medicine that is due, a feed that is running and the milk today stay under the tiles.
- **Looking after** is no longer its own card. Each child's card ends in chips, one for each thing logged or booked for them, with the words the card used ("Bath Yesterday", "Teeth Once today", "Dentist Booked · Tuesday 10:30"). A small wattle dot marks one past its usual gap; never "overdue", never red. A tap opens the log sheet on that item for that child; a booked visit opens as itself, where it can be changed or marked as done. `CareCard` is kept.
- **How often** lost its way in with the card's Edit, so with the trial on Settings, Today has a "Looking after" row that opens the same screen.
- **The menus,** each headed with the child's name and each also under VoiceOver's actions:
  - **Nappy:** Wet, Dirty, Wet and dirty; Change the last nappy; the potty switch as before. The Potty tile keeps only its switch.
  - **Fed:** Same bottle again with its amount (the child's last bottle with an amount, same milk); Start breastfeed, left or right (starts the timer; left out while a feed is running or if the child is not breastfed); Change the last feed.
  - **Awake:** Fell asleep 5, 10 or 15 minutes ago, leaving out any that would be before they last woke; Change the last sleep. At night soon after a waking it asks "Back to sleep?" as the sleep button does, and either answer uses the time chosen.
  - **Asleep:** Woke up 5, 10 or 15 minutes ago, leaving out any before the sleep began; Change this sleep.
  - **A chip:** Done now; Done earlier…; How often, with the usual gap under it. A booked visit has Change the booking in place of the first two, since marking it done has no Undo.
- **Every save from a menu** is for the child whose card was held, goes through `FamilyStore`'s quick saves (`QuickSaves.swift`), and leaves Undo on the Last saved bar. Nothing here can save a medicine, a vaccination, a temperature or a weight. Tests in `QuickSaveTests`.
- **Changed from the sketch:** a child who takes both bottle and breast had a menu on a tap of Fed, and a hold opened that same menu; in the trial the tap asks in a dialog so the hold is free. "Done now" for brushing teeth does not offer the stamp, which would cover Undo; tapping the chip still does. A quick save skips the log sheet's "already logged?" question for twins. Ate has no menu.
- **Seen in the simulator,** sample family: `care-in-cards.png`, `hold-fed.png`, `hold-nappy.png`, `hold-awake.png`, `hold-chip.png` in `docs/previews/today/`. Same bottle again saved and Undo took it away.
- **Not yet checked:** the Asleep menu and the night card's chips on screen, a booked chip, dark mode, the largest text sizes, VoiceOver's actions read aloud, a helper or a viewer, and a phone.

**Looking after in the cards is the layout (8 December 2026).** Tom: "Lets just build it, we don't need it as a trial, but keep the old layouts just in case". It is on without any switch, on the children-first layout, with the touch-and-hold menus. The Settings, Today row "Looking after" is there for everyone on that layout.

- **Kept:** Today as it was, with the Looking after card, what comes next under the tiles and only the potty switch on a hold: launch with `-debugCareCard 1`. The earlier `-debugCareInCards` does nothing now. The shared tiles layout is unchanged and keeps the Looking after card.
- **Seen in the simulator,** sample family, both ways. Today as it is now: `docs/previews/today/care-in-cards.png`.
- **Not yet checked:** as listed above for the trial.

**A chip past its usual gap says "due" (8 December 2026).** Tom asked what the yellow dot on Ollie's Nails chip was: on the Looking after card it sat beside "Usually every 7 days", on a chip it stood alone. He saw nine ways in the simulator and chose a word: "Nails 10 days ago · due". No dot, no colour; never "overdue", never red. VoiceOver still adds the usual gap, and the touch-and-hold menu still shows How often.

- **Kept:** launch with `-debugChipMark 1` for the wattle dot, 2 both numbers ("10 days ago, usually 7 days", which takes its own row), 3 a tinted chip, 4 a small clock, 5 order only, 6 "Nails about due" under the name, 7 no mark, 8 the word and the tint. `ChipMark` in `QuickSaves.swift`.
- **Seen in the simulator,** sample family, evening colours: `docs/previews/today/chip-due.png`.
- **Not yet checked:** daytime colours, the largest text sizes, a sleeping child's night card.

**Milk bar, a divider, and chips in one row (8 December 2026).** Tom, before pushing the new Today: the milk line had not changed with the rest. He saw seven places for it, liked a progress bar, asked for a piece for each feed with the pieces showing in the unfilled part too, then asked for a divider above the chips and chose one scrolling row over stacked rows.

- **Milk today** is a short line under the tiles, "510 of 900 ml today", over a bar in pieces: one filled piece for each bottle today, as wide as its share of the tin's day, then what is left in even empty pieces, one for each of the tin's feeds still to come (at least one). Past the tin's amount the bar is full. Without a tin there is no bar, only "510 ml today". The words "Tin suggests about" are gone from the card; the child's day still has the tin's line. The bar is hidden from VoiceOver, which reads the line.
- **A tin with its own headings, or a range of feeds (8 December 2026).** Tom had no bar on his phone though his tin was read. Its table was copied by the plain reader, so its headings were the tin's own ("Cooled boiled water (mL)", "Level scoops of powder", "Feeds per day") and its feeds were a range ("3-4"). The day is now read from any heading that says "water" and any that says "feed"; nothing is guessed from where a column sits, so scoops are never taken for feeds. For a range the bar is drawn to the top of the range. Kept as it was: a tin with no feeds column gives no bar. Picture: `docs/previews/today/milk-bar-range.png`.
- **The range at a glance, and a sheet behind the milk line (9 December 2026).** Tom found both ends too much at a glance: the card is a guide and the state of the day. For a tin with a range the card now says "190 of up to 900 ml today". The line and its bar open a sheet when a tin is saved: the day's milk against the tin with both ends in words, then the tin's own table. It is one sheet with nothing opened over it. Kept: `-debugMilkRange 1` for "190 ml today" with the bar alone, 2 for both ends on the card. Pictures: `docs/previews/today/milk-bar-range.png`, `docs/previews/today/milk-sheet.png`.

**First-time cards, a mock-up (9 December 2026).** Tom asked for more first-time sheets and flows in one style: a card that rises from the foot of the screen with the app dimmed behind it, a small drawing of the thing itself on a soft blue ground, one headline, one sentence, one button and a close cross. One idea to a card; a flow is a few cards with dots. Three are drawn and none is in the app yet: the running bar ("A feed or a sleep follows you"), touch and hold ("Touch and hold for shortcuts"), and reading the tin in three cards. They show only with `-debugIntro running`, `hold` or `tin` (and `-debugIntroPage 1` or `2`). Still to decide: which to keep, when each shows, and that each shows once and never over another sheet. Pictures: `docs/previews/intro/cards-1.jpg`, `docs/previews/intro/cards-2.jpg`.

**First-time cards, in the app (9 December 2026).** Tom chose all three, and asked for the copy in the app's voice with no widows or orphans. Each card shows once on an iPhone, one at most each time the app is opened, and rises from the foot (it fades with Reduce Motion). **Touch and hold** shows on Today once it has settled, for someone who can log. **The running bar** shows the first time the bar itself comes up. **Reading the tin** is three cards inside the reader's own sheet, the first time "Read the tin" is tapped, so nothing is stacked. The automated audit (`-uitest 1`) sees none unless `-debugIntroLive 1`. Copy: "the app", never the name or "we"; every button starts with a verb ("Continue", then "Read the tin"); headings are two lines broken by hand; the last two words of the text are tied so no word sits alone; each card leaves room for three lines so the button does not move. At the largest text sizes the drawing is left out. Not built: a way to see the cards again from Help.

**Movement in the cards, and Puggle stays when the app is swiped up (9 December 2026).** Tom asked for subtle animation and small touches in the cards. Each drawing has one quiet movement on a loop: the running bar comes up and stays while the menu moves along a page at a time; a finger comes down on the tile and its menu opens; the camera's corners close in and the rows are read one at a time; the number to check breathes; the day's bar fills a piece at a time. The words arrive a moment after the card, the dot for this card is a short bar, the buttons give under a finger, there is a soft tap as the card lands, and the card can be pulled down to close. With Reduce Motion the drawings are still and complete. Tom also saw Puggle and her friends vanish as the app was swiped up: they were hidden as soon as Today began to go, so the scene as left could never show before an entrance. Now everyone stays in place while the app is swiped up, in the app switcher and in the background; back within 20 minutes they were there all along, and after longer they step out and make their entrance. Known cost: after 20 minutes away they may show for a moment before the entrance begins. Kept: `-debugSceneLeave hide` is as it was.

**Coming back after a long while (9 December 2026).** Tom asked for the moment after 20 minutes away to be covered: a refresh of the whole scene, a skeleton, or a special entrance. He chose both of two, by what has happened. If the scene is the same as when the app was left (the place or room, her bed, day or night, the weather and who is with her), everyone stays where they are and she looks up, however long it has been. If any of those has changed, the scene as left is covered at once by a wash of the page, and the new scene comes up through it over about half a second with its full entrance. Reduce Motion keeps the wash and leaves out the entrance. Not chosen: a skeleton, which reads as loading when nothing is. For checking: `-debugAway same` or `-debugAway changed`. Known: the scene as left can still show for a frame or two while iOS opens the app, before the wash; the wash also dims the profile button for that half second.

**A first that waits, a colour wipe, and drifting depth: mock-ups (9 December 2026).** From four recordings Tom sent of another app's reward screens. Three ideas taken, all behind switches and none chosen yet. **A first that waits for a tap** (`-debugFirst show` over Today, `-debugFirst wrap` for a milestone added in a child's milestones, in place of the yellow hooray): the screen fills with the child's own colour, a wrapped parcel arrives and leans a little now and then under "Tap to open", and stays until it is tapped; then confetti, the milestone's mark as a round stamp, "A first", the child and the thing by name, and Continue. Nothing is on a timer. **The colour wipe**: that colour grows in as a circle from the foot of the screen. **Drifting depth** (`-debugDrift 1`): a few slow, soft shapes, the larger ones out of focus, behind the parcel, in the sky on Today when she is outdoors, and behind the drawings in the first-time cards. Left out on purpose: multipliers, points, quests, league tables and praise, which the writing guide rules out. Still to decide: whether the wrapped first replaces the hooray, where the wipe starts from, and how strong the shapes are. Pictures: `docs/previews/first/tap-to-open.jpg`, `docs/previews/first/drift-sky.jpg`.

**The present, redrawn (9 December 2026).** Tom: "The present could be improved." The first parcel was a square with a ribbon both ways and a quatrefoil, and read as a seal. Now it is a box of paper spotted in the child's colour, a lid that sits a little wider, a ribbon down the front, and a bow with two loops and two tails. The lid hops a crack when the box leans, and on the tap it lifts and tips away as the box sinks and the stamp rises from inside. With Reduce Motion it fades. The first drawing is kept behind `-debugParcel flat`. Picture: `docs/previews/first/present.jpg`.

**The present: depth, and a ribbon colour to choose (9 December 2026).** Tom asked for more depth and wondered about the ribbon in the child's colour, red, or a contrast to the ground. Depth: light from the upper left, so the box and lid shade away to the right, the lid casts a shadow on the box, the ribbon is lit on one edge and shaded on the other, the loops show their darker far side, the bow casts a little shadow, and the box sits on a soft shadow on the ground. The ground itself is always the child's own colour, one of the eight soft fields (Sky, Shell, Mint, Sun, Lilac, Rose, Sea, Stone). Ribbon, none chosen yet: `-debugRibbon ink` (the dark brown, as now), `child` (a deep shade of the child's colour), `red` (waratah), `contrast` (the colour across the wheel). `-debugFirstColour 0...7` tries a child colour. Picture of all four on four grounds: `docs/previews/first/ribbons.jpg`. **Chosen 11 December 2026: the child's colour, deepened.** It is now what the present wears; the other three stay behind `-debugRibbon ink|red|contrast`. All eight grounds: `docs/previews/first/ribbon-child.jpg`.

**The wrapped first replaces the yellow hooray (11 December 2026).** Tom: "Yes, replace it." Adding a milestone in a child's milestones (Family, the child, Milestones) now ends with the present in the child's colour, which waits for a tap. It has a full-screen cover of its own so the title, the back button and the menu are under it; the sheet has closed by then, so nothing is stacked. Continue fades it away. Puggle is not in it, where she stood in the hooray. The yellow hooray is kept behind `-debugFirst hooray`. Not changed: a milestone added from the plus on Today or in the book does not show it. Drift in the sky and in the first-time cards is still a trial (`-debugDrift 1`). Picture: `docs/previews/first/real-milestone.jpg`. **The heading (11 December 2026):** Tom: the title should be the thing itself, not "A first". Opened, it now reads the milestone as the heading ("First smile") with the child's name under it. Pictures: `docs/previews/first/heading.jpg`. **The space under the words (11 December 2026):** Tom: the lower half could work harder, for the look and for showing what to press; and sheets should run to the foot of the screen. Two trials behind `-debugFirstLayout`, none chosen: `lines` (everything lifted a little, with when it happened under the name) and `page` (a sheet of paper comes up from the foot and runs under the home bar, holding the heading, the name, when it happened, a dashed line and Continue; the stamp sits in the colour above). `plain` is as before and still what ships. Picture, left to right plain, lines, page: `docs/previews/first/layouts.jpg`. **Corrected the same day:** the paper should not touch the edges. It keeps a narrow border of the colour (8 points) at the sides and the foot, runs down past the home bar to fill what the phone allows, and its lower corners follow the screen's. Then: the child's avatar and name go above the heading on the paper, and when it happened stays below. Picture: `docs/previews/first/paper-sheet.jpg`. **Chosen 11 December 2026:** Tom: "Yes, use it." The paper is now the layout a real milestone gets; `plain` and `lines` are kept behind `-debugFirstLayout`.

**The sticker's finish: four trials (11 December 2026).** Tom: the sticker in the opened first "needs work", and he wants the proper style defined, with the trade's names for the shiny finishes (holo, reverse holo, cosmos, glitter). The round paper stamp was mine and ignored the app's own sticker (`StickerView`: a soft shape, a white die-cut edge, foil with a pressed quatrefoil repeat) and the earlier rule that a milestone earns a holographic one. `HoloSticker` (`Features/Potty/HoloSticker.swift`) is that sticker with a face that answers the light: the phone's tilt on a device (Core Motion), a slow drift in the simulator, still with Reduce Motion. Plain SwiftUI, no shader. Four finishes, none chosen: **holo** (the whole face is foil: pastel colours slide, bands of the spectrum run across, a band of glare crosses), **reverse** (foil surround, the picture on a plain paper plate), **cosmos** (deeper foil with dots and quatrefoils that light in turn), **glitter** (hundreds of tiny flakes that glint one by one, no glare). Sparkles are quatrefoils, never plain stars. To see them: `-debugStickerGallery 1`; on a new milestone: `-debugSticker holo|reverse|cosmos|glitter`. Until one is chosen a real milestone keeps the paper stamp. Not yet seen on a phone, where the tilt drives it. Picture: `docs/previews/stickers/finishes.jpg`.

**The sticker's foil and peel, after Tom's references (11 December 2026).** Tom sent four references: the sticker peel from React Bits (a sticker whose edge peels and rolls back, with a holo finish), and foil text, a hologram background and an award badge from shadcn and 21st.dev. The first foil, drawn with gradients, was too pale next to them. The foil is now a shader, `stickerFoil` in `Design/Sticker.metal`, written for this app after the way the peel sticker's holo works: a silvery film that takes some of the sticker's own pastel colour, wide slanted bands of rainbow that slide as the light moves, a bright spot under the light, and tiny flakes that each face their own way and flash in turn. Cosmos is a deeper film with dots and quatrefoils that light in turn; glitter has little rainbow and many square flakes in two sizes. The peel reuses `paperCurl` from `Design/Paper.metal` (the potty card's folded corner): the sticker lands with a corner up and the corner is smoothed down, and the edge nearest a finger peels back while it is held, showing a plain back. With Reduce Motion there is no arriving peel and the light is still. The gradient foil is kept behind `-debugStickerFoil drawn`. Still four finishes, none chosen; a real milestone keeps the paper stamp until one is. Not yet seen on a phone. Picture: `docs/previews/stickers/foil-and-peel.jpg`.

**Finishes by kind of moment: the ladder (11 December 2026).** Tom asked whether foils should differ by rarity, as on trading cards, and chose a ladder by kind of moment. The finish goes by what the moment is, never by chance and never by how anyone did: the same moment gives the same finish for every child, no sticker is called rare, and nothing is counted. Everyday stickers on the potty chart stay plain foil. A small first (a food, a tooth, a night slept through, a bath, a haircut) is **glitter**. Every other milestone, and anything a parent types in, is **holo**. A once-only day (the day they were born, a birthday) is **cosmos**. **Reverse holo** is for a milestone with the child's own picture on the plate; milestones carry no picture yet, so nothing gives it. The table is `StickerFinish.milestone(_:hasPicture:)`, which reads the milestone's words, with tests. A new milestone now opens to its sticker; the round paper stamp is kept behind `-debugSticker paper`, and `-debugSticker holo|reverse|cosmos|glitter` still forces a finish. Not done: the stickers kept in the book or on the potty chart do not use these finishes, and the dry week has no cosmos sticker yet. Picture: `docs/previews/stickers/ladder.jpg`.

**A bigger sticker and a better peel (11 December 2026).** Tom: the sticker can be bigger, and the peel "doesn't look as good as the reference". The sticker in the opened milestone goes from 176 to 236 points. The peel has its own shader now, `stickerPeel` in `Design/Sticker.metal`, in place of the potty card's `paperCurl`: the same rolling round a thin cylinder, with soft edges, a grey back that has a line of sheen along the roll and a little grain, and the peeled part's soft shadow on the sticker and on the page beside it. The edge nearest the finger lifts on touch and then follows the finger, as far as a little past the middle; let go and it lies back down without a bounce. Held, the sticker comes up off the page a little (slightly larger, a wider shadow). The edge, the foil and the mark are peeled as one picture. Unlike the reference, the sticker cannot be picked up and thrown, and the light on the foil does not follow the roll. Picture: `docs/previews/stickers/peel.jpg`.

**The foil answers the hand, and what a sticker is made of (11 December 2026).** Tom, after a closer look at the reference's options (finish: gloss, matte or holo; curl radius; back colour; lighting; shadow; drag, swing, throw): the holographic effect "should also move with the accelerometer and when being peeled, not just by itself". The light on the foil comes from the phone's tilt on a device (it always did; the simulator has no tilt and drifts instead). Now the hand moves it too: while the sticker is held the light goes to the finger, and it shifts as the edge is peeled back. A sticker also has a material, `StickerStock`, which sets how the edge rolls and what the back is: **vinyl** (a tight roll, grey back with a line of sheen; what stickers are unless said), **thick vinyl** (a wide roll that lifts further) and **paper** (the tightest roll, a cream back with a grain and no sheen). To try them: `-debugStickerStock thick|paper`. None chosen for any kind of sticker yet. Not taken from the reference: a plain gloss or matte face without foil, and picking the sticker up to drag, swing and throw it. Picture: `docs/previews/stickers/stocks.jpg`.

**Paper confetti (11 December 2026).** Tom: "We should also fix the confetti", with a reference, the Paper Confetti component. The confetti before moved each piece along a fixed curve and squashed it to look like turning. `PaperConfetti` (`Design/PaperConfetti.swift`) treats each piece as a small sheet in space, the way the reference does, written for this app in SwiftUI: it is thrown and goes like a ball for a quarter of a second, then the air takes hold, pushing hard on its face and hardly at all along its edge, so it tumbles, flutters and slides sideways as it falls. Pieces are lit from the top left with a darker back, about one in five is foil and flashes as it turns, nearer ones are larger, and each has a soft shadow on the page. Shapes: rectangles, squares, circles, long strips, and Puggle's quatrefoil. Colours are the app's own. A new milestone's present throws it; the flat confetti and the other bursts are kept behind `-debugHooray flat|shapes|shower|blossoms`. Not done: the old yellow hooray and the save sparkle on Today still use the old bursts; no cannons from the corners or rain, which the reference also has. Nothing with Reduce Motion, as before. Picture: `docs/previews/first/paper-confetti.jpg`.

**Paper confetti elsewhere (20 December 2026).** Tom chose "Confetti elsewhere". The few sparkles round Puggle when an entry is saved are now the same paper, small: `PaperConfetti(style: .sparkle)` throws nine little quatrefoils all round her head (five when a child is asleep or at night, and fainter), in the sparkle's own three colours, one in three foil. They pop out, slow, hang for a moment and are gone in about a second, turning in space and catching the light as they go, with no shadow, since there is no page behind them. The old yellow hooray (`-debugFirst hooray`) throws the milestone's paper confetti too. The flat versions of both are kept behind `-debugHooray flat`. Checked in the simulator: the save sparkle by day. Not checked: the sparkle at night or with a child asleep, the yellow hooray, a phone. Picture: `docs/previews/first/save-sparkle.jpg`.

**Kept stickers take the new foils (20 December 2026).** Tom chose "Stickers in book". `StickerStyle` has a `finish`, and `StickerView` draws a sticker with one from the same `stickerFoil` shader as a new milestone's sticker, lit from one fixed place: kept stickers sit still, many to a page, and only the large one in the present moves. Which finish: a finished card's shiny sticker, on the potty chart and in the book, is holo; potty days are holo; new foods are glitter; a milestone's follows the ladder by its title (cosmos for born and birthdays, glitter for the small firsts, holo otherwise). The flat-colour stickers (first wee, first poo) have no foil and are unchanged. Shapes, colours and pictures are as before, except a milestone's: Tom chose "Yes, match" the same day, so a kept milestone is the sticker that was in the present, a quatrefoil in rainbow foil (`StickerStyle.milestone`). The blossom in sunset colours is kept: `-debugStickerBook blossom`. The sticker to turn over (`StickerDetailView`) keeps its own shimmer and its plain front, since a shader does not draw in a picture made off screen. The plain gradient foil is kept: `-debugStickerBook plain`. One of each kind on a page: `-debugStickerBook grid`. Not decided: cosmos for a potty week. Checked in the simulator on the `grid` page by day; not on a real child's page, the potty card, at night, or on a phone. Picture: `docs/previews/stickers/kept.jpg`.

**Start sleep now, from the sleep sheet (20 December 2026).** Tom: tapping Awake on the Live Activity "does pop up with a sheet for a sleep, but it doesn't give you an option to start a sleep". That sheet adds a sleep that has ended, and opens from the Live Activity, a widget, the Lock Screen and "Past sleep". With one child chosen who is awake, it now begins with a "Start sleep now" button: one tap starts the sleep and closes the sheet. At night, within 90 minutes of a waking, it asks "Back to sleep?" first, with the same three answers as the card's button. Under it, "Or add a sleep that has ended:" and the two times as before. Not shown when editing, for a viewer, or with more than one child chosen; then the old line about Start sleep on Today stays. Checked in the simulator by day from `puggle://log/awake`. Not checked: the night question, a real Live Activity, a phone. Picture: `docs/previews/today/start-sleep-now.jpg`.

**The present from Today's plus (20 December 2026).** Tom: "Show the present for milestones added from Today's plus." A milestone saved from Today's log sheet (a card's plus, the family's plus) now arrives wrapped once the sheet has gone, as it does from the Milestones page: `FirstPresents` on Today shows `FirstCover`. Saved for two children at once, each has their own present, one after the other, in name order. With `-debugFirst hooray` Today shows nothing, since the yellow hooray belongs to the Milestones page. Checked in the simulator for one child. Not checked: "Both", a phone. Not done: a milestone added from the book tab.

**Cosmos is thick vinyl (20 December 2026).** Asked which material each sticker is made of, Tom chose "Thick for cosmos": the sticker in the present is thick vinyl when its finish is cosmos (born, birthdays), so the edge rolls wider and slower and it lifts further when held; holo and glitter stay thin vinyl. Paper is kept and unused. `-debugStickerStock vinyl|thick|paper` still overrides for checking. Not looked at on screen after the change; the thick roll itself was seen on 11 December.

**What cosmos is for (20 December 2026).** Asked whether a week of potty days should be cosmos, with the two side by side (`docs/previews/stickers/potty-week.jpg`, `-debugStickerBook potty`), Tom: "Cosmos should be used for an extra special (almost one of a kind) sticker." So cosmos stays for the once-only days (born, a birthday) and is not given to a count; every potty-day sticker stays holo. A new sticker gets cosmos only if it is nearly one of a kind.

**Reverse holo parked; the sticker can be carried and thrown (20 December 2026).** Asked one at a time: a photo on a milestone, for reverse holo, Tom: "Park it", so reverse holo stays built and unused. Dragging, Tom: "Add drag and throw". In `HoloSticker` a touch in the middle (within a quarter of its width of the centre) picks the whole sticker up: it follows the finger, swings behind it from above its middle, and the foil's light shifts as it is carried. Let go while moving and it carries on the way it was going for a fifth of a second, no further than 0.7 of its width, then springs back to its place and swings to rest. A touch nearer the edge still peels. With Reduce Motion it can be carried and eases straight back. Checked in the simulator on a new milestone (the throw then reached 1.1 widths, which went off the side of the screen, so it was shortened; the shorter throw was not watched). Not on a phone.

**The drift stays off (20 December 2026).** Shown Today's sky and a first-time card with the drifting shapes off and on, side by side, Tom: "Leave them still". The trial is kept behind `-debugDrift 1`.

**A ribbon for the Sun ground, to choose (20 December 2026).** On Sun the ribbon's deep shade of the child's colour comes out olive. A warmer, lighter try toward amber is behind `-debugRibbon warm`. Picture of four on Sun (child's shade, warm, ink, red): `docs/previews/first/sun-ribbons.jpg`.

**Amber on Sun, and a bow you can see through (20 December 2026).** Tom chose "Warm amber": on a yellow ground (only Sun, of the eight) the ribbon is the child's colour taken warmer and lighter; the other seven keep their deep shade. The olive is kept behind `-debugRibbon child`. Tom also asked: "Should the holes in the ribbons show the background and depth of the ribbon?" Yes: each loop of the bow is now a band curled round, with the inside of the band showing darker along the top where it curls away, and under that a hole through to whatever is behind. The loops as first drawn, with a dark patch and no hole, are kept behind `-debugBow solid`. Checked in the simulator on Sun and Sky, at rest; not while the lid lifts, at night, or on a phone. Picture, before and after on each: `docs/previews/first/bow-loops.jpg`.

**Tips in Help: the first-time cards again (20 December 2026).** Tom: "Yes, add it." Help and about begins with a Tips section: "Show touch and hold", "Show the bar above the menu", "Show reading a tin". Each opens its first-time card as it was, on a clear cover of its own so it is over the search field and the menu at the foot (as an overlay on the page, the search field covered its button). The tin's last card ends in "Close" there, since "Read the tin" would lead nowhere. Seeing one again does not change whether it has shown the first time. The section hides while searching. Checked in the simulator: the tin's three cards from Help. Not checked: the other two from Help, large text, VoiceOver, a phone. Picture: `docs/previews/help/tips.jpg`.

**No bar for medicine (20 December 2026).** Asked whether medicine on Today should get a bar like the milk bar, Tom: "Not now". The worry: empty pieces read as more to give, and a rolling 24 hours is not "today". The question before a dose that is too soon or one too many stays as the only check.

**The present at night, at large text and with Reduce Motion (20 December 2026).** Tom: "Check night and motion." Looked at in the simulator, with the night look forced on by setting its hours to the whole day. Three faults at night, all fixed: "Tap to open" was dark ink on the dark ground and could hardly be read (it is paper-coloured at night now); the child's letter in its badge on the paper sheet was dark on the dark night colour (light at night now); and the sticker's picture took its night colours, a dull brown quatrefoil with pale lines, although a sticker is printed and its foil and white edge stay as they are (the picture keeps its day colours now, in the present and in the book). Nothing else needed changing: the paper confetti and the save sparkle show at night, the sparkle with fewer pieces; at the largest text size a three-line title, the date and Continue all fit on the sheet; with Reduce Motion there is no confetti, the soft shapes and the foil hold still, and a carried sticker goes back to its place without the throw or the swing. Left as it is: at the largest text the child's badge stays 30 points beside a much bigger name. Not checked: a phone, VoiceOver, the kept stickers' page at night with a child's real stickers. Picture: `docs/previews/first/night-and-large.jpg`.

**A correction: the Milestones tab has no way to add one (20 December 2026).** The entry on the present from Today's plus ends "Not done: a milestone added from the book tab", and the testers' note for the second build of 20 December said the same. That was wrong. The Milestones tab at the foot shows the book and has no button that adds a milestone: its only controls are the book itself and the menu that chooses whose book. A milestone can be added in two places, Today's plus and a child's Milestones page under Family, and both show the present. The line is taken out of the testers' note. Whether the tab should have a way to add one is a question for Tom.

**Adding a milestone from the Milestones tab: two to choose from (20 December 2026).** Tom: "Show me a mock-up." Both are built behind a launch switch and neither shows without it. `-debugBookAdd plus`: a round ink plus beside the child's name at the top, as on Today. `-debugBookAdd menu`: "Add a milestone" as the first line of the menu under the child's name, so the page looks as it does now. Either opens the milestone sheet for the child whose book is showing, and the present arrives once the sheet has gone. Checked in the simulator: the plus, through to the present. Not checked: the menu's line through to the present, the scrapbook, night colours, a phone. Picture: `docs/previews/book/add-a-milestone.jpg`. Waiting on Tom's choice.

**The plus on the Milestones tab (20 December 2026).** Tom: "The plus." The round plus beside the child's name now shows without a switch, for anyone who can add entries. The line in the menu is kept behind `-debugBookAdd menu`, and `-debugBookAdd none` shows the page as it was. Checked in the simulator: the passport by day through to the present, and the scrapbook in the night look, where the plus is light with a dark mark. Not checked: large text, VoiceOver, a phone.

**A tip jar, built and waiting for its prices (20 December 2026).** Tom: "Can we add a tip jar section. Again, lets look at Chris Selig's apps (Apollo for Reddit) for the best references." What Apollo did, from a search today (figures differ between sources and years, so treat them as rough): a tip jar in Settings with named sizes, most recently five from about $1 to $20 ("Nice", "Kind", "Generous", "Amazing", "Godzilla"); Pro as a one-off of about $5; Ultra as a subscription of about $1.49 a month or $12.99 a year, started only because its features (notifications) needed a server that cost money each month; and a lifetime Ultra at about $50. Built here: `TipJar.swift`, a row "Tip jar" under Help in Settings and a page with four sizes, each a consumable purchase through StoreKit (`com.tomgarton.puggle.tip.small`, `.medium`, `.large`, `.huge`). The names say what the tip might buy the person who makes the app: a coffee, a slice of cake, a bunch of flowers, a dinner out. A tip unlocks nothing and the page says so. After a tip the heading thanks them and paper confetti falls. The row shows only once the sizes load from the App Store, so until the products exist in App Store Connect (which needs the Paid Apps agreement, and is Tom's to do) nobody sees it. `-debugTips 1` shows it with made-up prices and a pretend purchase. Checked in the simulator that way only: the row, the page, a pretend tip. Not checked: a real or sandbox purchase, a failed one, Ask to Buy, night colours, large text, VoiceOver. Not decided: the sizes' names and prices, a thank-you beyond the words (the spec's earlier idea was a supporter badge, an icon or an outfit), and whether there is a Pro. Picture: `docs/previews/tips/tip-jar.jpg`.

**The tip sizes' names (20 December 2026).** Tom kept "A coffee" and "A slice of cake" ("think the others could be better"), then chose "Takeaway and babysitter", adding that the babysitter one "might be misconstrued in its current form". So the four are: A coffee, A slice of cake, A takeaway dinner, A babysitter. The last was first "A babysitter for the evening", which ran to two lines; asked, Tom said "Shorten it". "An evening's babysitting" still wrapped, so it is "A babysitter", which fits on one. The last was offered as "A night with a babysitter", which could be read the wrong way. Not chosen, kept here: A pizza night and A weekend lie-in; A box of nappies and A full night's sleep; A bunch of flowers and A dinner out. The confetti on the page covers the whole screen, after Tom saw it cut off in a line under the title.
- **A hairline** sits above the chips, between today's numbers and Looking after.
- **Chips** are one row that scrolls sideways and runs to the card's edges, so a cut-off chip shows there is more. Any chip that is due comes first, then any booked visit, then the rest (`dueAndBookedFirst`, tested), so those are never off screen.
- **Kept:** `-debugMilkLine 0` the line as it was, 1 inside the Fed tile, 2 a chip, 3 under the name, 4 a plain bar, 5 the short line alone, 6 not on the card, 8 the tin's feeds as even slots that fill across. `-debugChipRow 0` chips that wrap onto rows in their own order. `-debugChipDivider 0` no hairline.
- **Medicine:** Tom wondered about showing it in a similar way. Not built. A bar could read as a target when a limit is a ceiling, shows how many but not when, and a day from midnight is the wrong window for a 24-hour limit; dots after the time, counted over 24 hours, were offered instead. Waiting on Tom.
- **Seen in the simulator,** sample family, evening colours: `docs/previews/today/milk-bar-one-row.png`.
- **Not yet checked:** daytime colours, the largest text sizes, a sleeping child's night card, a child with bottles and no tin, more bottles than the tin's feeds, swiping the row on a phone.

**A band for what is running (trial, 8 December 2026).** Tom: reuse the sample family's band round the menu, "a bit more like the 'now playing' from music apps", so a running sleep or feed can be seen and opened from anywhere.

- **Off unless asked for.** Launch with `-debugRunningBand 1` for the band round the menu, or `2` for a second look closer to a music app: a glass capsule of its own just above the menu, the child's avatar, two lines ("Ollie feeding" over "Left · 6 min"). `RunningBand.swift`.
- **What it shows:** a feed in the child's colour with a pause button; a sleep in the night colour with no button, so nothing just above the menu can end a sleep by a stray touch. Feeds come first; anything else running shows as a small avatar beside it. Never yellow, which stays the mark of made-up entries.
- **A tap** goes to Today and opens the sheet that feed or sleep already has, by the same road as a widget's link.
- **Hidden while the card says it.** On Today, while that child's card is on screen, the band steps away; it fades and rises back in once the card is scrolled off or another tab shows (Tom: "we don't need to duplicate it").
- **The sample family's notice** gives up the band while something runs and becomes its small pill, kept at the top of the screen.
- **Not done:** opening the sheet over the tab you are on; a swipe between two things running; the Last saved bar still sits above the band; pause not pressed in testing. Not checked: daytime colours, large text, VoiceOver, a viewer, iPhones before iOS 26 (no band there).

**Chips fade at the card's edges (8 December 2026).** Tom's screenshot showed a chip cut hard at the card's edge. The one-row strip now fades out over the last stretch on each side.

**The running bar is a glass capsule, and it is on (8 December 2026).** Tom saw both looks and chose the glass capsule. It shows without any switch while a feed or a sleep is running, on iOS 26 and later.

- **Kept:** `-debugRunningBand 1` the band round the menu; `-debugRunningBand 0` no bar.
- **Seen in the simulator,** sample family, evening colours: the bar on History (`docs/previews/today/running-bar.png`), hidden on Today while the child's card is on screen and back once it is scrolled off, a tap opening the feed timers, and pause turning it to "Paused" with a play button that opens the timers.
- **Not done:** opening the sheet over the tab you are on (it goes to Today first); a swipe between two things running; Undo inside the bar (the Last saved bar still sits above it for a few seconds after a save).
- **Not yet checked:** daytime colours, the largest text sizes, VoiceOver, a viewer, a phone, iPhones before iOS 26 (no bar there).

**The tip prices are soft grey pills (20 December 2026).** Tom, of four dark pills in a column: "I don't think these all need to be primary buttons". Shown four ways (dark, soft grey, outline, each row's own colour); Tom chose soft grey: a faint ink wash with ink text. The others stay behind `-debugTipPill ink|outline|colour`. Looked at in the simulator by day and at night; not with large text or VoiceOver. Pictures: `docs/previews/tips/price-pills.jpg`, `docs/previews/tips/price-pills-chosen.jpg`.

**Extra app icons as a thank-you for a tip (20 December 2026, being decided).** Tom: "I feel like if someone tips, then they should get access to some other app icon options", then "Maybe some of them could use the holographic stuff we worked on?" Twelve plain ideas drawn from Puggle's rig (grounds, faces, hats, sunnies): `docs/previews/tips/icon-ideas.jpg`, made by `docs/tools/make_icon_ideas.py`. Four foil ideas in the stickers' colours (A holo ground, B holo sticker, C cosmos, D glitter): `docs/previews/tips/icon-ideas-foil.jpg`, made by `docs/tools/make_icon_ideas_foil.py`. Tom chose all four foil icons for the set. An app icon is a still picture, so the foil is painted in and does not move. Not decided: which plain icons; whether cosmos is kept for the largest tip (Tom's rule: cosmos is for something almost one of a kind); how a tip is remembered (a consumable is not restored by Apple, so a new phone or reinstall loses it unless the app keeps a note in iCloud); that the icons open for the person who tipped, not the family; and the page's line "it doesn't unlock anything", which would have to change. Nothing built in the app yet; the icons are sketches and need drawing properly, at real size and in the dark and tinted looks.

Tom then chose all twelve plain icons as well (number 1 is the icon everyone has). The set is the default, eleven plain extras and four foil ones.

Tom chose "Cosmos for largest": any tip opens every icon except cosmos, which only the largest tip (A babysitter) opens.

Tom chose "Apple's history" for remembering a tip. Checked against Apple's documentation on 20 December 2026: the Info.plist key `SKIncludeConsumableInAppPurchaseHistory` (Boolean, false by default, iOS 18 and later) makes `Transaction.all` and `Transaction.latest(for:)` include finished consumables. Apple warns against delivering content twice from that history; opening icons is the same however many times it is read. The app supports iOS 17, where a note on the phone is the fallback. Not built yet.

**The extra app icons, built (20 December 2026).** Tom chose the wording: the paragraph now says "everything the app does is free", and the small print "It isn't a subscription. As a thank-you, any tip opens extra app icons, and the largest opens one more." `app/tools/make_extra_icons.py` draws the fifteen icons from the rig as Icon Composer documents in `app/Puggle/Resources/Icons/` (four groups each, which is the most Apple's tool allows) and a small picture of each for the chooser; `project.yml` lists them as alternate icons. The sparkles on Lilac, Cosmos and Glitter are quatrefoils. `AppIconChooser.swift` is a card on the tip jar page under the prices: all sixteen shown, the ones not yet open at half strength, the chosen one ringed. `TipJar` keeps which sizes were given, from Apple's history and a note on the phone, and its Settings row stays for someone who has tipped even when the App Store cannot be reached. `-debugTipped small,huge` pretends tips. Checked in the simulator: nothing given, a small tip, the largest tip; choosing "Asleep at night" changed the Home Screen icon and stayed chosen on the next launch. Not checked: a real or sandbox tip, reading Apple's history (it needs the products to exist), iOS 17, night, large text, VoiceOver, the icons at real size in the dark, clear and tinted looks on a phone. Not asked yet: whether the chooser should also have its own row in Settings. Pictures: `docs/previews/tips/icons-drawn.jpg`, `docs/previews/tips/icon-chooser.jpg`.

**An App icon row in Settings (20 December 2026).** Tom: "Add a row in Settings for the app icons". Under Look and feel, after Appearance and night: "App icon" with the chosen icon's name. It opens a page with the same chooser and, until cosmos is open, an "Open the tip jar" button (the tip jar reached that way leaves its own icons card out). Like the tip jar's row it shows only once the tips exist or someone has tipped. The chooser also stays on the tip jar page. `-debugSettings icons` shows the page. Checked in the simulator with a pretend small tip. Picture: `docs/previews/tips/app-icon-row.jpg`.

**Guideline 5.1.3 and iCloud, looked into (20 December 2026).** Read from Apple's guidelines page today, 5.1.3(ii) in full: "Apps must not write false or inaccurate data into HealthKit or any other medical research or health management apps, and may not store personal health information in iCloud." The list of HealthKit and similar APIs sits in (i), not (ii), so on its words the iCloud clause is not limited to HealthKit apps, and "personal health information" is not defined. Apple has not clarified it: on its developer forums, thread 838493 (July 2026) asks whether a private CloudKit database is covered and App Review's reply only points to a one-to-one App Review consultation through Meet with Apple; threads 844159 (August 2026) and 653141 (July 2020) ask the same and have no reply. Against the risk: no report was found of a rejection under this clause for an app that does not use HealthKit (from two searches only, so weak), and baby trackers on the App Store today say they sync through iCloud and record medicine, temperature and growth: Mango Baby (id1512238725) and Mommy - Baby Tracker & Diary (id1600039921), both listings read today. A 2014 version of the rule is said to have named "apps using the HealthKit framework"; that was not verified. Reading: low risk, not none. What would lower it: book the App Review consultation and ask; say in the App Review notes that the app does not use HealthKit, gives no medical advice, is a parent's own diary, and keeps entries only in the person's own iCloud, shared with people they invite; keep the app described as a parenting log, not a health record. Putting medicine and measurements in CloudKit's encrypted fields is a change to sync and is not proposed without Tom's say.

**The not-medical-advice line on Insights (20 December 2026).** The launch checklist asks for it where the numbers are. Growth already had one ("The numbers you entered. For what they mean, ask your GP or child health nurse."). Insights now ends with: "These are counts of what was logged. The app doesn't give medical advice. For what they mean for your child, ask your GP or child health nurse." Tom has not read this wording yet.

**Tip jar and icons at night and the largest text (20 December 2026).** Night reads well. At the largest text a tip's name broke mid-phrase beside its price ("A / coffee"), so at accessibility sizes the price now sits under the name. The icons page and Settings row were fine. VoiceOver not checked.

**Swift 6, step 2 (20 December 2026).** Tom: "Swift 6 step 2 is also fine". `project.yml` now sets `SWIFT_VERSION` to "6.0" and drops the two step-1 lines, so every data-race check is an error. Nothing needed changing: the Local build with its tests, and the iCloud Release build with the widgets and the Watch app (built for the simulator, unsigned), both compiled with no errors. All 214 tests pass. In the simulator, with the sample family: started and cancelled a sleep, saved a nappy from the plus, opened every tab and a present; no crash. Swift 6 also checks while the app runs, and stops it if code meant for the main thread is called from elsewhere. The parts that only run on a phone with iCloud were not exercised: CloudKit sync and sharing, the Watch link, Live Activities, notifications, Siri. Those are where such a stop would show, so this wants a try on a phone before testers get it.

**A check through the stickers and the whole app (22 December 2026).** Tom: "Do a solid check through", then "check through the whole app, the flows, iOS standards, our scenes etc." Stickers: a milestone's sticker and finish now go by whole words of its title (`MomentKind`), so a "babysitter" no longer gets the sitting-up sticker; the back of a lopsided sticker is mirrored to match its front; pictures sit in the middle of their shape; the reused icons take the bolder drawing and stay wattle whatever the icon colour in Settings; the shimmer on the large sticker leaves the picture alone; and the stickers for 5, 10, 25 and 50 cards have a foil each. A first swim is glitter, like a first bath. App: Edit on a running breastfeed in History opens its timers and no longer ends it; someone who can only look may ask Siri for the last feed; the fact tiles and Looking after chips on Today are read out as buttons; the day button in a log sheet takes a full 44 points; the passport's cover keeps its colour after dark, where it had been paler than by day; turning the weather off clears the kept latitude; both Watch targets carry the privacy manifest.

**Backups and rules stay with their own family (22 December 2026).** Tom: "Fix both". A backup now says which family it is of (`familyID`), and its page names the children in it. A family someone has joined is never made to match a backup of a different one. In one's own family it is asked about first, since "Delete everything" and starting again makes a new family. A backup from before today does not say whose it is, so it is asked about too, and so is "Bring back what's missing" from either. Going back stops if the copy of how things are now can't be saved. Sharing medicine rules reads only the real family's own (`MedicineRules.familysOwn`), so a rule made up in the sample family stays there. Checked with "-debugBackup mine", "another" or "old".

**Medicine checks, three gaps closed (22 December 2026).** Tom: "Yes, fix them". The most in 24 hours is now counted over every 24 hours the dose falls in, not only the one before it and the one after (`doseWarning`). "Too soon?" is asked when an edit moves a dose's time or changes its medicine or child, never counting the dose against itself; correcting a note or an amount asks nothing. A phone's medicine rules belong to one family at a time (`MedicineRules.turn`): on joining a family one's own are put aside and never added to theirs, and on leaving they come back while the joined family's go. A medicine's times ("Last at", "Next from", the line on Today and the "Too soon?" question) say their day whenever it is not today: "Last at 22:50 on Saturday" (`DoseTime`; Tom: "Yes, add the day").

**Privacy wording made true (22 December 2026).** The camera and location questions, Settings' Weather page, the privacy policy and the App Review notes said a box photo and the location were never kept. A box photo is kept unless "Keep this photo" is turned off, and the latitude is kept in whole degrees while the weather is on. The wording now says so; what the app does is unchanged. Tom: "Yes, correct it".

**A log sheet asks before it loses anything (22 December 2026).** Tom: "Yes, fix it". Pulling a log sheet down, or Cancel, asks "Close without saving?" when anything has been entered or changed, on a new entry or an edit: amounts, temperature, weight, chips, times, words and the child of an edited entry. It counted only typed words and times on a new entry before, and Cancel never asked. A sheet with nothing changed closes at once (`LogSheet.Filled`, `askBeforeClosing`). The same question, in the same words, is on the pump, milk on hand, medicine box and tin, add a child and reminder sheets (`closeWithoutSaving`). On the box and tin, a photo taken and each row ticked count as changes. A child's own details are a page: once something there is changed, its back button asks the same, and swiping back is off until it is saved.

**The Watch app closed as it opened (22 December 2026).** Tom: "There's an issue with the watch app crashing/closing". The Watch asks the iPhone for the summary as it opens, and the answer comes back on a background thread. Since the move to Swift 6 (20 December) that stopped the app: the handlers in `WatchModel` were taken for main-thread code. They are marked `@Sendable` now, and pass the answer to the main thread as they always did. Reproduced and checked with a linked iPhone and Watch simulator, which do carry messages. The compiled iPhone app and both sets of widgets were searched for the same fault, and none was found.

**The Watch stays on the same page across children (22 December 2026).** Tom: "allow you to swipe back and forth between children, but it should keep the same page you were on for the last child", with a setting for how it was, and the overview swiped too. Swiping across now lands on the page that goes with the one left: the same one, or the one that does its job (a meal for a bottle, the potty for a nappy, Asleep for Start sleep; `Stop.nearest`). Swiping back returns to the page first turned to. The overview behind the chart is swiped across as well, and closing it leaves the child last looked at. As a swipe now turns the overview, an entry there is tapped to remove it, and asks first. "Stay on the same page" at the foot of the overview, on by default, goes back to each child opening on their first page (`Across`). The earlier layout keeps its page too. Also mended: starting a sleep went to Next rather than Asleep, as Start sleep and Asleep were two pages; they are one now (`slot`).

**A build of its own for App Review (22 December 2026).** The "Test builds only" section showed wherever the App Store receipt was a test one, and by developers' reports App Review's copy has one too, so a reviewer would have met a rough storyboard and two trials. Of three ways (a separate review build; take the trials out of Settings; explain it in the notes) the first was suggested, and Tom said "ok, next". `tools/testflight.sh` now makes a build without the section unless given `--testers`, and stops if what it made isn't what was asked for. The iCloud and weather error details for testing go with it. The Sliding bar trial now works only where its switch is, so a tester who moves to the App Store's build isn't left with it.

**The "usual" words on Insights, deeper by day (23 December 2026).** "Within Ollie's usual" and the band's own label wore the chart's colours, which by day measured 2.1 (feeds) to 3.8 to 1 (sleep) on the paper, under the 4.5 wanted for words that size. Tom saw them beside a deeper shade of each and dark brown, and chose "Deeper colours": all are 5.2 or more. The dots, line and band keep the chart's colours, and after dark nothing changes. The label also sits clear of the band when every day is about the same. Not chosen: "-debugUsual ink" (dark brown) and "-debugUsual chart" (as it was).

**Foods (24 December 2026).** A page for each child, opened from their details page under Milestones, showing every food they have eaten on a drawn plate with the day it was first had; the idea came from Tom's video of a menu app. Of two layouts Tom chose "One shelf" over one grouped by week, and asked for plates in the brand's shapes: quatrefoil, soft square, flower, soft hexagon, blossom and pebble, always the same one for the same food. It reads the solids and meals already logged and saves nothing new. What was typed is one food, so "Fish and peas" is one plate with both. A food only ever marked "Not today" is left out. 39 foods are drawn in code, found by whole words, and any other has the app's bowl on its plate. A drawing never shows milk, egg or nuts that were not logged. There is no count, nothing to collect, and no allergy advice beyond who to ask. Tapping a food shows each time it was had, and tapping a time opens that entry. Kept: "-debugFoods weeks" and "-debugPlate round". Foods in the passport: see below.

**Foods in the passport, as stamps (24 December 2026).** Tom asked whether foods should be stickers or stamps there, saw a page of each and chose "Stamps". After the pages of firsts come pages of foods, twelve small one-colour stamps to each in the order first had, in the brand's shapes, before the drawn pages. "First food" stays the large stamp among the firsts. A tap opens that food in a sheet, where its entries can be read but not opened, so no sheet lies on another. A child with no foods has no such page. The stickers for a first food and for 5, 10, 20 and 50 are as they were. Kept: the page of stickers, "-debugFoods stickers". For checking: "-debugStampPage 1".

**Removing a medicine's box, and old rules coming back (25 December 2026).** A removed box's gap and limit stayed in each phone's own copy, and the next sync sent them to the family again. Worse, a rule sent up that way was stamped as new, so an old 4-hour gap replaced a newer 6-hour one and the new box and its photo were deleted. Now: "Remove this box" asks (Tom: "Ask each time") between "Remove the box only" and "Remove the box, gap and limit", naming only what is set. The record is emptied and kept, not deleted, so every phone hears of it. A rule sent up from a phone's own copy is dated 1970, so it loses to any rule somebody set. Where neither of two copies is newer, the more careful is kept, the same on every phone. A newer rule with no box takes on the older one's table and photo, unless that box was removed. The medicine sheet's own gap and limit follow a change made on the box's page; before, saving the dose wrote the old ones back. A phone still on an earlier version stamps its old copies as new until it is updated. Renaming a medicine still leaves the old name's gap and limit in place.

**Both sets of plates (26 December 2026).** The first plates, round with a painted rim (fine lines, scallops in two colours, rings, spots), are back on the Foods shelf beside the brand's shapes: "I don't think we should lose those". About half the foods have each kind, and a food always has the same plate. Foods logged before this may have changed plate once. The passport's stamps keep the brand's shapes. "-debugPlate round" and "-debugPlate shapes" show one kind alone.

**A new food lands on the shelf: a mock-up (26 December 2026).** From the small animations in Tom's menu-app video; Tom chose this one to see first. When the food saved is one the child has not had before, the form falls away inside the same sheet, its plate drops into the first place on the Foods shelf, the others move along by one, and its name comes last, about half a second in all. No second sheet, no count and no praise. With Reduce Motion the shelf fades in with the plate already there. The form also gains a plate at the top that fills in when the food is recognised. Not in the app: `FoodLandingMock`, "-debugFoods landing", with "-debugLanding play" to run by itself. Meant only for a food's first time and never for "Not today"; every other save stays as quick as it is.

**A new food lands on the shelf: in the app (26 December 2026).** Tom said yes to the mock-up. Saving a solids or meal entry for one child, with a food they have not eaten before, now ends on their Foods shelf in the same sheet, with Done to close it (`FoodLanding`). The entry is saved before anything moves, so closing the sheet any way loses nothing. The plate goes where the food belongs: first, or further along if it was logged for an earlier day. The sheet only closes, as before, for a food they have had, one marked "Not today", an edit, no food named, several children at once, or a place past the nine foods shown. With more than nine, a line says where the rest are. Last saved's half a minute for Undo starts again when the shelf closes, since it was running out behind it. The solids and meal form has a plate at the top that fills in once the food is recognised, a moment behind the typing; it is left out at the largest text sizes, where the shelf fades in, as it does with Reduce Motion. The sheet is held at full height as the plate lands, so nothing jumps when the keyboard goes. Saved with the keyboard already down, the short sheet rises smoothly first and the plate leaves once it is up. The mock-up's code is replaced by this. To see it: "-uitest 1 -debugFoods landing" and type a food.

**A food's plate opens into its page (26 December 2026).** Tom: "Yes, build it". Tapping a food on the shelf grows its plate up to the top of its page, and going back, or dragging the page down, shrinks it into its place. It is the system's own zoom, so the back button and swipes work as everywhere else. The system lines up the whole page with whatever it grows from, which showed two plates at once, so each plate on the shelf has clear room round it in the proportions of its page (`PlatePage`, `plateOpens`) and the two stay one on the other. If the plate's size or place on the page changes, `PlatePage` has to say so. With Reduce Motion the page fades. Before iOS 18 it slides in as before (not looked at: there is no iOS 17 simulator here). The passport opens a food in a sheet of its own and is unchanged. `-debugFoods page` has no back button, so going back looks slightly double there and nowhere else.
