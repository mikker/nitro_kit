# Changelog

## 2.0.0

First stable release of Nitro Kit 2: a gem-owned Phlex UI system for Rails with
plain versioned CSS, typed component contracts, native HTML interactions, and
10 bundled Rails workflow patterns.

### Added

- Async relation `Combobox` (`src:`, `selected:`, `multiple:`) and pass-through
  support on `NitroKit::FormBuilder#field(as: :combobox)`.
- Named theme support via `data-nk-scheme`.
- All 10 Rails workflow patterns bundled directly in the gem under `patterns/`
  (application shell, authentication, onboarding, account settings, team
  management, CRUD resource, subscription billing, file uploads, webhook
  deliveries, and Nitro Kit 1 upgrade).
- Interactive theme Customizer with 11-step OKLCH brand colour ramps in the
  gallery (`/gallery/customize`) and at `nitrokit.dev/customize`.
- Page composition checklist for coding agents across docs and gallery guides.

### Changed

- Relicensed Nitro Kit under the MIT License.
- `nitro_kit:doctor` now distinguishes failed, unverified, and optional checks
  and verifies that Nitro Kit's `nk--*` Stimulus controllers are actually
  registered.
- `nitro_kit:install` now honors `--pretend`.
- Removed Nitro Kit Pro and MCP references across docs, skills, and gallery.

### Fixed

- Resolved layout and truncation edge cases in `AppShell`, `ControlGroup`,
  `EmptyState`, `Pagination`, and `Button` under narrow viewports and long
  content.
- Demoted the row-level Remove trigger in the `file-uploads` pattern to the
  default button treatment.
- Balanced `AppNavigation` gutters with classic scrollbars.

## 2.0.0.beta.3

### Added

- Ship `app/assets/tailwind/nitro_kit/engine.css` for `tailwindcss-rails`
  engine support, so a Tailwind CSS v4 application can `@import
"../builds/tailwind/nitro_kit"` and load Nitro Kit through its single
  compiled `tailwind` stylesheet. The engine keeps that entry out of the asset
  pipeline, and `nitro_kit:doctor` and the installer expect only `tailwind`
  when the import is present.

### Changed

- Fold the Tailwind CSS v4 adapter into `nitro_kit.css`. The distribution
  stylesheet now opens with the global cascade-layer order and carries the
  Tailwind theme aliases from `src/stylesheets/nitro_kit/tailwind.css`, so a
  Tailwind application links `nitro_kit` then `tailwind` and nothing else.

### Fixed

- Replace the invalid `::file-selector-button:disabled` reset selector with
  `:disabled::file-selector-button`, which Lightning CSS otherwise warns about
  when the stylesheet goes through a Tailwind build.

### Removed

- The separate `nitro_kit-tailwind-v4.css` asset. Remove it from the layout's
  `stylesheet_link_tag`; `nitro_kit:doctor` flags a leftover link.

### Upgrade notes

- Pin `2.0.0.beta.3` explicitly. Beta releases may still change APIs; review
  release notes before updating.
- Delete `"nitro_kit-tailwind-v4"` from every `stylesheet_link_tag`. The
  `nitro_kit` stylesheet now provides the cascade-layer order and Tailwind
  theme aliases itself, and must load before the compiled `tailwind`
  stylesheet. Run `nitro_kit:doctor` to confirm the layout.
- A `tailwindcss-rails` application can optionally collapse to one stylesheet:
  add `@import "../builds/tailwind/nitro_kit";` above `@import "tailwindcss";`
  in `app/assets/tailwind/application.css` and link only `tailwind`.

## 2.0.0.beta.2

### Added

- Redesign Card with `header`, `description`, and `actions` slots so call sites
  stop hand-rolling headers and footers. `actions` inside a `header` trail the
  title and description; inside a `footer` they push to the end.
- Add Card `size: :sm | :md | :lg` density and `variant: :default | :muted |
:outline` surfaces, emitted as owned `data-size` and `data-variant`
  attributes. Sizes coordinate padding, part gaps, corners, and title size.
- Add explicit `nitro_kit:eject COMPONENT` source-level customization, with
  isolated Ruby/CSS/Stimulus dependencies, version provenance, and safe whole-snapshot
  skip behavior unless `--force` is requested.
