# Application shell

## When to use

Use this pattern when authenticated product routes share navigation, workspace context, page titles, and route-level actions. Install it before adding resource, team, settings, or operations flows so those screens compose into one stable frame instead of inventing chrome independently.

## Composition checklist

Run the page composition checklist in the installed gem's `docs/patterns/composition.md` (`bundle show nitro_kit`) before calling any adapted route finished: one gutter owner, one primary action with destructive buttons kept off rows, populated/empty/invalid/narrow states, and one title scale. This shell's `application_shell.css` is the gutter owner; when the host already has a layout that pads its main region, keep exactly one of the two.

## Composition decisions

- Keep `NitroKit::AppShell` and `NitroKit::AppNavigation` gem-owned. The application-owned wrapper supplies product identity, destinations, current-route state, workspace context, and account identity.
- Render one navigation tree. Nitro Kit moves that same tree into the modal drawer at narrow widths; do not maintain separate desktop and mobile menus.
- Let the shell toolbar own the route title, compact Back affordance, and route-level actions. Body components should not repeat the heading or primary submit.
- Use the default Button treatment for Back and secondary actions, not ghost buttons or hand-styled links. Keep the Toolbar’s center alignment; do not add vertical margins to align Back with the heading.
- Keep the title and trailing actions on one row when they fit, including on mobile. Let actions wrap below only when space runs out, preserving header padding. Do not clip the title or hide persistent actions to preserve a one-line header.
- Associate toolbar submissions with body forms through the native `form` attribute. This keeps one visible primary action without moving form ownership into the shell.
- Pass a semantic `current` key from the route view. Do not infer navigation state from partial URL matches inside the component.
- Put the only outer content gutter in the shell. Nested flows may manage their internal rhythm, but they should not add another outer gutter.

## Choosing a layout

- `sidebar` is the default: persistent navigation in a left rail, with the page title and actions in the header of the content canvas.
- `topbar` puts workspace selection, destinations, search, and the account avatar in a horizontal navigation bar. The page title and actions sit below it inside the content canvas.

Both layouts show the same page content and use the same navigation tree in a
mobile drawer. Choose based on navigation depth, not toolbar placement.

The sidebar stays expanded by default. Pass `collapsible: true` to
`UI::ApplicationShell` to opt into Nitro Kit's bottom pin toggle and icon rail
with hover/focus peek. This does not change topbar or mobile drawer behavior.

### Inset sidebar treatment

The catalog stylesheet presents the desktop `sidebar` layout as an inset
workspace: the navigation rail sits on a quiet frame while the main region is
a distinct, elevated canvas. Keep that treatment application-owned; layout selection remains the public `AppShell` API. In
`sidebar`, the toolbar supplies the top of the same canvas as the main region;
its seam has no extra gap or duplicated rounded corners.

- Inset the main canvas by the same token spacing on every exposed edge,
  except beside the rail, where native navigation padding provides the gap.
- Give the rail/frame and main canvas visibly different semantic surfaces in
  both light and dark appearances. The canvas should come forward; do not make
  it darker than the rail in dark mode.
- Remove the shell/sidebar divider where the inset gap already communicates
  structure. Keep the main canvas border and restrained shadow for edge
  definition.
- Use one radius on the canvas and leave its interior flat. Do not answer the
  inset surface with Cards around every table or section.
- Keep rail chrome restrained: avoid a second product heading, duplicate page
  actions, and badges that merely repeat dashboard statistics. Badges are for
  actionable counts.
- Apply the inset only above the shell's narrow breakpoint. Mobile returns to
  Nitro Kit's normal edge-to-edge main region and modal navigation drawer.

## Tradeoffs

This wrapper deliberately knows the host product's routes and current request context. That coupling is the point: product navigation is application code, while responsive mechanics remain upgradeable in Nitro Kit. If different account areas need genuinely different destination trees, extract small application-owned navigation components rather than adding conditionals for every controller to one universal shell.

## Adaptation

Rename the product, replace the default projects and teams destinations, and map `Current.team`, `Current.user`, and their display methods to the host application. Keep destination keys stable and pass them from route views. Add badges only for actionable counts. Replace the workspace link with a real switcher when users can belong to multiple teams, and map the account dropdown destinations to the host routes. The identity accepts `account_href`, `settings_href`, and `sign_out_href`; their defaults are `/settings/profile`, `/settings/preferences`, and `/session`. Sign out sends a Turbo DELETE request.

Copy `application_shell.css` after Nitro Kit's stylesheet. Keep its rules scoped to `data-ui="application-shell"`; it owns canvas insets, main scrolling, and the single content gutter.
Navigation owns rail padding; do not add another padded wrapper around it.
Use the same 24px page gutter on desktop and 16px on mobile rather than
stacking shell, container, and page padding.

## Verification

- Exercise sidebar and topbar layouts at wide and narrow widths.
- For sidebar at desktop width, verify equal main insets on every exposed edge,
  a non-zero canvas radius, no divider stranded inside the rail gap, and clear
  rail/canvas surface separation in light and dark appearances.
- For sidebar at 390px, verify the main region is edge-to-edge rather than a
  miniature inset card and the same navigation tree moves into the modal drawer.
- Prove there is one navigation landmark, one current page, one `h1`, and no duplicate shell IDs.
- Open and close mobile navigation with pointer, keyboard, Escape, and backdrop; verify modal blocking and focus restoration.
- Follow a navigation link while the drawer is open and verify Turbo closes it before the next page renders.
- Exercise long destination labels, a long title, no actions, several actions, a Back affordance, and a toolbar-associated form submit.
- Verify the main region scrolls independently on desktop. At 390px, verify the document has no horizontal overflow and a Back affordance, title, and several actions remain fully visible.

Account menus belong in the navigation footer in sidebar layouts,
and in the navigation chrome for a topbar layout. Use a Dropdown with Account,
Settings, and Sign out, not a static identity label or a standalone sign-out
button. Keep the team picker and account trigger full width in the rail.
Align the logotype with navigation item content. Give the sidebar toolbar 24px
padding on all four sides and balance the rail's outer left and right gutters.

Keep rail spacing compact: native navigation padding only, no additional left
shell padding or sidebar/content gap. Use an Avatar in the account trigger,
with the optional identity `avatar_url` and name initials as the fallback.

Render page-action Buttons directly in Toolbar.trailing, which already owns
spacing, alignment, and wrapping. Do not nest a Flex or ButtonGroup for the same job.

The shell content element owns page padding and fills the available canvas.
It has no maximum width. Table pages use that full width; individual form or
reading pages choose a centered `Container(size: :md)` or `Container(size: :lg)`
inside the gutter. Do not copy a Container's width limit onto a plain div and
lose its centering. Navigation destinations
sit directly in the body unless they form named groups. The navigation footer
owns its own layout; search and the account dropdown are direct children.

Pass `logo_url:` to render an application-owned logo image in the navigation
header; omit it to use the product name as text. Keep demo branding assets in
the host application. The topbar navigation spans the shell and aligns with the content canvas’s
outer edges; the sidebar brand sits directly above the workspace picker.
