# VenueMate Mobile Impact Program

## Summary
This roadmap applies only to the `venuemate_mobile` repository. The app remains a client-facing Flutter experience, and all implementation work lands on `dev` phase-by-phase before a final release PR from `dev` to `main`.

## Delivery Workflow
1. Start each phase from the latest `dev`.
2. Create one feature branch per phase.
3. Implement the phase completely.
4. Verify with `flutter analyze` and targeted manual smoke checks.
5. Push the feature branch.
6. Open a PR into `dev`.
7. Merge the PR before starting the next phase.
8. After all phases are merged into `dev`, create one final release PR from `dev` to `main`.

## Branch and PR Rules
- Merge target during implementation: `dev`
- Final release target: `main`
- One PR per phase
- No new automated tests unless explicitly requested later
- Re-sync with `dev` before opening each PR if needed

## Verification Defaults
- `flutter analyze`
- Targeted build or run checks if the environment supports them
- Manual smoke testing for the touched flows

## Phase 0: Planning Document
- Branch: `feature/mobile-impact-roadmap-doc`
- PR title: `docs: add mobile impact roadmap`
- Goal: Add the roadmap document to the mobile repo so the program is versioned with the implementation history.
- Verification:
  - Confirm the document exists in `docs/`
  - Confirm branch and PR naming matches the program

## Phase 1: Mobile Stability and Foundation
- Branch: `feature/mobile-foundation-stability`
- PR title: `fix: stabilize flutter mobile foundation`
- Goals:
  - Resolve compile and analyzer blockers from `analysis_report.txt`
  - Standardize `flutter_platform_widgets` usage against current APIs
  - Clean up Riverpod and model generation issues
  - Remove hardcoded Supabase bootstrap secrets in favor of config loading
  - Ensure auth, app startup, and routing are stable
- Verification:
  - App launches cleanly
  - Core navigation works
  - Theme switching still works
  - `flutter analyze` is usable as a release gate

## Phase 2: Complete the Booking Flow
- Branch: `feature/mobile-booking-flow-complete`
- PR title: `feat: complete mobile booking intake and pricing flow`
- Goals:
  - Replace placeholder booking submission values with real inputs
  - Expand Step 1 to collect customer name, phone, event type, guest count, and notes
  - Add availability-aware validation before submission
  - Add a clear review-time price breakdown
  - Support extra services if the current data model exposes them cleanly
- Verification:
  - Full booking creation uses real customer data
  - Invalid slot or capacity combinations are blocked
  - Review clearly explains total, deposit, and remaining balance

## Phase 3: Booking Lifecycle, Payments, and Notifications
- Branch: `feature/mobile-booking-lifecycle`
- PR title: `feat: add booking timeline payment tracking and notifications`
- Goals:
  - Add a booking detail screen from `My Reservations`
  - Show booking timeline and status progression
  - Improve payment proof flow to use the correct payable amount
  - Show payment history and verification state when available
  - Implement a real notifications screen and wire profile navigation to it
- Verification:
  - Booking details open from reservation cards
  - Payment proof and payment status are understandable
  - Notifications navigation is functional

## Phase 4: Discovery Depth and Decision Support
- Branch: `feature/mobile-discovery-upgrades`
- PR title: `feat: improve venue discovery details and favorites`
- Goals:
  - Add venue or hall detail screens before booking
  - Surface gallery, location, capacity, pricing summary, facilities, and review snippets
  - Expand filters beyond text and city
  - Add persistent favorites or shortlist support for authenticated users
  - Add shortlist review if it fits without fragmenting the UX
- Verification:
  - Discovery supports deeper decision-making before entering the wizard
  - Favorites persist across sessions
  - Filters produce useful narrowing of results

## Phase 5: Smart Matchmaker Differentiator
- Branch: `feature/mobile-smart-matchmaker`
- PR title: `feat: add smart venue matchmaker`
- Goals:
  - Add a recommendation flow based on city, event type, guest count, budget, and preferred date
  - Rank results using explainable project data
  - Show recommendation reasons such as capacity fit, budget fit, rating strength, and likely availability
  - Connect recommended results back into discovery and booking
- Verification:
  - Recommendation flow is demonstrable and deterministic
  - Recommendation reasons are visible and understandable
  - Users can move directly from match results into booking

## Phase 6: Release and Mainline Merge
- Branch: `release/mobile-impact-main`
- PR title: `release: merge mobile impact improvements into main`
- Goals:
  - Re-verify the full program on `dev`
  - Fix only blocking integration issues
  - Open and merge the final PR from `dev` to `main`
- Verification:
  - End-to-end flow can be demoed from discovery through booking tracking
  - `main` receives the complete mobile improvement release
