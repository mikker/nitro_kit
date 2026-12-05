# Subscription billing with Stripe

## When to use

Use this pattern for a workspace-owned recurring subscription. It is intentionally Stripe-first: Checkout Sessions collect payment, Stripe Billing owns renewals and dunning, and the Customer Portal owns payment-method changes and cancellation. Do not start with a generic provider interface. Keep the Stripe boundary inside `Billing::*` so a real second implementation can introduce the right abstraction later.

Add the current `stripe` gem and pin the API version from `config/initializers/stripe.rb`. Store the restricted API key and webhook signing secret in the host's secret store. Grant only the Customer, Checkout Session, Billing Portal, Event, and Subscription permissions this flow uses. Use separate keys and webhook endpoints per environment. Never expose or log either secret.

## Ownership and prices

The subscription belongs to `Current.team`, not the user who completed Checkout. Include `Team::Billable` in the host `Team` model and keep the existing membership model as the authorization source. The host authentication layer must establish `Current.team` from the signed-in user's selected membership on every request; never accept an unscoped team ID. `Billing::BaseController` fails closed when that context is missing and permits only owners and admins; adapt that policy if only owners may buy or cancel.

Configure the offered Stripe Price IDs in `config/initializers/stripe.rb`. Price IDs are allowlisted server-side; a posted amount, product, or arbitrary Price ID is never trusted. Product names and displayed prices are presentation data and must match the configured recurring Stripe Prices. This exemplar assumes one subscription per team and quantity one. Add seats, usage records, taxes, or multiple subscription items only when the product actually needs them.

## Checkout and results

`Billing::CheckoutsController#create` creates or reuses the team's Stripe Customer, then creates a subscription Checkout Session. One reusable `Billing::Checkout` row per team serializes concurrent requests, rechecks subscription state under the team lock, and supplies a stable Stripe idempotency key. It deliberately omits `payment_method_types` so Stripe can use Dashboard-configured dynamic payment methods. The session carries the team ID in both `client_reference_id` and subscription metadata and redirects through a full-page non-Turbo form.

The Checkout result is a read-only `GET`. It retrieves the session from Stripe and verifies both the team reference and customer before rendering. It never grants access or writes subscription state. A completed Checkout may briefly show “processing” until its verified webhook is applied. Checkout cancellation returns to pricing without creating local state.

## Authoritative synchronization

`Webhooks::StripeEventsController` reads the unmodified request body and verifies `Stripe-Signature` before accepting an event. Relevant event IDs are recorded under a unique database constraint, then processed by `Billing::StripeEventJob`. Duplicate deliveries reuse the same event record and cannot apply twice.

The verified event record stores only routing identifiers, not the customer payload: Customer, Subscription, and Checkout Session IDs. The job retrieves that exact Subscription from Stripe before updating the local snapshot. It requires matching Customer and `team_id` metadata and refuses multiple current subscriptions or multiple subscription items. This avoids trusting browser redirects, remains recoverable after Stripe's Event-retention window, and prevents out-of-order webhook deliveries from switching to an unrelated subscription. Failed jobs retain the error and retry with backoff; `processed_at` is written only after successful reconciliation. Subscribe the endpoint to:

- `checkout.session.completed`
- `customer.subscription.created`
- `customer.subscription.updated`
- `customer.subscription.deleted`
- `invoice.paid`
- `invoice.payment_failed`

Verified events for Customers not owned by this application and one-off invoices without a Subscription are acknowledged without changing billing state. This matters when a Stripe account serves more than one product; use a dedicated endpoint and restricted key even so.

Keep the webhook endpoint outside browser authentication and CSRF checks. Signature verification is its authentication. Optionally allowlist Stripe webhook IPs as defense in depth.

## Entitlements and recovery

The local `Billing::Subscription` is a read model of Stripe state. Gate paid features through `team.billing_entitled?`. Active and trialing subscriptions grant entitlement only for an allowlisted Price and through the synchronized period end plus the explicit three-day delivery grace. `past_due` and `unpaid` show recovery UI and link to the Customer Portal; adapt the grace policy deliberately. `cancel_at_period_end` remains entitled through its paid period. Never infer entitlement from Checkout success, portal return parameters, flash state, or a user-supplied status.

Run `Billing::SubscriptionReconciliationSweepJob` daily from the host scheduler. It queues one bounded reconciliation per Stripe-backed team so a missed webhook cannot leave stale active access indefinitely. Monitor `Billing::StripeEvent.failed` and retry or investigate exhausted events. Webhooks are the fast path; periodic reconciliation is the repair path.

Customer Portal sessions are created only for an authorized team member and the team's stored Customer ID. Stripe handles payment-method changes, invoice history, plan changes, immediate cancellation, and scheduled cancellation according to the portal configuration. The billing screen reflects those changes after webhooks arrive.

## Verification

- Reject unknown plan keys before calling Stripe.
- Persist and reuse one active Checkout attempt per team so concurrent requests share one Stripe idempotency key and Session.
- Reuse one Stripe Customer per team with an idempotent creation key.
- Omit `payment_method_types` from subscription Checkout Sessions.
- Reject Checkout result sessions belonging to another team or Customer.
- Verify signatures against the exact raw request body and reject malformed signatures.
- Record each Stripe event once and retry processing failures without setting `processed_at`.
- Retrieve the exact application-owned subscription, validate Customer and team metadata, refuse entitlement for unrelated Prices, and reject multiple items or concurrent subscriptions.
- Bound entitlement by the synchronized paid-through date and verify periodic reconciliation repairs a missed webhook.
- Keep Checkout results read-only and grant entitlement only from the webhook-synchronized snapshot.
- Cover active, trialing, processing, canceled Checkout, scheduled cancellation, past-due recovery, canceled subscription, and no-plan configuration states.
- Browser-test external redirects with Stripe test mode, Turbo disabled, 390px layouts, keyboard navigation, both appearances, and webhook-driven refresh.
