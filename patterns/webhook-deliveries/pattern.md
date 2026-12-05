# Webhook deliveries

## When to use

Use this pattern when a multi-tenant Rails application must deliver its own domain events to customer-managed HTTPS endpoints. It provides endpoint management, encrypted signing secrets, immutable event bodies, transactional delivery creation, bounded automatic retries, manual replay, attempt history, and a Nitro Kit operations UI.

Do not use it unchanged for arbitrary HTTP callbacks, internal service-to-service traffic, very high-volume event streams, or payloads containing secrets that should never leave the application. Define a narrow event contract and threat model first.

## Composition checklist

Run the page composition checklist in the installed gem's `docs/patterns/composition.md` (`bundle show nitro_kit`) before calling any adapted route finished: the shell owns the gutter and the `h1`, and endpoint and delivery table rows carry plain View/Inspect actions without row-level destructive triggers. Destructive button treatment appears only in the endpoint `DangerZone`, its confirming Dialog submit, and the dedicated secret-rotation confirmation route. Inspect populated, empty, invalid, failed, retrying, and 390px states.

## Install and adapt

1. Copy the migration and merge its team and user references with the host schema.
2. Include `Team::Webhookable` in the host `Team` model and ensure Active Record Encryption has production keys configured outside source control.
3. Draw `config/routes/webhook_deliveries.rb`, copy the models, controllers, jobs, UI components, views, and stylesheet, and add Webhooks to the application shell.
4. Add `config/recurring/webhooks.yml` to Solid Queue's recurring schedule or run `WebhookDeliveryRepairJob` every minute.
5. Replace `Webhook::Event::TYPES` with the host's explicit public event contract and keep the endpoint form and tests aligned.
6. Adapt `Webhooks::BaseController` if webhook management belongs to a permission other than team owners and administrators.

The example emits project lifecycle events. Publish one inside the same transaction as the domain change:

```ruby
Project.transaction do
  project = Current.team.projects.create!(project_params)
  Webhook::Event.publish!(
    team: Current.team,
    event_type: "project.created",
    idempotency_key: "project:#{project.id}:created",
    data: { project: { id: project.id, name: project.name } }
  )
end
```

`publish!` creates one immutable event and one logical delivery for every enabled, subscribed endpoint. Reusing an idempotency key with equivalent canonical data returns that event; reusing it for different data raises `Webhook::Event::IdempotencyConflict`. Delivery rows are committed with the domain change, and `after_create_commit` queues network work only after the transaction succeeds. Do not perform outbound HTTP in a model callback or controller request.

## Event identity and signing

The persisted JSON body contains a stable event ID, type, occurrence time, and data. Retries and manual replays reuse those exact bytes and send the event ID as `Idempotency-Key` and `X-Webhook-Id`. Receivers should durably deduplicate by event ID before applying side effects.

Each attempt sends:

- `X-Webhook-Timestamp`: the attempt's Unix timestamp.
- `X-Webhook-Signature`: `v1=` plus HMAC-SHA256 of `<timestamp>.<raw request body>`.
- `X-Webhook-Request-Id`: a unique attempt identifier for support correlation.

Verify against the raw request body before parsing JSON, reject stale timestamps, and compare in constant time:

```ruby
timestamp = request.headers.fetch("X-Webhook-Timestamp")
provided = request.headers.fetch("X-Webhook-Signature").delete_prefix("v1=")
expected = OpenSSL::HMAC.hexdigest(
  "SHA256",
  endpoint_secret,
  "#{timestamp}.#{request.raw_post}"
)

head :unauthorized unless
  timestamp.to_i >= 5.minutes.ago.to_i &&
  ActiveSupport::SecurityUtils.secure_compare(provided, expected)
```

The controller reveals a generated `whsec_…` secret through a short-lived, single-use `Webhook::SecretReveal`. The POST stores only a random-token digest and current-secret fingerprint, then redirects to a no-store/no-referrer GET. That GET atomically consumes the token before reading the endpoint's Active Record Encryption-protected secret. Refreshing, replaying, expiring, or using a token after another rotation reveals nothing. Delivery logs and reveal rows never persist plaintext secrets or signature headers. Rotation immediately changes future signatures, including queued deliveries, so customers should coordinate rotation before submitting it. If overlap is required, model explicit current and retiring secrets with an expiry instead of weakening verification.

## Delivery lifecycle

One `Webhook::Delivery` represents one event-endpoint pair. Its persisted states are:

- `pending`: queued or waiting for a scheduled retry.
- `delivering`: claimed by one worker with a unique processing token.
- `succeeded`: a `2xx` response was recorded.
- `failed`: a permanent failure or exhausted attempt budget.

