# Upgrade Nitro Kit 1.x by product flow

Start with an inventory, not search-and-replace.

## 1. Record the old contract

List helper calls, direct component construction, copied Nitro component and
helper directories, application-owned `controllers/nk`, custom classes passed
to Nitro roots, and every responsive or interactive behavior. Group them by
flow: authentication, shell/navigation, collections, forms, settings,
destructive actions, notifications, and contextual controls.

For each flow record native semantics, routes and methods, submitted names and
values, Turbo boundaries, accessible relationships, focus behavior, empty and
error states, narrow-screen behavior, and density. Capture wide and narrow
screenshots.

## 2. Search by intent

Search the catalog for the product workflow (`mobile transcript navigation`,
`team settings`, `empty filtered collection`) rather than the old component
name. Retrieve the closest complete composition. Read the installed gem's
component contract before adapting it.

Select high-level Nitro Kit 2 components before atoms:

- authentication → `AuthShell`
- application navigation → `AppShell`, `AppNavigation`
- contextual mobile drawer → `Sheet`
- settings → `SettingsLayout`, `SettingsSection`
- collections → `DataSection`, `Table`, `EmptyState`, `PaginationBar`
- destructive mutations → `DangerZone`, `Dialog`, `ButtonTo`
- joined copy/filter controls → `ControlGroup`

## 3. Convert without downgrading

Use Rails `form_with` and `NitroKit::FormBuilder`. Use `Button` links for GET
navigation and `ButtonTo` for mutation forms. Use Tooltip's Button path for
ordinary buttons/links and `as: :custom` to forward its yielded HTML, ARIA,
and data boundaries to an existing focusable ButtonTo or compound trigger.

If Nitro Kit 2 lacks a genuine semantic and behavioral equivalent, preserve
the control as application-owned Rails or HTML and write down the coverage
gap. Never retain copied 1.x source or downgrade a specialized control merely
to make the migration appear complete.

## 4. Verify behavior, not compilation

Run tests, then compare every representative flow at wide and narrow widths,
in light and dark appearance, with keyboard navigation. Exercise dialogs,
sheets, Turbo forms, invalid fields, empty/error states, tooltip focus, and
dense metadata. Request tests cannot detect a removed tooltip, a drawer
replaced by a disclosure, or a lost interactive surface treatment.

Delete copied components/helpers/controllers only after the equivalent flow
passes. Finish with `bin/rails nitro_kit:doctor` and retain the coverage-gap
ledger for future Nitro Kit work.
