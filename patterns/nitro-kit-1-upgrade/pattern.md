# Upgrade a Nitro Kit 1 application

## When to use

Use this pattern for an application that copied Nitro Kit 1 components, helpers, controllers, or third-party frontend dependencies into its own tree. It is a behavior-preserving migration, not a mechanical namespace replacement.

## Composition decisions

- Inventory routes, helpers, copied source, JavaScript, dependencies, and representative product workflows before editing.
- Capture wide and narrow screenshots and write down behavior that must survive.
- Replace copied infrastructure with gem-owned Nitro Kit 2 components through product flows, not file-for-file substitutions.
- Keep controls application-owned when Nitro Kit 2 has no genuine behavioral equivalent.
- Delete obsolete shadows and dependencies only after the replacement workflow passes.
- Use `nitro_kit:doctor` as an inventory and verification boundary, not as proof of visual fidelity.

## Tradeoffs

A direct rewrite is faster than maintaining a compatibility layer, but it requires deliberate review of application-owned behavior. Preserving unsupported controls may leave some local code; that is preferable to disguising lost semantics behind a visually similar component.

## Adaptation

Choose representative authentication, index, form, detail, settings, upload, and overlay workflows from the host application. Map each legacy surface to a Nitro Kit 2 composition or record it as application-owned. Preserve product nouns, authorization, editors, uploads, and external integrations.

## Verification

- Run the migration inventory before and after the work and account for every reported item.
- Exercise representative workflows in both wide and narrow viewports, including keyboard and focus paths.
- Compare query history, Turbo Frame navigation, validation, overlays, and mobile navigation against the baseline.
- Run the full host suite with clean database setup and production-shaped configuration.
- Keep a coverage-gap ledger for every behavior that remains application-owned or unverified.
