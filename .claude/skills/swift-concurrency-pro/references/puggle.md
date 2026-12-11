# Puggle's exceptions

This file is Puggle's own, not part of Swift Concurrency Pro. Where it disagrees with the other reference files, this file wins.
The rest of this folder is Swift Concurrency Pro 1.0 by Paul Hudson (MIT), copied from
github.com/twostraws/Swift-Concurrency-Agent-Skill at commit bee3f69b on 7 December 2026, with one line added to SKILL.md pointing here.

## The project as it is

- Puggle is built with the Swift 6.4 compiler in Swift 5 language mode (`SWIFT_VERSION` in `app/project.yml`), targeting iOS 17 and watchOS 11. Check that setting before relying on anything below: a move to Swift 6 mode is planned, and this section is out of date once it lands.
- While the project is in Swift 5 mode:
  - Do not flag code only for lacking Swift 6 isolation or `Sendable` annotations.
  - Skip `diagnostics.md`; its errors do not appear in this mode.
  - Do not assume default main-actor isolation or the caller-actor behaviour of `nonisolated async` described in `new-features.md`. Neither is switched on.
- Whatever the language mode, the deployment target rules out some API. `Mutex` needs iOS 18; use `OSAllocatedUnfairLock`. `Task.immediate` and task names need iOS 26. Do not suggest them without an `#available` branch.

## Rules to report but not sweep

- Existing `DispatchQueue`, `ObservableObject` and Combine code is not a finding by itself. Report it only where there is a real bug: a race, a lost update, a callback that can fire twice or never.
- Do not convert a serial queue to an actor mechanically, whatever `interop.md` says about a direct mapping. A queue runs each block to the end; an actor lets other work in at every `await`. In the sync engine that difference can lose a change. Propose it, with the reentrancy points named, and ask.

## Parts to disregard

- `testing.md` on `.serialized`: its claim that the trait affects only parameterised tests looks wrong. Check Apple's Swift Testing documentation before relying on it either way.
- Treat the cancellation "fixes" in `cancellation.md` as sketches. Confirm that a fix actually stops the work before proposing it.

These two were flagged on reading and have not been checked against Apple's documentation.

## Safety comes first

Sync, medicine times, doses, and which child an entry belongs to: a concurrency change that touches any of these is never made as a tidy-up. Raise it, say what could go wrong, and ask.