- Desktop AppShell sidebar rail with hover/focus overlay peek and an accessible
  pin toggle, enabled with `collapsible: true`. The default sidebar stays
  expanded without a toggle or peek behavior; `sidebar: :collapsed` starts an
  opted-in sidebar unpinned.
  Mobile keeps its native drawer, and reduced motion disables rail animation.
- Align rail selection backgrounds and pin controls, keep peek surfaces opaque,
  and isolate nested shells. `brand(icon:)` keeps a brand mark on the rail
  without cropping the full logotype.
- Unpinning with a pointer collapses the sidebar immediately; hover peek
  resumes after the pointer first leaves the sidebar.
- Synchronize sidebar panel, reserved content track, and selection-highlight
  transitions so pinning and unpinning do not snap ahead of the animation.
  Keep the pin control outside hover/focus peek so direct expansion starts
  the panel and content transitions together.
- Preserve client sidebar pin state and its accessible toggle state across
  Turbo morph refreshes without persisting it across page loads.

### Changed

- Card titles scale with the card's own size instead of the shared
  `--nk-title-surface-size` role, which now covers dialogs, sheets, empty
  states, and fieldsets.
- Give card sections set apart by a divider at the top or bottom edge even
  spacing, fixing the uneven medium footer padding. Tables inside `full`
  regions align with the card gutter, and a trailing footer stays on the
  bottom edge of a card stretched by a Grid row.
- Align StatGrid, DangerZone, and EmptyState panels with the card's padding
  and corners.
- Stop FieldGroup spacing from counting hidden inputs as neighbours.
- Replace ghost menu triggers inside gallery cards with the default button
  treatment and rebuild the card gallery around header, body, and footer
  recipes.

### Upgrade notes

- Pin `2.0.0.beta.2` explicitly. Beta releases may still change APIs; review
  release notes before updating.
- Cards no longer read `--nk-title-surface-size`; a theme that tuned card
  headings through that token should pick a card `size:` instead.
- Review application-owned card headers and footers built from raw `Flex`
  rows and move them onto `header`, `description`, and `actions`. Existing
  copied or ejected source is not updated automatically by this gem release.

## 2.0.0.beta.1

### Changed

- Promote Nitro Kit 2 to beta after application evals and real-project review.
- Update installation examples and public contracts to pin the beta release.
- No component runtime or API changes from 2.0.0.alpha.6.

### Upgrade notes

- Pin `2.0.0.beta.1` explicitly. Beta releases may still change APIs; review
  release notes before updating. Nitro Kit 1 applications require migration.

## 2.0.0.alpha.6

### Changed

- Simplify application shells and responsive resource layouts, with clearer
  guidance on page widths and application-owned spacing.
- Default full-page search, filtering, and pagination to Turbo Drive with
  normal history and caching behavior.
- Improve dialog composition: reset inherited text alignment, keep the close
  control clear of content, and document explicit Cancel actions.
- Improve upload and mobile gallery examples and resource form compositions.

### Upgrade notes

- Use the documented dialog header/body/footer composition and add a visible
  Cancel action when a confirmation needs one; the corner close control is
  separate.
- Review application-owned pages for unnecessary width limits. Existing
  copied source is not updated automatically by this gem release.

## 2.0.0.alpha.5

### Added

- Add a copyable product bootstrap prompt that tells coding agents to install
  Nitro Kit before planning an application and to discover optional product
  patterns when catalog tools are available.

### Changed

- Teach the installed agent guidance and bundled Codex plugin to search an
  available Nitro Kit catalog by product workflow without making catalog access
  a requirement, and clarify that Nitro Kit Doctor checks integration health
  rather than product completeness.

## 2.0.0.alpha.4

### Added

- Add `label_visible: false` to `AppearancePicker`'s segmented presentation:
  the legend hides visually while the fieldset keeps its accessible name,
  and the segmented row now fills its container like every other control,
  with the segments sharing the width equally.
- Add collapsible `AppNavigation` sections: `section(label:, collapsible:
true, expanded:)` renders native `details` and `summary` with an owned
  chevron, so groups disclose without JavaScript and open state stays on
  the native `open` attribute. Collapsible sections require a label.
- Assert the stylesheet conventions as tests. Spacing steps, geometry
  through tokens, the type and shadow scales, themeable opacity, guarded
  motion and hover, the four z-index tiers, and the destructive spellings
  are now nine architecture tests with no allowlist, so a new violation
  fails instead of accumulating. The conventions themselves are documented
  in the style guide: the spacing step set, the z-index tiers, the
  color-mix percentage vocabulary, and the single deliberate easing curve.
