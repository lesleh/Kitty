# ADR-001: Pet behaviour as prioritised actions plus layered details

## Status

Accepted. Amended by ADR-002.

## Date

2026-11-30

## Context

Kitty started with one class, `PetModel`, that decided everything the cat did: mood, gaze, blinking, tail swishing, walking, sleeping, hunting and swatting. Each new behaviour added checks to the others. For example, walking checked that no swat was running, and swatting checked that the cat was sitting and awake. The view read the model's internal flags to choose frames.

The next goal is more pets with their own behaviours, such as a dog that chases instead of swatting. Adding one to `PetModel` would have meant editing the cat's code and growing the web of checks.

The behaviours fall into 2 kinds:

- things the pet does with its whole body, one at a time: sitting, being held, reacting to a pat, sleeping, walking, swatting
- small touches on top of sitting: looking at the cursor, blinking, hunting eyes, flicking the tail

## Decision

Model each behaviour as its own type, run by a `Brain`:

- **Actions** (`Action`) are exclusive. Each has a priority and says whether it interrupts. The brain starts the highest-priority action that wants to run if it may take over: it must have a higher priority, and either interrupt or find the running action giving way. Idle gives way to anything. An action that finishes hands over in the same tick.
- **Details** (`Detail`) adjust the running action's pose on every tick, when that action shows sitting details.
- The brain publishes a `Pose` (animation name, frame, eyes, mouth, effects). The view draws only the pose, with the pet's `PetArt`, so it knows nothing about behaviour.
- A `Species` builds the brain from its actions, details and tuning. A `Pet` pairs a species with its art.

## Alternatives considered

### Keep one model class

- Pros: no new types, and everything in one file.
- Cons: every behaviour needs checks against every other, and a second species means editing the first.
- Rejected: the main goal is adding species without touching existing ones.

### A state machine with explicit transitions

- Pros: every allowed change of state is written down.
- Cons: the transitions grow with the square of the number of states. Most rules here are about precedence ("a pat beats everything, a swat never cuts into a walk"), which priorities express directly.
- Rejected: more to write and maintain, for rules that priorities already capture.

### A behaviour tree or utility scoring

- Pros: flexible, and common in games for complex creatures.
- Cons: much more machinery than 6 actions and 4 details need, and harder to read for a small project.
- Rejected: revisit if a pet needs plans with several steps or scored trade-offs.

Note, 2026-11-30: there are now 12 actions (Idle, Held, React, Sleep, WakeUp, Wander, Zoomies, Purr, Swat, Groom, Knead, Pounce) and 6 details (LookAtCursor, Blink, HuntingEyes, TailSwish, EarTwitch, Blep). The counts have grown, but the trigger to revisit still holds.

## Consequences

- A new species is new files: its art, its own actions and details, and a `Species` type. Generic behaviours (Idle, Held, React, Sleep, WakeUp, Wander, Zoomies, LookAtCursor, Blink) are reused.
- Rules between behaviours live in 3 numbers per action (priority, interrupts, gives way), not in checks spread across a class.
- Shared facts (home position, last activity, hop count) live in `PetMemory`, which any behaviour can change. This is simple but loosely controlled. If it grows, it may need narrower access.
- Behaviour tests drive the brain through `PetSim` in fake time, with seeded randomness, and assert on the pose. They survived the change from `PetModel` to the brain unchanged.
- `build.py` writes the cat's art only. A second species needs it to write a second art file.
