# Rive review: where it would improve Puggle's animation

Written 29 November 2026. It replaces the Rive parts of `docs/animation-plan.md`, which still says nothing is built.

## The short answer

Rive would make Puggle herself move better in three ways the code cannot match: parts that bend, faces that change shape smoothly, and movement drawn by hand on a timeline. It would not help the Watch, widgets or Live Activities, and a full swap would put at risk things the code rig already does well (night colours, outfits, the hand-drawn look). So the review recommends a trial on Puggle alone, not a swap.

## How Puggle moves today

- **Every character is a rig written in Swift.** There are 25 rig files (`app/Puggle/Resources/Rigs`), read by `app/Puggle/Design/Rig.swift`. Puggle has 104 parts and 16 moves; nine cast members and the hatchling have their own.
- **Poses are stepped.** A move is a list of poses, each held until the next. Springs on each part smooth the jump. There are no drawn in-betweens.
- **Faces switch.** Eyes, brows and cheeks swap whole parts; nothing blends.
- **Parts only turn, slide and scale.** Nothing bends. Elbows were made by cutting each arm in two.
- **A lot of behaviour is already built in code:** breathing, blinking, head tilts, feelings, eyes following a finger and the tea lamp, being carried, walking on pull-down, story time, friends that look at each other.
- **Rive is half wired in.** `PuggleView.swift` has a Rive path behind `#if canImport(RiveRuntime)`, and `design/rive/README.md` describes the file it expects. No Rive file was ever made and the package is not in the app.

## What Rive offers now

Checked on 29 November 2026 against Rive's own documentation and its iOS project on GitHub.

- **Agents can now build Rive files.** Rive released a command-line tool and a plain-text format (RML) in September 2026; both left preview in November. A text project compiles to a Rive file, and it can render frames without the editor. `docs/animation-plan.md` says "Claude cannot make Rive files"; that is no longer true.
- **Character features:** bones, meshes (bending), constraints, state machines with blending, and touch listeners (a part can follow a finger).
- **Colours can be set from the app** while it runs, but each recolourable fill and line has to be connected by hand in the file.
- **iPhone only.** It runs on iOS 14 and later. It does not run on Apple Watch. Rive's documentation says nothing about widgets or Live Activities, and those cannot run a moving view of this kind.
- **Price:** $9 a month for one seat removes the Rive splash screen from exported files. The part that ships in the app is free (MIT licence) and adds roughly 1.7 MB to the download.
- **Reduce Motion and VoiceOver are not automatic.** The app passes a setting in and the file has to be built with a calm version.

## Where Rive would improve things

| What | Today | With Rive |
|---|---|---|
| Bending (bill, tail, arms, ears) | Not possible; parts are rigid | Meshes and bones bend them |
| Movement between poses | Stepped poses, smoothed by springs | Drawn curves with easing, anticipation and overlap |
| Face changes | Whole parts swap at once | Shapes blend from one to the next |
| Which move plays | Timed waits inside tasks; moves picked by name | A state graph with blends between states |
| One-off films (milestone "Hooray", the hatchling, the splash) | A still picture with stars; one stepped move | Self-contained files, easy to make rich |
| Scene friends (crab, bird, snail) | Drawn in code, marked as placeholders | Small rigged loops |

## Where it would not help, or would cost something

- **Watch, widgets, Live Activity:** no gain. They use still pictures today and would keep them.
- **Night colours, outfits and looks:** the code shifts each colour for moonlight, adds a lamp glow, changes outfits daily, and has 13 sunglasses, a rain look, two line styles and the hand-drawn look. In Rive each of these has to be rebuilt by hand or dropped.
- **Behaviour already built** (carrying, finger follow, lamp follow, pull-down walk) would be rebuilt against Rive's inputs.
- **Eleven characters,** not one.
- **Speed is unknown.** One open report measured Rive's newer iPhone code at 18% to 40% of a processor core for a single view, and another reports a pause of seconds the first time a view appears. Neither is confirmed by Rive. The code rig's own cost has not been measured.
- **No evidence yet that an agent can build a good bending rig.** I found no published example. The trial would be the test.

## Three things that need no Rive

These would improve movement now, in the code rig:

1. **Ease between poses** instead of holding each one, keeping the springs for follow-through.
2. **Keep outlines the same weight** when a part squashes or stretches. They thicken today.
3. **Cap the rig's drawing rate.** It redraws at the screen's full rate, up to 120 times a second.

## Recommendation

1. **Run a trial on Puggle alone.** Convert her rig file to Rive's text format with a script, so the rig stays the one source. Add what code cannot do: a bending tail, bill and arms, and a blended face. Give her the idle and one move (greet), and show her beside the code version behind a test switch.
2. **Judge it on four things:** does she look better side by side; processor cost against the code rig on a real phone; the pause on first showing; whether night colours and one outfit survive.
3. **If it passes,** move Puggle first, then the one-off films, then the cast. **If it fails,** keep the code rig and do the three code improvements above.

The trial needs two things from Tom: a yes to download Rive's command-line tool and add Rive's package to the app, and later the $9 plan before any Rive file ships to testers.

## Not verified

- Whether an agent-built bending rig is good enough (no published example).
- Rive's real cost on iPhone for several characters at once.
- Whether colour gradients can be recoloured from the app.
- Rive's own word on widgets and CarPlay; its documentation is silent.
