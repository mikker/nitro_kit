# Canonical CRUD resource

## When to use

Use this pattern when a team-scoped product noun needs a complete operational path: queryable index, creation, validation, detail, editing, lifecycle history, and reviewed deletion. It is for durable product records, not a settings toggle or a one-off form.

## Composition checklist

Run the page composition checklist in the installed gem's `docs/patterns/composition.md` (`bundle show nitro_kit`) before calling any adapted route finished: one gutter owner (the shell content element, never the index or form), one primary action in the toolbar, and plain View/Edit row actions. Deletion stays in the edit route's `DangerZone`; destructive button treatment appears only there and on its confirming submit, never in index rows. Inspect populated, empty, invalid, and 390px states, with one `h1` at the shell's title scale.

## Composition decisions

- Treat the route as one page. The application shell owns the title, navigation, primary action, and outer gutter.
- Use ordinary GET forms and links with Turbo Drive for a full-page index. Keep filters, sorting, and pagination in the URL and use default caching. Filter refinements may replace history; pagination advances it. Reserve Frames for independently navigable regions.
- Render pagination with `NitroKit::Pagination`, even when adapting the query or paginator. Keep its shared navigation and accessibility behavior instead of rebuilding Previous/Next with standalone buttons.
- Use one form component for new, edit, and validation. Associate the shell toolbar's primary submit with that form instead of rendering a duplicate body action.
- Model lifecycle changes as noun records when actor, timestamp, history, or authorization matters.
- Put reviewed deletion on edit, where the user has already chosen to change the record.
- Keep all columns and row actions intact at every width. Table owns a horizontal scroll wrapper; do not hide columns or stack buttons to fit the phone viewport.

## Tradeoffs

The exemplar is deliberately opinionated about shell ownership and lifecycle structure. A small resource may not need filtering, events, or archival; remove whole capabilities instead of leaving dormant branches. Pagy is included because pagination behavior belongs to the URL contract, but another paginator is fine if it preserves that contract.

## Adaptation

Rename Project across models, routes, migrations, fixtures, labels, and tests. Map `Current.user`, `Current.team`, authorization, and creator presentation to the host application. Keep the shared form, one primary submit, full-page row destinations, and URL history behavior intact while changing domain fields.

## Verification

- Exercise empty, populated, filtered, sorted, paginated, invalid, active, archived, and deletion-review states.
- Assert 422 form failures and 303 successful mutations through ordinary Rails requests.
- Drive Back and Forward after filter and pagination changes and verify both URL and rendered rows.
- At 390px, verify the toolbar does not collide and the table scrolls horizontally to reveal intact row actions without overflowing the page.
- Run the supplied model, request, and system tests after adapting the host contracts.

## Width and destructive actions

Tables fill the shell canvas. Form pages own a centered Container inside the
shared gutter; never constrain every route through the shell. Simple forms use
a single-column Fieldset with full-width controls, not the split SettingsSection
layout. Use Container lg for resource forms and md for short invitations. Use Nitro Dialog
for destructive confirmations, including member removal and invitation
revocation. Keep a real Rails form inside the dialog and a clear Cancel or
Keep action. Do not replace these with native browser confirmation.

Keep an explicit Cancel button beside the destructive submit in a right-aligned
Flex row. `dialog.close_button` only configures the corner X.
