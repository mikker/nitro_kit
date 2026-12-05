# Team management

## When to use

Use this pattern when an account can grow from one owner into a shared workspace with invitations and explicit roles. It fits products where people may belong to more than one team and every managed record must remain scoped to the selected team.

## Composition checklist

Run the page composition checklist in the installed gem's `docs/patterns/composition.md` (`bundle show nitro_kit`) before calling any adapted route finished: the shell owns the gutter and the `h1`; member and invitation rows use plain Edit links or default-treatment Dialog triggers. Destructive button treatment appears only in the member edit route's `DangerZone` and on confirming submits inside Dialogs, never in table rows. Inspect populated, empty, invalid, and 390px states.

## Composition decisions

- Represent membership explicitly. A user-team join owns the role; neither User nor Team carries a global role.
- Bootstrap signup through the same Team and Membership records used later. Avoid a second personal-account model.
- Keep pending invitations separate from memberships so acceptance is an explicit transition with its own expiry and recipient checks.
- Protect the last owner in the domain model, not only by hiding a button.
- Scope controllers through the current team before loading memberships or invitations.
- Compose member, invitation, and team settings routes through the host shell with one toolbar and one outer gutter.

## Tradeoffs

The owner/admin/member vocabulary is intentionally small. Products with billing, security, or project-specific permissions should extend authorization around memberships rather than adding booleans to User. Invitation email delivery is included because the acceptance path is part of the workflow, but authentication remains application-owned.

## Adaptation

Map the user email and display-name methods, current request context, sign-in flow, mailer host, and authorization rules. Preserve team scoping, invitation identity, and last-owner protection. Add roles only when they correspond to real capabilities.

## Verification

- Prove that every membership and invitation query is scoped to the current team.
- Exercise signup bootstrap, invitation creation, expiry/revocation, acceptance, role changes, removal, and last-owner rejection.
- Verify labels, inline errors, semantic tables, and destructive action names.
- Test a user with multiple teams so implicit first-team assumptions cannot pass unnoticed.
- Run the supplied model tests and add host request/system coverage for its authentication boundary.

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
