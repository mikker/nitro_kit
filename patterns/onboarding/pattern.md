# Resumable onboarding

## When to use

Use this pattern after authentication when a newly created team needs a short, durable setup flow before entering the application. It supports company and personal branches, saves every accepted step, derives the next step from persisted facts, and hands a completed team to the normal `UI::ApplicationShell`.

Accepted invitees bypass this flow. Their team already has a completed setup, so invitation acceptance creates the membership and redirects directly into the application without creating an onboarding record.

## Data model

Create one `Onboarding` with the new team and owner membership. Existing teams without an onboarding remain finished; this keeps installation additive. Never create onboarding lazily for every team.

Do not persist a current-step counter. The model derives `step` from branch, details completion, invitation decision, and the presence of a unique `Onboarding::Completion` record. This prevents contradictory progress such as a personal setup paused on company invitations.

- Company: branch → details → invitations → review.
- Personal: branch → details → review.
- Finished: completion exists.

Changing branch after details are saved is rejected rather than silently deleting branch-specific answers. Invitation decisions are explicit: `planned` stores normalized, deduplicated addresses; `skipped` stores an empty list. Reloading or signing in again therefore opens the exact same derived step.

## Completion

`Onboarding#finish!` locks the onboarding row, rechecks readiness against current membership, updates the team name, creates only missing pending invitations, and inserts one unique completion record in the same transaction. Each new invitation receives a unique transactional delivery record. A retryable job delivers pending records and marks them complete; replaying completion reschedules anything still pending instead of losing mail after a queue outage.

The unique completion index is the final concurrency boundary. Replayed or concurrent submissions return the same completion and cannot create another team, invitation, or delivery. Completion always redirects to one server-owned application path; it never accepts `return_to`.

## Team integration

The exemplar composes with `team-management`: `Team`, owner `Membership`, `Invitation#email`, and `invited_by`. If the host uses `email_address` and `inviter`, map those names in `create_pending_invitation!`; keep the onboarding transition unchanged.

Validate no more than 20 invitees, reject malformed addresses, the setup owner's address, and existing members. Reuse a pending invitation for the same team and address. Do not send invitation mail before completion.

Include `RequiresFinishedOnboarding` only in the authenticated application base controller. Do not include it in authentication or invitation controllers. A missing onboarding or a completion means the team is ready; an unfinished record redirects to `onboarding_path`.

## Rendering

Onboarding is authenticated but pre-application. Render one application-owned Card inside `NitroKit::AuthShell`, one `h1`, a semantic ordered progress list, and the active form. Use ordinary Turbo Drive, 422 validation responses, and 303 redirects. No client progress state, Turbo Frame, stream, or Stimulus controller is required.

Branch and optional-step choices are submitted values, not links or custom actions. The invitation form uses two submit buttons against the same resource: continue with normalized addresses or explicitly skip. Review uses `DetailsTable`; completion redirects to `projects_path` inside `UI::ApplicationShell` with the normal flash region. “Sign out and finish later” uses the authentication session resource so a guarded application root cannot loop straight back into onboarding.

## Adaptation

Draw the route fragment, include `Team::Onboardable`, and use `Team.start_onboarding_for!` when registration or additional-team creation provisions the owner membership. Override `finished_application_path` in `Onboarding::BaseController` if the host application does not enter through projects. Keep authorization scoped through `Current.team` and derive permission from that team’s membership for `Current.user`.

## Verification

- Exercise company, personal, resumed, explicit-skip, validation, completion, and invited-user bypass paths.
- Leave after every step, start a fresh browser session, and verify the derived step and submitted values remain.
- Reject forward/stale transitions without overwriting persisted answers.
- Submit completion twice and concurrently; assert one completion, stable invitation counts, and one delivery per new invitation.
- Prove existing pending invitations are reused and member/self/malformed addresses fail before completion.
- Verify invited users enter a team with no onboarding record and are not intercepted by the application guard.
- Browser-test Turbo 422 correction, keyboard progress, 390px layout, both appearances, and the final AppShell handoff.
