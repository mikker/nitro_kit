# frozen_string_literal: true

module Gallery
  # Expands one brand color into an eleven-step --nk-brand-* family the
  # customizer can preview and export next to the shipped core families.
  #
  # The brand color lands verbatim on the step whose lightness it is closest
  # to. The other steps borrow the lightness, chroma, and hue-drift profile of
  # the nearest core family (by hue), re-pinned so the curve passes through the
  # brand color exactly, then gamut-mapped into sRGB. The result is
  # deterministic: the same hex always yields the same family.
  class BrandRamp
    STEPS = [ 50, 100, 200, 300, 400, 500, 600, 700, 800, 900, 950 ].freeze
    FAMILIES = %w[
      red orange amber yellow lime green emerald teal cyan sky blue indigo violet purple fuchsia pink rose
    ].freeze
    DEFAULT_HEX = "#2563eb"
    TOKEN_PREFIX = "--nk-brand"
    LIGHT_FOREGROUND = "oklch(0.985 0 0)"
    DARK_FOREGROUND = "oklch(0.141 0.005 285.823)"
    LIGHT_FOREGROUND_RGB = ColorMath.oklab_to_rgb([ 0.985, 0, 0 ]).freeze
    DARK_FOREGROUND_RGB = ColorMath.oklab_to_rgb(ColorMath.oklch_to_oklab([ 0.141, 0.005, 285.823 ])).freeze
    CORE_CSS = NitroKit::Engine.root.join("app/assets/stylesheets/nitro_kit.css")
    MID_INDEX = STEPS.index(500)

    Step = ::Data.define(:step, :hex, :oklch) do
      def token = "#{TOKEN_PREFIX}-#{step}"
    end

    class << self
      def normalize(value)
        ColorMath.normalize_hex(value)
      end

      # { "blue" => { 50 => [lightness, chroma, hue], ... }, ... } read from the
      # pinned core stylesheet so the brand curves never drift from it.
      def reference_families
        @reference_families ||= begin
          css = File.read(CORE_CSS)

          FAMILIES.to_h do |family|
            curve = STEPS.to_h do |step|
              value = css[/--nk-#{family}-#{step}:\s*([^;]+);/, 1] or
                raise ArgumentError, "--nk-#{family}-#{step} is missing from #{CORE_CSS}"

              [ step, ColorMath.parse_oklch(value.strip).freeze ]
            end

            [ family, curve.freeze ]
          end.freeze
        end
      end
    end

    attr_reader :hex, :family, :anchor, :steps

    def initialize(hex)
      @hex = self.class.normalize(hex) or raise ArgumentError, "Invalid brand color: #{hex.inspect}"
      build
      freeze
    end

    def step(number)
      steps.find { |candidate| candidate.step == number } or
        raise ArgumentError, "Unknown step: #{number.inspect}"
    end

    def family_tokens
      steps.to_h { |entry| [ entry.token, entry.oklch ] }
    end

    def tokens(appearance)
      primary = appearance == :light ? anchor : STEPS[[ anchor_index, MID_INDEX ].min]
      focus = appearance == :light ? STEPS[[ anchor_index, MID_INDEX ].max] : primary

      {
        "--nk-color-focus" => "var(#{step(focus).token})",
        "--nk-color-primary" => "var(#{step(primary).token})",
        "--nk-color-primary-foreground" => foreground_for(step(primary))
      }
    end

    def as_json(*)
      {
        color: hex,
        family: family,
        anchor: anchor,
        steps: steps.map(&:to_h),
        tokens: {
          shared: family_tokens,
          light: tokens(:light),
          dark: tokens(:dark)
        }
      }
    end

    private

    def anchor_index
      STEPS.index(anchor)
    end

    def build
      rgb = ColorMath.hex_to_rgb(hex)
      lab = ColorMath.rgb_to_oklab(rgb)
      lightness, chroma, hue = ColorMath.oklab_to_oklch(lab)

      @family = nearest_family(hue)
      curve = self.class.reference_families.fetch(family)
      top = curve.fetch(50)[0]
      bottom = curve.fetch(950)[0]
      pinned = lightness.clamp(bottom + 0.02, top - 0.01)
      @anchor = STEPS.min_by { |step| (curve.fetch(step)[0] - pinned).abs }
      anchor_lightness, anchor_chroma, anchor_hue = curve.fetch(anchor)
      chroma_scale = (chroma / [ anchor_chroma, 0.01 ].max).clamp(0.0, 3.0)

      @steps = STEPS.map do |step|
        if step == anchor
          Step.new(step:, hex:, oklch: ColorMath.format_oklch([ lightness, chroma, hue ]))
        else
          reference_lightness, reference_chroma, reference_hue = curve.fetch(step)
          target_lightness =
            if reference_lightness > anchor_lightness
              top + (reference_lightness - top) * (pinned - top) / (anchor_lightness - top)
            else
              bottom + (reference_lightness - bottom) * (pinned - bottom) / (anchor_lightness - bottom)
            end
          target_hue = (hue + ColorMath.hue_difference(reference_hue, anchor_hue)) % 360
          target = ColorMath.oklch_to_oklab([ target_lightness, reference_chroma * chroma_scale, target_hue ])
          mapped = ColorMath.oklab_to_rgb(target)
          rendered = ColorMath.oklab_to_oklch(ColorMath.rgb_to_oklab(mapped))

          Step.new(step:, hex: ColorMath.rgb_to_hex(mapped), oklch: ColorMath.format_oklch(rendered))
        end
      end.freeze
    end

    def nearest_family(hue)
      FAMILIES.min_by do |family|
        ColorMath.hue_difference(self.class.reference_families.fetch(family).fetch(500)[2], hue).abs
      end
    end

    def foreground_for(entry)
      rgb = ColorMath.hex_to_rgb(entry.hex)
      light = ColorMath.contrast_ratio(rgb, LIGHT_FOREGROUND_RGB)
      dark = ColorMath.contrast_ratio(rgb, DARK_FOREGROUND_RGB)

      light >= dark ? LIGHT_FOREGROUND : DARK_FOREGROUND
    end
  end
end