- Add `--nk-icon-size-{xs,sm,md,lg,xl}` and `--nk-avatar-size-{xs,sm,md,lg}`.
  The Icon and Avatar ladders were literals repeated across five files;
  AvatarStack duplicated the entire avatar ladder. Alert's status icon and
  Accordion's chevron now resolve through the icon axis, so an application
  retheming icon sizes moves every owned glyph with them.
- Document the size vocabularies: one contract table of the six size ramps
  and why each stops where it does, so a caller can predict which sizes a
  component accepts without trying them.
- Add `--nk-choice-size-{md,lg}` and derive every checkbox and radio
  dimension from them: box, glyph proportions, description indent, and the
  native input sizes. The two sizes are one rule apart, the large radio dot
  finally scales with its control, and both indicators share one guarded
  transition.
- Add `--nk-control-padding-inline`. Buttons, inputs, selects, and textareas
  share one inline padding instead of two nearby values.
- Add the full color scales as public tokens: `--nk-{family}-{50..950}` for all
  twenty-two families — the five neutrals slate, gray, zinc, neutral, and stone,
  plus seventeen chromatic hues. Every semantic role and badge color samples
  these scales, so swapping the neutral or the accent means re-pointing roles at
  another family rather than inventing values. Scale values are Nitro's own
  harmonized ramps: smooth lightness, chroma, and hue curves fitted through the
  familiar palette, bounded to an imperceptible perceptual distance per value.
  The customization guide documents every step and ships neutral-swap and
  accent recipes.
- Add `--nk-white` and `--nk-black`. The surface, foreground, and overlay
  roles that used raw white and black resolve through them, so warm-paper and
  true-black themes are two overrides.
- Add the public tint palette: `--nk-palette-*` roles for all twenty-two
  badge colors — the five semantic families and the seventeen decorative hues —
  so `Badge`'s colors are themeable like every other part of the system. Each
  resolves to a scale step: the 400 tint with a 700-800 foreground in light and
  the 200 foreground in dark. Semantic families default to the same steps as
  their hue families, so an `info` badge renders exactly like a `blue` badge
  and a `warning` alert is amber in both appearances, until a theme separates
  them.
- Add the title scale: `--nk-title-{page,section,surface,compact}-{size,weight}`.
  Every owned title and legend resolves through one of four roles instead of
  fifteen components choosing among six sizes and two weights. Fieldset
  legends join the other surface titles at bold, and Alert titles match
  Toast titles, which the shared status palette already made visual twins.
- Add `--nk-disabled-opacity` and `--nk-shadow-xs`, and resolve every
  disabled control and Button's raised shadow through them. Disabled state
  was four different opacities; Button drew its shadows by hand.

### Breaking changes

- Settle the destructive vocabulary on two deliberate spellings. Actions and
  Alert say `destructive`: Button and Dropdown items keep their variant,
  and Alert renames its `:error` variant to `:destructive`. Toast items
  keep `:error`, the announcement spelling, and both resolve to the same
  tint family in the shared palette. Badge and AppNavigation rename their
  `danger` semantic color to `destructive`, and the tokens follow:
  `--nk-color-danger*` becomes `--nk-color-destructive*` and
  `--nk-palette-danger*` becomes `--nk-palette-destructive*`. Form and
  field error semantics are unchanged.
- Remove `Alert::VARIANT_PALETTE`. Alert variants resolve through the shared
  semantic palette instead of mapping to hue families.
- Remove `zinc` from `Badge`'s color vocabulary; use `neutral`, which renders
  the same by default and follows an application's neutral theme. A gray badge
  frozen to one gray family had no categorical job the semantic name does not
  do better.
- Change `Badge`'s default color from `:zinc` to `:neutral`. Both render the
  same way; the semantic name is now the default because it follows an
  application's theme.

### Changed

- Quiet the dark-mode borders one step, from `--nk-zinc-700` to
  `--nk-zinc-800`, so dark surfaces read as soft fills instead of outlined
  boxes.
- Render every owned glyph through the Icon component. Accordion, Select,
  Combobox, and AppNavigation drew their chevrons as hand-approximated SVG
  paths; they now render the real Lucide `chevron-down` at the same sizes,
  so one icon set covers the whole library and the glyphs ride the
  `--nk-icon-size-*` axis.
