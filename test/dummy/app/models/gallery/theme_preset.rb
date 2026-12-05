# frozen_string_literal: true

module Gallery
  class ThemePreset < ::Data.define(:accent, :neutral, :radius, :density, :font, :shell)
    VERSION = 1
    PARAMETER_ORDER = %i[v accent neutral radius density font shell].freeze
    ATTRIBUTES = %i[accent neutral radius density font shell].freeze
    CHOICES = {
      accent: %i[blue indigo violet pink rose orange amber yellow lime emerald cyan neutral].freeze,
      neutral: %i[slate gray zinc neutral stone].freeze,
      radius: %i[none sm md lg full].freeze,
      density: %i[compact comfortable].freeze,
      font: %i[system humanist serif mono].freeze,
      shell: %i[sidebar topbar].freeze
    }.freeze
    DEFAULTS = {
      accent: :neutral,
      neutral: :zinc,
      radius: :md,
      density: :comfortable,
      font: :system,
      shell: :sidebar
    }.freeze

    ParseResult = ::Data.define(:preset, :errors)

    class << self
      def parse(parameters)
        values = parameters.respond_to?(:to_h) ? parameters.to_h : {}
        values = values.stringify_keys

        if values.key?("v") && values["v"].to_s != VERSION.to_s
          return ParseResult.new(
            preset: new,
            errors: [ "This preset version is not supported. Version #{VERSION} defaults were restored." ].freeze
          )
        end

        errors = []
        attributes = ATTRIBUTES.to_h do |attribute|
          raw_value = values[attribute.to_s]
          choice = choice_from(attribute, raw_value)

          if raw_value.nil? || valid?(attribute, choice)
            [ attribute, choice || DEFAULTS.fetch(attribute) ]
          else
            errors << "#{attribute.to_s.humanize} is not supported. The default was restored."
            [ attribute, DEFAULTS.fetch(attribute) ]
          end
        end

        ParseResult.new(preset: new(**attributes), errors: errors.freeze)
      end

      def schema
        @schema ||= deep_freeze(
          version: VERSION,
          parameterOrder: PARAMETER_ORDER.map(&:to_s),
          attributes: ATTRIBUTES.map(&:to_s),
          defaults: DEFAULTS.transform_values(&:to_s),
          choices: CHOICES.transform_values { |choices| choices.map(&:to_s) },
          baselines: BASELINES,
          tokenMaps: TOKEN_MAPS,
          brand: { default: BrandRamp::DEFAULT_HEX, steps: BrandRamp::STEPS },
          shellExamples: CHOICES.fetch(:shell).to_h do |shell|
            [ shell.to_s, new(shell:).app_shell_ruby ]
          end
        )
      end

      # The accent is a named choice or a brand hex. A String survives only as
      # a normalized "#rrggbb"; anything else becomes a Symbol and must match
      # CHOICES, so validity has one rule and normalization one place.
      def accent_from(value)
        return value unless value.is_a?(String)

        BrandRamp.normalize(value) || value.to_sym
      end

      def valid?(attribute, value)
        (attribute == :accent && value.is_a?(String)) || CHOICES.fetch(attribute).include?(value)
      end

      private

      def choice_from(attribute, value)
        return unless value.is_a?(String) && value.present?

        attribute == :accent ? accent_from(value) : value.to_sym
      end

      def deep_freeze(value)
        case value
        when Hash
          value.each { |key, child| deep_freeze(key); deep_freeze(child) }
        when Array
          value.each { |child| deep_freeze(child) }
        end

        value.freeze
      end
    end

    BASELINES = deep_freeze(
      shared: {
        "--nk-control-height-lg" => "2.75rem",
        "--nk-control-height-md" => "2.25rem",
        "--nk-control-height-sm" => "2rem",
        "--nk-control-height-xl" => "3.5rem",
        "--nk-control-height-xs" => "1.5rem",
        "--nk-font-sans" => 'ui-sans-serif, system-ui, sans-serif, "Apple Color Emoji", "Segoe UI Emoji", "Segoe UI Symbol", "Noto Color Emoji"',
        "--nk-radius-lg" => "0.5rem",
        "--nk-radius-md" => "0.375rem",
        "--nk-radius-sm" => "0.25rem",
        "--nk-radius-xl" => "0.75rem",
        "--nk-radius-xs" => "0.125rem",
        "--nk-space" => "0.25rem"
      },
      light: {
        "--nk-color-border" => "var(--nk-zinc-200)",
        "--nk-color-canvas" => "color-mix(in oklab, var(--nk-zinc-50) 47%, var(--nk-white))",
        "--nk-color-elevated" => "var(--nk-zinc-50)",
        "--nk-color-focus" => "oklch(0.546 0.245 262.881)",
        "--nk-color-foreground" => "var(--nk-zinc-900)",
        "--nk-color-muted" => "var(--nk-zinc-100)",
        "--nk-color-muted-foreground" => "var(--nk-zinc-500)",
        "--nk-color-neutral" => "var(--nk-zinc-500)",
        "--nk-color-neutral-content" => "var(--nk-zinc-700)",
        "--nk-color-primary" => "oklch(0.274 0.006 286.033)",
        "--nk-color-primary-foreground" => "oklch(1 0 0)",
        "--nk-color-surface" => "var(--nk-white)"
      },
      dark: {
        "--nk-color-border" => "var(--nk-zinc-800)",
        "--nk-color-canvas" => "var(--nk-zinc-950)",
        "--nk-color-elevated" => "var(--nk-zinc-900)",
        "--nk-color-focus" => "oklch(0.488 0.243 264.376)",
        "--nk-color-foreground" => "var(--nk-zinc-100)",
        "--nk-color-muted" => "var(--nk-zinc-800)",
        "--nk-color-muted-foreground" => "var(--nk-zinc-400)",
        "--nk-color-neutral" => "var(--nk-zinc-400)",
        "--nk-color-neutral-content" => "var(--nk-zinc-200)",
        "--nk-color-primary" => "oklch(1 0 0)",
        "--nk-color-primary-foreground" => "oklch(0.274 0.006 286.033)",
        "--nk-color-surface" => "color-mix(in oklab, var(--nk-zinc-950) 45%, var(--nk-zinc-900))"
      }
    )

    TOKEN_MAPS = deep_freeze(
      accent: {
        blue: {
          light: {
            "--nk-color-focus" => "var(--nk-blue-600)",
            "--nk-color-primary" => "var(--nk-blue-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-blue-500)",
            "--nk-color-primary" => "var(--nk-blue-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        indigo: {
          light: {
            "--nk-color-focus" => "var(--nk-indigo-600)",
            "--nk-color-primary" => "var(--nk-indigo-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-indigo-500)",
            "--nk-color-primary" => "var(--nk-indigo-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        violet: {
          light: {
            "--nk-color-focus" => "var(--nk-violet-600)",
            "--nk-color-primary" => "var(--nk-violet-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-violet-500)",
            "--nk-color-primary" => "var(--nk-violet-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        pink: {
          light: {
            "--nk-color-focus" => "var(--nk-pink-600)",
            "--nk-color-primary" => "var(--nk-pink-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-pink-500)",
            "--nk-color-primary" => "var(--nk-pink-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        rose: {
          light: {
            "--nk-color-focus" => "var(--nk-rose-600)",
            "--nk-color-primary" => "var(--nk-rose-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-rose-500)",
            "--nk-color-primary" => "var(--nk-rose-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        orange: {
          light: {
            "--nk-color-focus" => "var(--nk-orange-600)",
            "--nk-color-primary" => "var(--nk-orange-600)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-orange-500)",
            "--nk-color-primary" => "var(--nk-orange-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        amber: {
          light: {
            "--nk-color-focus" => "var(--nk-amber-600)",
            "--nk-color-primary" => "var(--nk-amber-600)",
            "--nk-color-primary-foreground" => "oklch(0.21 0.006 285.885)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-amber-500)",
            "--nk-color-primary" => "var(--nk-amber-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        yellow: {
          light: {
            "--nk-color-focus" => "var(--nk-yellow-600)",
            "--nk-color-primary" => "var(--nk-yellow-600)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-yellow-500)",
            "--nk-color-primary" => "var(--nk-yellow-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        lime: {
          light: {
            "--nk-color-focus" => "var(--nk-lime-600)",
            "--nk-color-primary" => "var(--nk-lime-600)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-lime-500)",
            "--nk-color-primary" => "var(--nk-lime-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        emerald: {
          light: {
            "--nk-color-focus" => "var(--nk-emerald-600)",
            "--nk-color-primary" => "var(--nk-emerald-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-emerald-500)",
            "--nk-color-primary" => "var(--nk-emerald-500)",
            "--nk-color-primary-foreground" => "oklch(0.141 0.005 285.823)"
          }
        },
        cyan: {
          light: {
            "--nk-color-focus" => "var(--nk-cyan-600)",
            "--nk-color-primary" => "var(--nk-cyan-600)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          },
          dark: {
            "--nk-color-focus" => "var(--nk-cyan-500)",
            "--nk-color-primary" => "var(--nk-cyan-500)",
            "--nk-color-primary-foreground" => "oklch(0.985 0 0)"
          }
        },
        neutral: {
          light: {
            "--nk-color-focus" => "oklch(0.439 0 0)",
            "--nk-color-primary" => "oklch(0.269 0 0)",
            "--nk-color-primary-foreground" => "oklch(0.97 0 0)"
          },
          dark: {
            "--nk-color-focus" => "oklch(0.708 0 0)",
            "--nk-color-primary" => "oklch(0.985 0 0)",
            "--nk-color-primary-foreground" => "oklch(0.205 0 0)"
          }
        }
      },
      neutral: {
        slate: {
          light: {
            "--nk-color-border" => "var(--nk-slate-200)",
            "--nk-color-canvas" => "color-mix(in oklab, var(--nk-slate-50) 47%, var(--nk-white))",
            "--nk-color-elevated" => "var(--nk-slate-50)",
            "--nk-color-foreground" => "var(--nk-slate-900)",
            "--nk-color-muted" => "var(--nk-slate-100)",
            "--nk-color-muted-foreground" => "var(--nk-slate-500)",
            "--nk-color-neutral" => "var(--nk-slate-500)",
            "--nk-color-neutral-content" => "var(--nk-slate-700)",
            "--nk-color-surface" => "var(--nk-white)"
          },
          dark: {
            "--nk-color-border" => "var(--nk-slate-800)",
            "--nk-color-canvas" => "var(--nk-slate-950)",
            "--nk-color-elevated" => "var(--nk-slate-900)",
            "--nk-color-foreground" => "var(--nk-slate-100)",
            "--nk-color-muted" => "var(--nk-slate-800)",
            "--nk-color-muted-foreground" => "var(--nk-slate-400)",
            "--nk-color-neutral" => "var(--nk-slate-400)",
            "--nk-color-neutral-content" => "var(--nk-slate-200)",
            "--nk-color-surface" => "color-mix(in oklab, var(--nk-slate-950) 45%, var(--nk-slate-900))"
          }
        },
        gray: {
          light: {
            "--nk-color-border" => "var(--nk-gray-200)",
            "--nk-color-canvas" => "color-mix(in oklab, var(--nk-gray-50) 47%, var(--nk-white))",
            "--nk-color-elevated" => "var(--nk-gray-50)",
            "--nk-color-foreground" => "var(--nk-gray-900)",
            "--nk-color-muted" => "var(--nk-gray-100)",
            "--nk-color-muted-foreground" => "var(--nk-gray-500)",
            "--nk-color-neutral" => "var(--nk-gray-500)",
            "--nk-color-neutral-content" => "var(--nk-gray-700)",
            "--nk-color-surface" => "var(--nk-white)"
          },
          dark: {
            "--nk-color-border" => "var(--nk-gray-800)",
            "--nk-color-canvas" => "var(--nk-gray-950)",
            "--nk-color-elevated" => "var(--nk-gray-900)",
            "--nk-color-foreground" => "var(--nk-gray-100)",
            "--nk-color-muted" => "var(--nk-gray-800)",
            "--nk-color-muted-foreground" => "var(--nk-gray-400)",
            "--nk-color-neutral" => "var(--nk-gray-400)",
            "--nk-color-neutral-content" => "var(--nk-gray-200)",
            "--nk-color-surface" => "color-mix(in oklab, var(--nk-gray-950) 45%, var(--nk-gray-900))"
          }
        },
        zinc: {
          light: BASELINES.fetch(:light).slice(*%w[
            --nk-color-border --nk-color-canvas --nk-color-elevated --nk-color-foreground
            --nk-color-muted --nk-color-muted-foreground --nk-color-neutral
            --nk-color-neutral-content --nk-color-surface
          ]),
          dark: BASELINES.fetch(:dark).slice(*%w[
            --nk-color-border --nk-color-canvas --nk-color-elevated --nk-color-foreground
            --nk-color-muted --nk-color-muted-foreground --nk-color-neutral
            --nk-color-neutral-content --nk-color-surface
          ])
        },
        neutral: {
          light: {
            "--nk-color-border" => "var(--nk-neutral-200)",
            "--nk-color-canvas" => "color-mix(in oklab, var(--nk-neutral-50) 47%, var(--nk-white))",
            "--nk-color-elevated" => "var(--nk-neutral-50)",
            "--nk-color-foreground" => "var(--nk-neutral-900)",
            "--nk-color-muted" => "var(--nk-neutral-100)",
            "--nk-color-muted-foreground" => "var(--nk-neutral-500)",
            "--nk-color-neutral" => "var(--nk-neutral-500)",
            "--nk-color-neutral-content" => "var(--nk-neutral-700)",
            "--nk-color-surface" => "var(--nk-white)"
          },
          dark: {
            "--nk-color-border" => "var(--nk-neutral-800)",
            "--nk-color-canvas" => "var(--nk-neutral-950)",
            "--nk-color-elevated" => "var(--nk-neutral-900)",
            "--nk-color-foreground" => "var(--nk-neutral-100)",
            "--nk-color-muted" => "var(--nk-neutral-800)",
            "--nk-color-muted-foreground" => "var(--nk-neutral-400)",
            "--nk-color-neutral" => "var(--nk-neutral-400)",
            "--nk-color-neutral-content" => "var(--nk-neutral-200)",
            "--nk-color-surface" => "color-mix(in oklab, var(--nk-neutral-950) 45%, var(--nk-neutral-900))"
          }
        },
        stone: {
          light: {
            "--nk-color-border" => "var(--nk-stone-200)",
            "--nk-color-canvas" => "color-mix(in oklab, var(--nk-stone-50) 47%, var(--nk-white))",
            "--nk-color-elevated" => "var(--nk-stone-50)",
            "--nk-color-foreground" => "var(--nk-stone-900)",
            "--nk-color-muted" => "var(--nk-stone-100)",
            "--nk-color-muted-foreground" => "var(--nk-stone-500)",
            "--nk-color-neutral" => "var(--nk-stone-500)",
            "--nk-color-neutral-content" => "var(--nk-stone-700)",
            "--nk-color-surface" => "var(--nk-white)"
          },
          dark: {
            "--nk-color-border" => "var(--nk-stone-800)",
            "--nk-color-canvas" => "var(--nk-stone-950)",
            "--nk-color-elevated" => "var(--nk-stone-900)",
            "--nk-color-foreground" => "var(--nk-stone-100)",
            "--nk-color-muted" => "var(--nk-stone-800)",
            "--nk-color-muted-foreground" => "var(--nk-stone-400)",
            "--nk-color-neutral" => "var(--nk-stone-400)",
            "--nk-color-neutral-content" => "var(--nk-stone-200)",
            "--nk-color-surface" => "color-mix(in oklab, var(--nk-stone-950) 45%, var(--nk-stone-900))"
          }
        }
      },
      radius: {
        none: {
          shared: {
            "--nk-radius-lg" => "0",
            "--nk-radius-md" => "0",
            "--nk-radius-sm" => "0",
            "--nk-radius-xl" => "0",
            "--nk-radius-xs" => "0"
          }
        },
        sm: {
          shared: {
            "--nk-radius-lg" => "0.375rem",
            "--nk-radius-md" => "0.25rem",
            "--nk-radius-sm" => "0.125rem",
            "--nk-radius-xl" => "0.5rem",
            "--nk-radius-xs" => "0.0625rem"
          }
        },
        md: { shared: BASELINES.fetch(:shared).slice(*%w[
          --nk-radius-lg --nk-radius-md --nk-radius-sm --nk-radius-xl --nk-radius-xs
        ]) },
        lg: {
          shared: {
            "--nk-radius-lg" => "0.75rem",
            "--nk-radius-md" => "0.5rem",
            "--nk-radius-sm" => "0.375rem",
            "--nk-radius-xl" => "1rem",
            "--nk-radius-xs" => "0.25rem"
          }
        },
        full: {
          shared: {
            "--nk-button-radius" => "var(--nk-radius-full)"
          }
        }
      },
      density: {
        compact: {
          shared: {
            "--nk-control-height-lg" => "2.5rem",
            "--nk-control-height-md" => "2rem",
            "--nk-control-height-sm" => "1.625rem",
            "--nk-control-height-xl" => "3rem",
            "--nk-control-height-xs" => "1.375rem",
            "--nk-space" => "0.2rem"
          }
        },
        comfortable: { shared: BASELINES.fetch(:shared).slice(*%w[
          --nk-control-height-lg --nk-control-height-md --nk-control-height-sm
          --nk-control-height-xl --nk-control-height-xs --nk-space
        ]) }
      },
      font: {
        system: { shared: { "--nk-font-sans" => BASELINES.fetch(:shared).fetch("--nk-font-sans") } },
        humanist: { shared: { "--nk-font-sans" => 'Optima, Candara, "Noto Sans", source-sans-pro, sans-serif' } },
        serif: { shared: { "--nk-font-sans" => 'ui-serif, Georgia, Cambria, "Times New Roman", Times, serif' } },
        mono: { shared: { "--nk-font-sans" => "var(--nk-font-mono)" } }
      }
    )

    def initialize(
      accent: DEFAULTS.fetch(:accent),
      neutral: DEFAULTS.fetch(:neutral),
      radius: DEFAULTS.fetch(:radius),
      density: DEFAULTS.fetch(:density),
      font: DEFAULTS.fetch(:font),
      shell: DEFAULTS.fetch(:shell)
    )
      values = { accent: self.class.accent_from(accent), neutral:, radius:, density:, font:, shell: }
      values.each do |attribute, value|
        unless self.class.valid?(attribute, value)
          raise ArgumentError, "Unsupported #{attribute}: #{value.inspect}"
        end
      end

      super(**values)
    end

    def brand?
      accent.is_a?(String)
    end

    def brand_ramp
      BrandRamp.new(accent) if brand?
    end

    def query_parameters
      {
        "v" => VERSION.to_s,
        "accent" => accent.to_s,
        "neutral" => neutral.to_s,
        "radius" => radius.to_s,
        "density" => density.to_s,
        "font" => font.to_s,
        "shell" => shell.to_s
      }.freeze
    end

    def query_string
      Rack::Utils.build_query(query_parameters)
    end

    def css
      light_tokens = export_tokens(:light)
      dark_tokens = export_tokens(:dark)

      [
        css_block(':root, [data-theme="light"]', light_tokens),
        system_css_block(dark_tokens),
        css_block('[data-theme="dark"]', dark_tokens)
      ].join("\n\n")
    end

    # The page block lets the control panel's ramp swatches read the brand
    # family outside the preview.
    def preview_css(selector: '[data-gallery="theme-preview"]')
      blocks = [
        css_block(selector, preview_tokens(:light)),
        css_block(%(#{selector}[data-theme="dark"]), preview_tokens(:dark))
      ]
      blocks << css_block('[data-gallery-page="customize"]', brand_ramp.family_tokens) if brand?

      blocks.join("\n\n")
    end

    def app_shell_ruby
      <<~RUBY.chomp
        render NitroKit::AppShell.new(id: "workspace", layout: :#{shell}) do |shell|
          shell.brand { strong { "Northstar" } }

          shell.navigation do
            render NitroKit::AppNavigation.new(label: "Primary navigation") do |navigation|
              navigation.body do
                navigation.item("Overview", href: root_path, icon: :house, current: true)
                navigation.item("Projects", href: projects_path, icon: :folder)
                navigation.spacer
                navigation.item("Settings", href: settings_path, icon: :settings)
              end
            end
          end

          shell.topbar do
            render NitroKit::Button.new("New project", href: new_project_path, variant: :primary)
          end

          shell.main { render Workspace::Dashboard.new }
        end
      RUBY
    end

    private

    def export_tokens(appearance)
      if appearance == :light
        tokens = shared_tokens.merge(appearance_tokens(:light))
        baseline = BASELINES.fetch(:shared).merge(BASELINES.fetch(:light))

        return tokens.reject { |name, value| baseline[name] == value }.sort.to_h
      end

      tokens = appearance_tokens(:dark)
      baseline = BASELINES.fetch(:dark)
      light_changes = appearance_tokens(:light).reject do |name, value|
        BASELINES.fetch(:light)[name] == value
      end.keys

      tokens.select { |name, value| baseline[name] != value || light_changes.include?(name) }.sort.to_h
    end

    def preview_tokens(appearance)
      shared_tokens.merge(appearance_tokens(appearance)).sort.to_h
    end

    def shared_tokens
      tokens = %i[radius density font].each_with_object({}) do |attribute, collected|
        collected.merge!(TOKEN_MAPS.fetch(attribute).fetch(public_send(attribute)).fetch(:shared))
      end
      tokens.merge!(brand_ramp.family_tokens) if brand?

      tokens
    end

    def appearance_tokens(appearance)
      TOKEN_MAPS.fetch(:neutral).fetch(neutral).fetch(appearance).merge(accent_tokens(appearance))
    end

    def accent_tokens(appearance)
      return brand_ramp.tokens(appearance) if brand?

      TOKEN_MAPS.fetch(:accent).fetch(accent).fetch(appearance)
    end

    def css_block(selector, tokens)
      declarations = tokens.sort.map { |name, value| "  #{name}: #{value};" }
      ([ "#{selector} {" ] + declarations + [ "}" ]).join("\n")
    end

    def system_css_block(tokens)
      declarations = tokens.sort.map { |name, value| "    #{name}: #{value};" }

      ([
        "@media (prefers-color-scheme: dark) {",
        "  :root:not([data-theme]) {"
      ] + declarations + [ "  }", "}" ]).join("\n")
    end
  end
end
