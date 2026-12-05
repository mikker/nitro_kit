# frozen_string_literal: true

require "test_helper"

class GalleryThemePresetTest < ActiveSupport::TestCase
  CORE_CSS = NitroKit::Engine.root.join("app/assets/stylesheets/nitro_kit.css")

  test "locks the versioned choices and defaults" do
    assert_equal 1, Gallery::ThemePreset::VERSION
    assert_equal %i[v accent neutral radius density font shell], Gallery::ThemePreset::PARAMETER_ORDER
    assert_equal(
      %i[blue indigo violet pink rose orange amber yellow lime emerald cyan neutral],
      Gallery::ThemePreset::CHOICES.fetch(:accent)
    )
    assert_equal %i[slate gray zinc neutral stone], Gallery::ThemePreset::CHOICES.fetch(:neutral)
    assert_equal %i[none sm md lg full], Gallery::ThemePreset::CHOICES.fetch(:radius)
    assert_equal %i[compact comfortable], Gallery::ThemePreset::CHOICES.fetch(:density)
    assert_equal %i[system humanist serif mono], Gallery::ThemePreset::CHOICES.fetch(:font)
    assert_equal %i[sidebar topbar], Gallery::ThemePreset::CHOICES.fetch(:shell)

    assert_equal(
      Gallery::ThemePreset.new,
      Gallery::ThemePreset.new(
        accent: :neutral,
        neutral: :zinc,
        radius: :md,
        density: :comfortable,
        font: :system,
        shell: :sidebar
      )
    )
  end

  test "baseline geometry tokens stay in sync with the core defaults" do
    css = File.read(CORE_CSS)
    baseline = Gallery::ThemePreset.schema.fetch(:baselines).fetch(:shared)

    %w[
      --nk-control-height-xs --nk-control-height-sm --nk-control-height-md
      --nk-control-height-lg --nk-control-height-xl
      --nk-radius-xs --nk-radius-sm --nk-radius-md --nk-radius-lg --nk-radius-xl
      --nk-space
    ].each do |token|
      core_value = css[/#{Regexp.escape(token)}:\s*([^;]+);/, 1]&.strip
      assert core_value, "#{token} not found in core nitro_kit.css"
      assert_equal(
        core_value,
        baseline[token],
        "#{token} drifted from core: core ships #{core_value.inspect}, " \
          "customizer baseline is #{baseline[token].inspect}. Update BASELINES."
      )
    end
  end

  test "is immutable and rejects vocabulary outside the closed choices" do
    preset = Gallery::ThemePreset.new

    assert_predicate preset, :frozen?
    assert_raises(NoMethodError) { preset.accent = :rose }
    error = assert_raises(ArgumentError) { Gallery::ThemePreset.new(radius: :pill) }
    assert_equal "Unsupported radius: :pill", error.message
    assert_raises(ArgumentError) { Gallery::ThemePreset.new(accent: "#12345") }
    assert_raises(ArgumentError) { Gallery::ThemePreset.new(neutral: "#ff6a00") }
  end

  test "parses valid readable parameters and round trips them in stable order" do
    result = Gallery::ThemePreset.parse(
      "v" => "1",
      "accent" => "rose",
      "neutral" => "stone",
      "radius" => "lg",
      "density" => "compact",
      "font" => "serif",
      "shell" => "topbar"
    )

    assert_empty result.errors
    assert_equal :rose, result.preset.accent
    assert_equal :stone, result.preset.neutral
    assert_equal :lg, result.preset.radius
    assert_equal :compact, result.preset.density
    assert_equal :serif, result.preset.font
    assert_equal :topbar, result.preset.shell
    assert_equal(
      "v=1&accent=rose&neutral=stone&radius=lg&density=compact&font=serif&shell=topbar",
      result.preset.query_string
    )
    assert_equal result.preset, Gallery::ThemePreset.parse(result.preset.query_parameters).preset
  end

  test "accepts any brand hex as the accent and normalizes it" do
    result = Gallery::ThemePreset.parse("accent" => "#FF6A00", "neutral" => "stone")

    assert_empty result.errors
    assert_equal "#ff6a00", result.preset.accent
    assert result.preset.brand?
    assert_equal 500, result.preset.brand_ramp.anchor
    assert_equal "#ff6a00", result.preset.query_parameters.fetch("accent")

    assert_equal "#aabbcc", Gallery::ThemePreset.parse("accent" => "#abc").preset.accent
    assert_equal "#aabbcc", Gallery::ThemePreset.new(accent: "#ABC").accent
    refute Gallery::ThemePreset.new(accent: :rose).brand?
    assert_nil Gallery::ThemePreset.new(accent: :rose).brand_ramp
  end

  test "restores the default accent for malformed brand colors" do
    result = Gallery::ThemePreset.parse("accent" => "#ggg")

    assert_equal [ "Accent is not supported. The default was restored." ], result.errors
    assert_equal :neutral, result.preset.accent
  end

  test "exports and previews the generated brand family with the accent roles" do
    preset = Gallery::ThemePreset.new(accent: "#2563eb")
    css = preset.css

    Gallery::BrandRamp::STEPS.each { |step| assert_includes css, "--nk-brand-#{step}: oklch(" }
    assert_includes css, "--nk-color-primary: var(--nk-brand-600);"
    assert_includes css, "--nk-color-primary: var(--nk-brand-500);"
    assert_includes css, "--nk-color-focus: var(--nk-brand-600);"
    assert_equal 1, css.scan("--nk-brand-600: oklch(").length, "family tokens belong to the shared light block only"

    preview = preset.preview_css
    assert_includes preview, %([data-gallery-page="customize"] {\n  --nk-brand-100:)
    assert_includes preview, %([data-gallery="theme-preview"][data-theme="dark"] {)
    refute_includes Gallery::ThemePreset.new(accent: :blue).preview_css, %([data-gallery-page="customize"])
  end
end