- Default Dropzone to the `minimal` presentation: the drop target is the
  only visible affordance, and the native file input stays focusable,
  named, and operable underneath — file selection and keyboard flows are
  unchanged. `presentation: :input` still shows the native control beside
  the drop target.
- Align the default radius at `--nk-radius-lg` (8px): inputs, selects,
  textareas, the rich text editor, navigation rows, pagination links,
  dropzone, grouped choice frames, and the segmented appearance picker now
  share Button's radius instead of sitting one step smaller. Nested pieces
  are concentric — inner radius is the container's minus its padding — so
  segmented options, dropdown items, combobox options, and command palette
  destinations sit flush inside their containers. Buttons' smaller sizes
  keep their own ramp; badges, tooltips, and chips keep their compact radii.
- Lower the default control height from 40px to 36px:
  `--nk-control-height-md` is now `2.25rem`, so medium buttons, inputs,
  selects, menu rows, and the choice controls' hit areas tighten together.
- Meet the 44px touch target on coarse pointers: Button extends an
  invisible tap area to the large control step, so a touch just outside a
  small or default button still lands on it while the rendered size stays
  put, asserted by a touch-emulation hit test.
- Derive the remaining owned geometry from the token system. Switch is now
  four declared inputs — block heights ride the control ramp, the track is
  the block plus the handle's travel — so density presets finally reach
  switches, and Textarea's minimum height rides `--nk-space`. The
  AppearancePicker control resolves through `--nk-choice-size-md` and the
  Accordion trigger through `--nk-control-height-lg`, the values they
  already rendered. Every dimension was verified pixel-identical.
- Widen the Select chevron gutter from 36px to 40px. The gutter is now
  derived — inline padding, icon, inline padding — so the chevron sits
  symmetrically instead of at an arbitrary offset.
- Tighten extra-small Badge inline padding from 5px to 4px, making the
  badge padding ramp an even 4/6/8.
- Size fixed overlays with `100%` instead of `100vw`. Dropdown menus, the
  combobox listbox, the toast column, and the app shell drawer capped
  themselves against `100vw`, which includes the scrollbar, so classic
  scrollbars pushed them past the visible viewport. Percentages resolve
  against the initial containing block, which excludes it. Tooltip keeps
  `100vw` deliberately and documents why.
- Finish the logical-property pass: the remaining physical `width`,
  `height`, and `min-/max-` declarations now use their logical forms, so
  every component behaves in vertical writing modes.
- Dim Table's sort indicator through the color channel instead of a raw
  `opacity`, and guard the remaining control transitions and the
  DetailsTable hover for reduced motion and touch.
- Dress the AvatarStack overflow chip as one of the heads: the same neutral
  fill as the avatar fallbacks and the same hairline ring, instead of an
  elevated fill with no ring.
- Read data-entry controls at `--nk-text-base` below the md breakpoint and
  `--nk-text-sm` from md up, so a focused control never zooms the viewport
  on small screens; buttons read `--nk-text-sm` at every width. Select and
  Textarea follow the same rule instead of inheriting the page font.
- Even the control height ramp: `--nk-control-height-sm` is the 2rem small
  Button already rendered, and Button consumes the token, so the theme
  customizer's density exports reach small buttons instead of being
  silently ignored.
- Resolve `Badge`, `Alert`, and `Toast::Item` colors from public tokens through
  one shared palette. Badge colors were previously hardcoded in private
  `--_nk-*` variables, which are not a theme API, so badge color was the one
  thing in the library an application could not rebrand.
- Separate `Badge`'s two color axes. Semantic families follow the
  `--nk-palette-{family}` tint roles and move with an application's brand;
  decorative hues follow the `--nk-palette-{hue}` roles and stay the color they
  name. `red` and `danger` previously resolved to identical CSS and are now
  independently themeable.

- Soften the toast shadow from the dialog tier to the floating-element tier,
  matching dropdowns and comboboxes. It carried the strongest shadow in the
  system on a card-radius surface, fitting no rung of the elevation ladder.

### Fixed

- Stop Avatar rings from painting through overlapping stack siblings. The
  ring pseudo-element carries a z-index but the avatar root was not a
  stacking context, so in an AvatarStack every ring floated above every
  neighboring avatar's fill and the stack looked translucent. Avatars are
  now isolated, so each one paints atomically and covers the ring beneath
  it.
