# 4fit — Get fit or forfeit

## Goal
Native iPhone fitness accountability app, initially for personal use.

## Commitments
- Select weekly exercise days; recurring schedule renews automatically. Changes allowed on Sunday for the upcoming week only.
- Multiple independently staked sessions per day; flexible all-day or fixed time windows.
- Lock stake amounts for the commitment week. Missed commitments incur a simulated penalty initially.
- A session requires manual check-in at an approved location, a configurable minimum verified duration, and checkout at an approved location.
- Track GPS only during active sessions; pause verified time outside the geofence and resume on return. Account for GPS accuracy and avoid double counting. A session starting before midnight belongs to its starting day.
- Fixed-window commitments cannot be satisfied by exercising later outside the window.
- Daily step goal with independent stake, HealthKit integration and configurable reminders.
- Intended reward: 50% recovery after five consecutive successful commitments; exact calculation and edge cases remain undecided.

## Technical direction
SwiftUI, Core Location, HealthKit, Google Maps, Supabase. Keep secrets and personal data out of this public repository. Server-side enforcement and idempotent penalty ledger before real payments. No real payment processing in MVP.

## Open decisions
Sunday cutoff/timezone, rescheduling restrictions, illness exemptions, location accuracy tolerances, offline handling, time-window completion rules, reward calculation, payment provider feasibility.

## Initial milestone
Build native navigation, dashboard, commitment editor, approved locations and simulated stake ledger. Then add verified GPS and HealthKit. Test on physical iPhone before enabling real penalties.
