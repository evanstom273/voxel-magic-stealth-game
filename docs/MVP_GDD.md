# Voxel Magic Stealth — MVP GDD

> Compact first-person voxel stealth assassination puzzle. Hitman-style *feeling* with a magical toolkit — no guns, gadgets, disguises, or modern spy gear.

**Goal:** A tiny, focused proof-of-concept that proves the core fantasy:

> Sneak through a small guarded space, observe patrols, use spells to manipulate guards, create an opening, eliminate one target, and quickly reset/retry.

This is **not** a full Hitman clone.

---

## Core MVP

- Small greybox 3D level
- First-person player movement
- One assassination target
- Two or three guard NPCs maximum
- Basic guard patrols
- Basic vision cones / line-of-sight detection
- Simple guard AI states
- A small spell toolkit
- Mission success/failure logic
- Fast reset/retry loop

Use basic Godot primitives: capsules, cubes, simple meshes, debug cones, labels, placeholder effects.

**Out of scope for first playable:** voxel art, MagicaVoxel imports, animation polish, VFX polish, UI polish, story, inventory, progression, large maps.

**First goal:** ugly but playable.

---

## Gameplay Loop

1. Player enters the level.
2. Player observes guards and target behaviour.
3. Player uses spells to distract, disable, hide, reposition, or create openings.
4. Player isolates or reaches the target.
5. Player eliminates the target.
6. Player escapes or mission completes.
7. Player can instantly reset and try again.

Target run length: **2–5 minutes**.

---

## Player

First-person control. MVP needs:

- Basic WASD movement
- Mouse look
- Jump optional
- Sprint optional
- Crouch optional
- Spell selection
- Spell casting via raycast or targeted position
- Detection/failure handling
- Reset key

---

## NPCs

### Guard

**States:** Idle, Patrol, Suspicious, Investigating, Alerted, Disabled/Paralysed, Dead (later).

**Capabilities:**

- Follow simple patrol routes
- Detect the player with line of sight
- Investigate lure/distraction positions
- React to spell effects
- Trigger mission failure or alerted state

### Target

- Simple idle or patrol route
- A way to be eliminated
- Optional basic reaction to danger
- Mission success when eliminated

---

## MVP Spell Toolkit

Implement gradually; design should support:

### Paralyse

Temporarily freezes an NPC in place. Stop guards, create openings, or hold the target still.

### Disarm

Forces an armed NPC to drop their weapon. MVP: switch guard to "unarmed" state, optionally spawn/drop a placeholder object.

### Lure

Creates sound, magical spark, or illusion at a target position. Nearby guards investigate. **Most important spell for testing stealth behaviour.**

### Concealment

Briefly hides/obscures the player. MVP: reduce or disable detection for a short time with clear debug feedback.

### Blink

Short-range teleport to a valid targeted location within limited range. Must not pass through walls at first.

### Killing Spell

Eliminates the target.

> **Design rule:** The killing spell should finish the plan, not replace the plan.

Requires line of sight, limited range, potentially creates alert consequences later.

### Light / Torch

Simple player light toggle or short-lived light object. Later may reveal hidden areas but risk exposing the player.

---

## Technical Priorities

Build in this order:

1. First-person player controller
2. Basic test level
3. Guard patrol routes
4. Guard vision / detection
5. Mission reset/failure
6. Lure spell
7. Paralyse spell
8. Target elimination
9. Mission success
10. Blink / concealment / other spells
11. Placeholder UI/debug feedback
12. Voxel art and animation later

---

## Development Philosophy

- Keep everything modular and readable
- Use simple Godot scenes and scripts
- Prefer clear systems over clever abstractions
- Do not over-engineer
- Prototype to test whether the core stealth-magic loop is fun
- Use placeholders freely
- Avoid features outside the MVP unless they directly support the stealth loop