- Render an `Alert` and a `Toast::Item` of the same variant identically. Both
  declare the same variant vocabulary but resolved it from different sources, so
  one "success" appeared as two different greens and rethemeing a semantic token
  moved only the toast.
- Raise the orange badge foreground so it clears WCAG AA against its own tint.
  It rendered at 4.31:1 in light appearance. Every semantic family and hue is
  now asserted at 4.5:1 or better in both appearances.

## 2.0.0.alpha.3

### Added

- Add a dated browser verification matrix with full Chrome coverage, focused
  Firefox and macOS Safari lanes, and explicit Android, iOS, and near-floor
  release checks.
- Add `--nk-button-radius` so applications can preserve a button-specific shape without changing inputs and surfaces.
- Add structured JSON output to `nitro_kit:doctor` for migration automation.

### Changed

- Accept Rails-style nested and conditional class values through `desperately_need_a_class:`, normalizing retained external-integration hooks without manual string formatting, while directing migrations to review every use and aim for zero.
- Make migration diagnostics surface usages of application-owned button treatments and provable 2.0 Table/Button runtime contract errors, and require semantic theme translation plus wide and narrow browser comparison.
- Recognize explicit Stimulus controller registration used by JavaScript bundlers.
- Explain the purpose and limits of generated host-integration smoke tests in each generated file.

### Documentation

- Define the rolling evergreen browser-support policy, with Mobile Safari as a
  first-class target and standards-first, feature-detected fallbacks for core
  behavior.
- Classify every interactive component's no-JavaScript baseline as full,
  reduced, or unavailable.
- Document native month and week inputs as progressive enhancement, including
  server-side ISO validation and bounded Select guidance.
- Document Accordion's reduced single-group behavior where named details are
  unavailable instead of adding a compatibility controller.

### Fixed

- Keep Dialog, Sheet, and CommandPalette controls working when Invoker Commands
  are unavailable while preserving the native declarative path and consistent
  focus restoration in Safari.
- Stack AppShell toolbar actions below the title on narrow screens instead of
  clipping child-route titles when a Back affordance and several actions share
  the header.
- Restore Dropdown outside-tap dismissal on affected Mobile Safari Popover
  implementations and keep its reduced placement inside the viewport.
- Provide readable Typeset styling in Firefox versions without CSS `@scope`.
- Keep settled progressive images visible when Turbo restores a cached page.
- Keep arbitrary multi-element Button content aligned inside the label slot.
- Keep the command palette at a stable height while filtering destinations.
- Use a neutral elevated surface instead of the primary accent for tooltips.
- Resolve implicit FormBuilder labels only when rendered, so custom field blocks work under strict i18n.
- Allow generated upgrade smoke tests to coexist with host catch-all routes while still rejecting exact route collisions.

## 2.0.0.alpha.2

This alpha keeps the 2.0 API experimental while incorporating the first full
catalog-pattern and external-agent testing pass.

### Changed

- Add the setup-only installer, project-local agent guidance, diagnostics, and
  initialization prompt used by new and existing Rails applications.
- Align desktop page-header actions with the title edge and improve nested
  table and responsive dropzone composition.
- Exercise desktop pointer capabilities in browser CI with environment-matched
  Chrome tooling.

### Fixed

- Improve warning, destructive, form-error, and dark-mode contrast.
- Preserve native list and fieldset semantics in form errors and grouped
  controls.
- Fix table-cell alignment leakage and cramped upload actions at narrow widths.

## 2.0.0.alpha.1

Nitro Kit 2.0 alpha is a ground-up, intentionally incompatible rebuild around gem-owned Phlex composition. It replaces the generated, helper-driven 1.x architecture with a versioned component system owned by the gem.

### Breaking changes

#### Packaging and API surface

- Replace generated editable component copies with versioned `NitroKit::*` classes loaded from the gem.
- Remove all `nk_*` ERB helpers, generated variant helpers, `from_template`, and template-buffer bridges.
- Remove copied-component generators, schema/variant metadata, and legacy installation paths.
- Add a setup-only generator, project-local Rails/Hotwire/UI skills, integration
  diagnostics, and an agent initialization prompt for Nitro Kit 2.
- Remove Tailwind Merge, consumer Tailwind requirements, old Tailwind assets, and internal component class strings.
- Use Rails `form_with(..., builder: NitroKit::FormBuilder)` instead of `nk_form_with` or `nk_form_for`.
- Remove vendored Floating UI and combobox navigation runtimes and the obsolete Datepicker and Switch controllers.