Each claim creates a `Webhook::Attempt` before network I/O. A token prevents a stale worker from completing a claim repaired by another worker. Duplicate jobs see a non-due or in-flight record and do nothing.

Automatic delivery gets at most six attempts with delays of one minute, five minutes, thirty minutes, two hours, and eight hours. Network failures, DNS resolution failures, timeouts, HTTP `408`, `425`, `429`, and `5xx` responses retry. TLS failures, unsafe destinations, redirects, and other `4xx` responses fail without retry because operator action is required. Manual replay is separately rate-limited and bounded to ten attempts. It records the initiating user, reuses the original event identity, and performs one attempt; a failed replay does not silently begin another automatic retry chain.

`WebhookDeliveryRepairJob` requeues due pending records when an enqueue was lost. It also repairs delivery claims older than five minutes. An abandoned automatic claim can continue within the automatic budget; an abandoned manual claim fails visibly and may be replayed by an operator.

A worker can crash after the receiver applies an event but before Rails records the response. Repair therefore provides at-least-once delivery, not exactly-once delivery. The stable event ID and receiver-side deduplication are the authority for safe recovery.

## Network safety

Customer URLs are server-side request-forgery inputs. Form validation requires HTTPS, a hostname, no embedded credentials, and no fragment, but send-time checks are authoritative:

- Resolve DNS for every attempt.
- Reject the destination if any returned address is private, loopback, link-local, documentation, benchmark, multicast, or otherwise reserved.
- Pin one validated address on the socket while retaining the original hostname for TLS certificate verification and SNI.
- Disable environment HTTP proxies, redirects, and Net::HTTP's implicit transport retries.
- Use short connect, read, and write timeouts plus a 20-second wall-clock deadline.
- Send `Accept-Encoding: identity`, reject more than 64 or 32 KB of parsed response headers, and stop reading response bodies after 16 KB.

Rechecking and pinning prevent a hostname from passing validation with a public address and reconnecting to an internal address. Rejecting mixed public/private DNS results fails closed. Keep the forbidden IPv4 and IPv6 ranges current, and add egress firewall policy in production; application checks are defense in depth, not the only network boundary.

## Authorization and audit data

Every endpoint and delivery lookup is scoped through `Current.team`. `Webhooks::BaseController` requires the current membership to match both the current user and team and to satisfy `manager?`. A caller-supplied ID cannot select another team's endpoint, rotate its secret, inspect its payload, replay it, or remove it.

Attempts store the request URL, request ID, trigger, timestamps, selected response headers, bounded response body, status, and normalized error. Response content is untrusted and must remain escaped in HTML. The UI never renders it as HTML. Decide whether event payloads or endpoint responses may contain personal data, then set retention and erasure policy accordingly. Removing an endpoint removes its delivery history in this example.

## Operations

Run webhook work on a dedicated Solid Queue queue with bounded concurrency. Dispatch leases keep the repair sweep from adding the same due job every minute; enqueue failures clear the lease, report through Rails, and leave the durable pending row for recovery. Alert on queue age, stale `delivering` records, exhausted automatic retries, sustained `429` or `5xx` rates, DNS/TLS failures, and repair activity. Log event, delivery, endpoint, and request IDs, but never payloads, secrets, or signature headers by default.

The example caps event bodies at 256 KB and response bodies at 16 KB. Net::HTTP bounds individual header fields; the transport adds aggregate post-parse limits and a total deadline. Put webhook egress behind an infrastructure proxy with pre-parse status-line/header limits when hostile endpoints are in scope. Also cap reverse-proxy request sizes for endpoint-management forms and database retention for old events and attempts. Expired reveal capabilities are pruned automatically; add event and attempt retention only after the product's support and audit requirements are known.

## Tests to keep

- Publishing inside a rolled-back transaction creates no delivery or job.
- Only enabled endpoints subscribed to the event type receive one logical delivery.
- Event bytes and IDs remain stable across retries and replays.
- HMAC signatures verify against the exact raw body and attempt timestamp.
- Cross-team endpoint, delivery, replay, rotation, and removal lookups fail closed.
- Mixed, private, loopback, link-local, IPv4-mapped IPv6, and DNS-rebound destinations are rejected at send time.
- Redirects are not followed; `2xx`, permanent `4xx`, retryable status, timeout, TLS, and malformed URL behavior is explicit.
- Duplicate workers cannot create simultaneous attempts or let stale workers overwrite repaired state.
- Automatic and manual attempt budgets cannot be exceeded.
- Secrets are encrypted at rest, revealed once, omitted from logs, and changed by rotation.
- Payloads and response bodies render escaped; narrow, dark, empty, retrying, failed, and successful screens remain usable.
