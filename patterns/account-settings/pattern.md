# Account settings

## When to use

Use this pattern when a signed-in user needs one coherent place to manage personal profile data, interface preferences, credentials, browser sessions, and account deletion. It composes `UI::ApplicationShell` with `NitroKit::SettingsLayout`; account settings remain application-owned rather than becoming a generic component API.

## Composition checklist

Run the page composition checklist in the installed gem's `docs/patterns/composition.md` (`bundle show nitro_kit`) before calling any adapted route finished: the shell owns the gutter and the `h1`, so `SettingsLayout` and its sections add no outer padding or repeated title. Session revocation rows use default-treatment buttons; destructive button treatment appears only on the account-deletion review. Inspect populated, empty other-sessions, invalid, and 390px states.

## Ownership

The user owns profile and preference values across teams. Workspace settings, memberships, and billing belong elsewhere. The exemplar updates only `name` and `time_zone` on the profile screen; the authenticated address is visible but not editable because changing it must go through the host's verified-address flow.

Include `User::AccountConfigurable` beside the host application's authentication concern. Merge the migration with existing profile columns rather than adding duplicates. Adapt the preference choices to the application's supported locales and appearance implementation. Keep the persisted values useful without JavaScript: the server may emit the selected theme before paint and CSS may also honor `prefers-color-scheme` and `prefers-reduced-motion`.

## Password and sessions

`AccountSettings::PasswordChange` verifies the current password, validates the new password and confirmation, updates through `has_secure_password`, and revokes every other persisted session only after a successful credential change. It never assigns password values back to rendered fields. The current browser remains signed in.

The sessions page scopes every lookup through `Current.user.sessions`. A user may revoke another session or all other sessions, but must use ordinary sign-out for the current one. User-agent parsing is deliberately modest and local; do not add a network geolocation lookup to a settings request. IP addresses are security data, so authorize the page and retain them only as long as the session policy requires.

## Account deletion

Deletion uses a review screen, not an inline destructive button. The user sees the irreversible effects, confirms with the current password, and types `DELETE`. `AccountSettings::AccountClosure` validates without disclosing credential details and destroys the user only after every confirmation succeeds. The controller then clears `Current.session`, the signed session cookie, and the Rails session before redirecting outside the authenticated application.

Override `account_deletion_allowed?` in `Settings::BaseController` for host policy such as sole workspace ownership, legal holds, active subscriptions, or scheduled deletion. Resolve those obligations before showing a working destructive form; never accept a client-provided policy result.

## Rendering

Each destination renders inside one `SettingsLayout` with a stable labelled navigation. Forms use `SettingsSection`, fieldsets, server validation, 422 responses, and 303 redirects. Data pages use `DataSection`; account deletion uses `DangerZone` with a safe escape. Turbo Drive is sufficient. No custom Stimulus controller, Turbo Frame, or full-width submit action is required.

Add the Settings destination to the host application's `UI::ApplicationShell` navigation. Replace the exemplar `projects_path` and `teams_path` destinations if the host shell uses different primary routes.

## Verification

- Reject blank or overlong profile names and unknown time zones without changing persisted values.
- Keep email address out of profile update parameters and route address changes through verification.
- Reject wrong current passwords, short passwords, and mismatched confirmations without revoking sessions.
- On success, retain the current session and revoke every other session.
- Scope session destruction to the current user and refuse current-session revocation through the settings endpoint.
- Require both password and exact deletion phrase; confirm invalid attempts leave the user and sessions intact.
- Apply host deletion policy before mutation and clear cookies and server session after deletion.
- Browser-test Turbo 422 correction, compact actions, keyboard navigation, 390px layout, long user agents, both appearances, and an empty other-sessions state.