#### Attribute boundary

- Replace permissive component attributes with explicit options and `html:`, `aria:`, and `data:` boundaries.
- Reject `class` and `style`; add the observable `desperately_need_a_class:` integration escape.
- Reserve a named set of data keys instead of an ad hoc list. `Component::COMPONENT_OWNED_DATA_ATTRIBUTES` is `state`, `disabled`, `required`, `orientation`, `presentation`, `placement`, `layout`, and `field-type`; `Component::RESERVED_DATA_ATTRIBUTES` adds `nk`, `slot`, `variant`, `size`, `nk-escape`, and `enhanced`. Passing any of them through `data:` now raises. `data-controller` and `data-action` remain additive.
- Settle the variant axis: `variant:` and `size:` on a root are the component's identity axes and are emitted only by the base component. A slot may carry its own owned `data-variant` when it has variant identity of its own, as `Toast::Item` and Dropdown items do; caller `data: { variant: }` stays reserved either way.

#### Removed components and options

- Remove `VStack` and `HStack` in favor of one explicit, responsive `Flex` component.
- Remove the Datepicker component entirely. `Input`'s `type: :date` is the only date control, and `Field`/`FormBuilder` reach it through `as: :date`.
- Remove the separate sortable-table component. Sorting lives on `Table` through `Table.new(sort:, direction:)` and `th(sort:, href:, sort_data:)`; `NitroKit::RansackTable` is not a core contract.
- Remove `Combobox::Option` in favor of the shared, validated `NitroKit::Choice` value.
- Remove `Alert`'s second palette axis. `Alert` now has one semantic `variant:` axis of `default info success warning error`, matching `Toast::Item`, with the tint driven by the Alert-owned `VARIANT_PALETTE`. There is no `color:` option; the `color:` palette belongs to `Badge` alone.

#### Renamed and reshaped options

- Rename Button's trailing-icon keyword to `icon_end:`, matching the `button-icon-end` slot. `icon_right:` is gone. `Dropdown#trigger` and `Tooltip#trigger` forward the same `icon:`/`icon_end:` pair.
- Add `icon:` to `Dropdown#item` alongside its owned `data-variant` for `default` and `destructive` items.
- Replace Dialog's ad hoc content declarations with exactly one required `panel(title:, description: nil, nonmodal: false)`. Nitro renders close button, title, description, then application content, so a sticky close control survives long panels. `dismissible: false` renders no close button and declaring one raises.
- Rename `Dropzone`'s visible prompt keyword from `title:` to `label:`, and move its remaining user-facing strings into the `nitro_kit.dropzone.*` locale scope.
- Require `label:` on `AvatarStack` to name the group, add `max:` to bound visible avatars and derive the `+N` indicator, and reject `aria: { label: }` and combining `max:` with an explicit `overflow`.
- Give `AppShell` a `layout:` axis rather than a variant. The root is now `div[data-nk="app-shell"][data-layout]`, and the narrow drawer is a real modal `dialog` so the browser owns focus containment, inertness, and Escape.
- Make `AppNavigation`'s body a real `ul`, with every entry an `li` and items rendering `li > a[data-slot="app-navigation-item-link"]` that carry their own attribute bags. `SettingsLayout` navigation uses the same `nav > ul > li > a` shape.
- Reshape `Toast`. The list is `ol[data-slot="toast-list"]` whose id is the toast id plus `-list`, so a Turbo Stream can append `Toast::Item` directly to `nk-toast-list`. Items carry `role="status"`, or `role="alert"` for the error variant, and every item is `data-turbo-temporary` while the region and list survive. `dismissible: false` items are never auto-dismissed.
- Scope checkable behavior to the one state HTML cannot express. `Checkbox` mounts `nk--checkable` only for `indeterminate: true`; ordinary checked state, `Switch`, and `RadioButton` mount no controller and mirror no `data-state`. A `Checkbox` description now requires a non-blank String `id:`.
- Require `id:`, `name:`, `label:`, and `options:` on `Combobox`, validate the value against the declared options, and accept `label: false` only with `control_aria: { label: }` or `{ labelledby: }`. `Field` gains `as: :combobox`, `as: :rich_text`, and `as: :radio_group`, and rejects `label: false` for radio groups.

### Added

