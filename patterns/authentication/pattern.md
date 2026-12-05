# Authentication and recovery

## When to use

Use this pattern when a Rails 8.1 application owns password authentication and needs one coherent path through sign-in, email verification, and password recovery. It starts with Rails' generated authentication primitives, keeps policy in the host application, and uses `NitroKit::AuthShell` only for the narrow standalone form surface.

## Domain boundary

- Include `User::EmailVerifiable` beside the host's existing `has_secure_password`. Rails owns password-reset token signing, expiry, and invalidation when the password changes; the concern adds an independently purposed verification token bound to the normalized address and verification timestamp.
- Keep `Session` persistence and `Current` integration application-owned. The included controller concern shows a plain user session; adapt `start_new_session_for`, `revoke_sessions_for`, and `default_authenticated_path` rather than selecting a team or membership implicitly.
- Queue `AuthenticationDeliveryJob` for every valid recovery or verification request. The job performs the user lookup so known and unknown addresses receive the same HTTP response and request-time work.
- Do not disclose whether an address exists. Malformed input receives ordinary validation; every well-formed address receives the same sent state.

## Token lifecycle

Password-reset tokens come from Rails 8.1 `has_secure_password`. They expire after 15 minutes and are bound to the password salt, so a successful update invalidates every outstanding reset link. Email-verification tokens expire after two days and are bound to both `email_address` and `email_verified_at`; changing or verifying the address invalidates old links.

Mail links open a confirmation form. `GET` validates and explains; `PATCH` mutates. This avoids consuming credentials when mail scanners follow links. Invalid, expired, wrong-purpose, and already-used links share a neutral unusable state because signed tokens intentionally do not reveal why verification failed. Every failure screen offers a fresh request path.

## Session and return navigation

Remember only same-origin HTML `GET` destinations. Store the path server-side, validate it again with Rails `url_from`, reject authentication-loop destinations, consume it once, and fall back to the host's authenticated root. Never redirect to a `return_to` parameter.

Rotate the Rails session before creating an authenticated session record. Sign the persistent record cookie, mark it `HttpOnly` and `SameSite=Lax`, and use `Secure` over HTTPS. A password reset revokes every persisted session and does not sign the user in automatically.

## Rendering

Each route renders one application-owned Card inside `NitroKit::AuthShell`. Use `NitroKit::FormBuilder`, preserve only the email address after validation, and never render a password value. Keep `email`, `current-password`, and `new-password` autocomplete values accurate. Turbo Drive handles normal submissions and 422 replacements; no authentication-specific JavaScript or Turbo Frame is required.

## Variants

Variants share this pattern's entire core — controllers, models, security rules, token lifecycle, and return navigation. They differ only in the view/layout of the sign-in (other authentication screens follow the same family). Structural differences, such as magic-link sign-in instead of password, are separate patterns, not variants.

Choose a variant by product context:

- **centered-card** *(default)* — One calm, focused `Card` centered in `AuthShell`. Use when sign-in is the page's single job and the product wants no distraction: most internal tools, minimal apps, and anything where the form itself must carry the attention.
- **split-screen** — A two-column layout pairing the sign-in `Card` with a large brand/image/benefit panel on the other side. Use for consumer-facing or marketing-adjacent products where sign-in doubles as an on-brand moment: a product screenshot, a photo, or a benefit headline.
- **minimal** — Chrome stripped to the bare form plus an unadorned brand mark; no panel, minimal copy. Use where quiet confidence fits — high-trust contexts, logged-out pages that should feel effortless, or designs that avoid visual furniture entirely.

Keep `autocomplete` values, error handling, and non-disclosure behavior identical across every variant; only the surrounding layout changes.

## Adaptation

Mount `config/routes/authentication.rb` from the host route set, include `User::EmailVerifiable`, and merge the migration with the host user/session schema. Replace product copy and mailer sender. Override the session hooks for tenant selection and destination policy. Add token parameters to `config.filter_parameters`; the exemplar filter list is included in the route fragment comments.

## Verification

- Compare wrong-password and unknown-address responses; they must use identical status, copy, and field treatment.
- Prove known and unknown recovery requests enqueue the same job and render the same sent response.
- Exercise valid, expired, tampered, wrong-purpose, and reused links without mutating on `GET`.
- Verify password mismatch returns 422, a valid update revokes sessions, and the old token no longer resolves.
- Verify email change invalidates a verification token and successful verification does not create a session.
- Test local, external, protocol-relative, malformed, repeated, and authentication-loop return destinations.
- Browser-test keyboard use, Turbo validation, mail-to-reset and mail-to-verify paths, 390px layout, both appearances, and password-value absence.
