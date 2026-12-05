# Nitro Kit patterns

Reference Rails application patterns built on Nitro Kit 2. Each directory
contains a `pattern.md` guide, `item.yml` metadata, and application-owned
reference files under `files/` that you adapt into your own Rails app.

| Pattern | Summary |
| --- | --- |
| [Account settings](account-settings/pattern.md) | Manage profile, preferences, password, browser sessions, and reviewed account deletion. |
| [Application shell](application-shell/pattern.md) | Give every authenticated route one responsive frame, one navigation tree, one page title, and one place for primary actions. |
| [Authentication and recovery](authentication/pattern.md) | Sign-in, email verification, password recovery, and safe return navigation for Rails. |
| [Canonical CRUD resource](crud-resource/pattern.md) | Build a team-scoped resource as one calm Rails workflow with URL-owned queries, one shared form, explicit lifecycle records, and reviewed deletion. |
| [Active Storage file uploads](file-uploads/pattern.md) | Accept direct or multipart image uploads, process them asynchronously, and expose authorized lifecycle, retry, removal, and cleanup workflows. |
| [Upgrade a Nitro Kit 1.x application](nitro-kit-1-upgrade/pattern.md) | Migrate behavior-first by inventorying copied Nitro Kit 1 surfaces, preserving unsupported application behavior, and verifying real wide and narrow workflows. |
| [Resumable onboarding](onboarding/pattern.md) | Persist branch-aware workspace setup, resume exact progress, and complete once before entering the application. |
| [Subscription billing with Stripe](subscription-billing/pattern.md) | Sell subscriptions through Stripe Checkout, synchronize state from verified webhooks, and hand self-service to the Customer Portal. |
| [Team management](team-management/pattern.md) | Grow a personal workspace into team membership and invitations while keeping roles explicit, ownership safe, and every query scoped to the current team. |
| [Webhook deliveries](webhook-deliveries/pattern.md) | Team-scoped signed webhook endpoints, attempts, bounded retries, replay, and delivery inspection. |

For lower-level component and Hotwire interaction recipes, see
[`docs/patterns/`](../docs/patterns/).
