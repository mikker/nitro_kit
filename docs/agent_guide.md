# Nitro Kit application guide for coding agents

**Audience:** Coding agents changing a Rails application that uses Nitro Kit.
Humans should start with the [README](../README.md) and
[Rails integration guide](rails_integration.md).

## Resolve the installed version

From the application root, run:

```sh
bundle show nitro_kit
```

Read this guide from that directory. The installed
[component contracts](component_contracts.md) define the public API.

| Task                                               | Read                                                         |
| -------------------------------------------------- | ------------------------------------------------------------ |
| Rails models, routes, CRUD, and tests              | [Rails conventions](rails_conventions.md)                    |
| Any page composition (run on every page)           | [Composition checklist](patterns/composition.md)             |
| Authentication, teams, shell, and settings         | [Application foundation](patterns/application_foundation.md) |
| Inset canvas and shell spacing                     | [Inset workspace](patterns/inset_workspace.md)               |
| Complete product CRUD                              | [CRUD resource](patterns/crud_resource.md)                   |
| Components and composition                         | [Component contracts](component_contracts.md)                |
| Installation, assets, forms, and Rails integration | [Rails integration](rails_integration.md)                    |
| Turbo, Frames, Streams, morphs, or Stimulus        | [Hotwire](hotwire.md)                                        |
| Browser compatibility or fallback behavior         | [Browser support](browser_support.md)                        |
| Theme tokens and application CSS                   | [Customization](customization.md)                            |
| Nitro Kit 1.x upgrade                              | [Migration guide](migration_1_to_2.md)                       |
| Query, sort, filter, or paginate                   | [Queryable collection](patterns/queryable_collection.md)     |
| Create, update, and validation                     | [Resource form](patterns/resource_form.md)                   |
| Delete, revoke, archive, or confirm                | [Destructive action](patterns/destructive_action.md)         |
| Flash messages and notifications                   | [Flash and toast](patterns/flash_and_toast.md)               |
| Edit and cancel inside a page                      | [Inline edit](patterns/inline_edit.md)                       |
| Full application workflow patterns                 | [Application patterns](../patterns/README.md)                |

Before changing a Nitro Kit 1.x application, read the migration guide. Do not
infer 2.x APIs from memory or old application code.

## Bundled application patterns

The installed skills, documentation, component contracts, and source are the
complete required path for using Nitro Kit. Full reference workflows for common
Rails product areas (authentication, application shell, CRUD, account settings,
team management, onboarding, file uploads, subscription billing, webhook
deliveries, and Nitro Kit 1.x upgrades) are bundled directly under
`patterns/` in the installed gem (see [`patterns/README.md`](../patterns/README.md)).

For greenfield planning or broad product work:

1. Check `patterns/README.md` in the installed gem to see which bundled
   workflow patterns apply.
2. Read the relevant `patterns/<name>/pattern.md` guides and reference files
   under `patterns/<name>/files/` before implementation.
3. State what you will use, adapt, or defer — pattern files are
   application-owned reference code to adapt into the host Rails app.

For a focused component or interaction change, consult `patterns/` only when
the task would benefit from a higher-level workflow reference.
`nitro_kit:doctor` validates installation and runtime contracts; it is not a
product-completeness audit.

## Preserve the application's architecture

For a greenfield application, run:

```sh
bin/rails generate phlex:install
```

Use Phlex for the application layout, route views, and reusable UI. In an established
application, preserve its view architecture and introduce Phlex only at the
requested boundary. Do not perform an application-wide migration unless it is
explicitly authorized.

## Stay within the public API

- Include `NitroKit` once in the application's base Phlex component and use
  Kit methods such as `Button(...)` and `Card(...)`.
- Use `NitroKit::Button(...)` when inclusion is inappropriate and `.new` only
  when another API requires a component object.
- Select `NitroKit::FormBuilder` explicitly with Rails `form_with`.
- Put stacked fields and actions in `form.group` or `FieldGroup`.
- Use documented component options, compound methods, native attributes, and
  public `--nk-*` tokens.
- Default to Nitro `Dialog` for destructive confirmations, even short member
  removal or invitation revocation. See the destructive-action pattern.
- Let the shell own gutters and each page choose content width: full width for
  tables, a centered Container for bounded forms or reading content.
- Before finishing any page, run the [composition checklist](patterns/composition.md):
  one gutter owner, one primary action and no row-level destructive buttons,
  populated/empty/invalid/narrow states, one title scale.
- Keep product policy, records, routes, authorization, queries, DOM IDs, and
  server responses in application code.
- Do not copy Nitro source, add `nk_*` helpers, mutate Nitro controllers, or
  pass `class:` or `style:`. Use `desperately_need_a_class:` only for a named
  external integration that requires a class hook.

Follow the canonical [browser support policy](browser_support.md) for
JavaScript and fallback guarantees.

## Adopt Nitro Kit next to an existing design system

When the application already has a design system, split ownership by layer
instead of letting two systems both style the page:

| Layer                | Owner                     | Decisions                                                                                    |
| -------------------- | ------------------------- | -------------------------------------------------------------------------------------------- |
| Theme tokens         | Host design system        | Brand color, neutrals, radius, font family, focus ring, density, mapped onto `--nk-*` tokens |
| Components           | Nitro Kit                 | Control geometry, states, accessibility, and behavior of every Nitro component               |
| Layout and page type | Host layout (or AppShell) | Navigation frame, the content gutter, content widths, and the title scale                    |

- Map the host's semantic tokens onto documented `--nk-*` properties once, in
  application CSS, rather than restyling individual components. See
  [Customization](customization.md).
- Exactly one system owns the gutter and exactly one owns the title scale. If
  the host layout already pads its main region and styles its page `h1`, keep
  that and do not add `AppShell` or a `Toolbar` title on top; if Nitro's
  `AppShell` frames the page, remove the host's outer padding and heading styles
  from those routes.
- Do not mix host buttons and Nitro Buttons in the same action row. Convert the
  row, or leave it host-owned.
- Compare a converted route with an unconverted neighbor at wide and narrow
  widths; title size, gutter, and primary-action color should match.

## Install project-local guidance

From the consuming application, run:

```sh
bin/rails generate nitro_kit:install
```

The installer updates its managed `AGENTS.md` block and local Nitro Kit skills
without copying component source. Re-run it after upgrading the gem.