- Add `CommandPalette`, a native-dialog destination search with a declarative link baseline, optional Command-K or Control-K shortcut, local or server-rendered Turbo Frame results, result announcements, and Turbo-safe reset behavior.
- Self-describing, classless `data-nk` roots and component-qualified `data-slot` contracts.
- Static zero-specificity CSS, light and dark theme tokens with a no-JavaScript system fallback, and a separate Tailwind CSS v4 adapter.
- Responsive Flex and Grid layouts with fixed mobile-first breakpoints, closed values, classless data contracts, and no Tailwind runtime; plus the constrained-width Container.
- Sortable `Table` headers with caller-owned URLs, native `aria-sort`, and an optional Ransack gallery recipe.
- Eleven blocks and shells: AuthShell, AppShell, SettingsLayout, Toolbar, PaginationBar, PageHeader, StatGrid, DataSection, SettingsSection, DangerZone, and EmptyState.
- AppNavigation, AppearancePicker, DetailsTable, Dropzone, and ProgressiveImage components, plus the non-visual AppearanceBootstrap runtime.
- Typed Choice values and direct-Phlex Rails FormBuilder integration with Active Model errors, native and direct uploads, and Turbo Frame/Stream examples.
- Direct optional Pagy integration through `Pagination(pagy:)`, with an explicit URL callable for caller-owned destinations.
- Optional Lexxy and Action Text integration through `form.field(..., as: :rich_text)`, preserving editor-native inputs, attachments, options, and behavior inside Nitro's Field contract.
- Gem-owned importmap pins and Stimulus behavior for AppShell, AppearancePicker, Avatar, Button submission feedback, Checkbox (`nk--checkable`), Combobox, CommandPalette, Dialog, Dropdown, Dropzone, ProgressiveImage, Tabs, Toast, and Tooltip. Accordion needs no JavaScript at all.
- `Typeset` for semantic rich content and `RichTextArea` for the host application's rich-text editor output.
- A `nitro_kit.*` locale scope so component copy is translatable; Dropzone additionally hands its runtime strings to `nk--dropzone` as Stimulus values so no user-facing English lives in JavaScript.
- A catalog-driven Phlex gallery covering components, blocks, broad application flows, complete application shells, responsive states, and light, dark, and system appearance.
- A public customization guide and gallery wizard for documented tokens, deterministic CSS exports, and copyable AppShell composition.

### License metadata

- Mark the gem's existing custom NitroKit License as nonstandard and include `LICENSE` in the package. The license terms are unchanged.

## 0.9.0

### Added

- Include assets in the gem package
- Add integration test coverage for core components

### Changed

- Update pagination helper for the latest Pagy API
- Resolve schema builder dependencies transitively

### Fixed

- Apply combobox root class correctly
- Fix rendering NitroKit components inside NitroKit components
- Fix Select prompt handling
- Fix dropdown destructive item helper argument handling
- Handle missing Pagy dependency gracefully

## 0.8.0

### Changed

- Reformat as Rails Omakase rubocop style
- Update Avatar component rendering for improved consistency
- Add formatting tools and minor cleanup improvements

### Fixed

- Fix Select component empty rendering issue
- Add missing `select` method to FormBuilder
- Fix toast controller initialization timing issues
- Add Table wrapper parameter
- Remove default whitespace-nowrap from table cells

## 0.7.0

### Changed

- Migrate from `builder_method` to `from_template` pattern
- Update Input focus styling to use `focus-visible` for better accessibility
- Improve `text_or_block` method with SafeBuffer handling
- Remove I18n dependency from FormBuilder

### Added

- XL size option for Button component
- `radio_button` method to FormBuilder
- `nk_avatar_stack` helper and component
- Pass options to Combobox in `combobox` method
- Support for rendering fields as custom component classes

### Fixed

- Remove duplicate id from field checkbox hidden field
- Fix checkbox field and textarea rendering
- Add spacing between consecutive fieldsets
- Improve dropdown functionality

## 0.6.0

NB: Nitro Kit has been re-licensed to disallow reselling as is. It is still free to use in your projects you just can't sell copies of it.

### Breaking changes

- Update color definitions and add some more. **You'll need to update the color definitions in your CSS file.** See [Getting Started](https://nitrokit.dev/getting_started)

### Changed

- Update `phlex` and `phlex-rails` dependencies
- Increase button[size=sm] size

### Added

- Badge colors!
- Support for `as:` prop in Dialog
- `align:` prop for table cells

## 0.5.2

Start of this document
