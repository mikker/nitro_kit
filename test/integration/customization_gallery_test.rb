# frozen_string_literal: true

require "test_helper"

class CustomizationGalleryTest < ActionDispatch::IntegrationTest
  test "serves the standalone customization studio from gallery navigation" do
    assert_routing(
      "/gallery/customize",
      controller: "gallery/customizations",
      action: "show"
    )
    assert_routing(
      "/gallery/customize/brand",
      controller: "gallery/customizations",
      action: "brand"
    )

    get gallery_customize_path

    assert_response :success
    assert_select "link[rel='stylesheet'][href*='customize']"
    assert_select "[data-gallery='navigation'] a[aria-current='page'][href='/gallery/customize']", text: "Customizer"
    assert_select "[data-gallery='page'][data-gallery-page='customize'][data-controller='gallery--customizer']"
    assert_select "h1", text: "Customize Nitro Kit"
    assert_select "[data-gallery='theme-preview'][data-theme='light'][data-preview-appearance='system']"
    assert_select "[data-gallery='theme-preview'] [data-nk='app-shell'][data-layout='sidebar']"
  end

  test "renders every labelled closed control with swatches, brand ramp, and isolated appearance" do
    get gallery_customize_path

    assert_response :success
    assert_select "form[data-gallery='customizer-controls'][data-action*='gallery--customizer#change']"

    Gallery::ThemePreset::CHOICES.each do |attribute, choices|
      assert_select "fieldset[data-gallery-control='#{attribute}']" do
        assert_select "legend", text: Gallery::CustomizePage::CONTROL_COPY.fetch(attribute).first
        extra = attribute == :accent ? 1 : 0
        assert_select "input[type='radio'][name='#{attribute}']", count: choices.length + extra
        assert_select "[data-gallery-swatch-kind='#{attribute}'][aria-hidden='true']", count: choices.length
        assert_select "input[name='#{attribute}'][checked][value='#{Gallery::ThemePreset::DEFAULTS.fetch(attribute)}']"
      end
    end

    assert_select "fieldset[data-gallery-control='accent'] [data-gallery='customizer-brand-control']" do
      assert_select "input[type='radio'][name='accent'][value='brand']:not([checked])"
      assert_select "input[type='color'][name='brand_picker'][value='#{Gallery::BrandRamp::DEFAULT_HEX}'][data-gallery--customizer-target='brandPicker']"
      assert_select "input[type='text'][name='brand'][value='#{Gallery::BrandRamp::DEFAULT_HEX}'][maxlength='7'][data-gallery--customizer-target='brandInput']"
      assert_select "[data-gallery='customizer-brand-ramp'][hidden] [data-gallery-ramp-step]", count: 11
    end

    assert_select "fieldset[data-gallery-control='appearance']" do
      assert_select "input[type='radio'][name='appearance']", count: 3
      assert_select "input[name='appearance'][value='system'][checked]"
      assert_select "[data-gallery-swatch-kind='appearance'][aria-hidden='true']", count: 3
    end

    assert_select "[data-gallery='customizer-status'][role='status'][aria-live='polite'][aria-atomic='true']"
    assert_select "[data-gallery='customizer-errors'][role='alert'][hidden]"
    assert_select "[data-gallery-page='customize'] [class]", count: 0
    assert_select "[data-gallery-page='customize'] [style]", count: 0
  end

  test "renders selected preset CSS Ruby and rich real-component pressure" do
    preset = Gallery::ThemePreset.new(
      accent: :rose,
      neutral: :stone,
      radius: :lg,
      density: :compact,
      font: :serif,
      shell: :topbar
    )

    get gallery_customize_path(preset.query_parameters)

    assert_response :success
    preset.query_parameters.except("v").each do |attribute, value|
      assert_select "input[name='#{attribute}'][value='#{value}'][checked]"
    end

    document = Nokogiri::HTML(response.body)
    assert_equal preset.preview_css, document.at_css("style[data-gallery--customizer-target='previewStyle']").text
    assert_equal preset.css, document.at_css("code[data-gallery--customizer-target='cssOutput']").text
    assert_equal preset.app_shell_ruby, document.at_css("code[data-gallery--customizer-target='rubyOutput']").text
    assert_select "[data-gallery='theme-preview'] [data-nk='app-shell'][data-layout='topbar']"
    assert_select "[data-gallery='customizer-exports'] [data-nk='tabs']", count: 1
  end

  test "accepts any brand hex as the accent and renders its generated family" do
    get gallery_customize_path(accent: "#FF6A00", neutral: "stone")

    assert_response :success
    assert_select "[data-gallery='customizer-errors'][hidden]"
    assert_select "input[name='accent'][value='brand'][checked]"
    assert_select "input[name='accent'][value='neutral']:not([checked])"
    assert_select "input[type='color'][name='brand_picker'][value='#ff6a00']"
    assert_select "input[type='text'][name='brand'][value='#ff6a00']"
    assert_select "[data-gallery='customizer-brand-ramp']:not([hidden])" do
      assert_select "[data-gallery-ramp-step]", count: 11
      assert_select "[data-gallery-ramp-step='500'][data-gallery-ramp-anchor='true'][title='500 #ff6a00']", count: 1
      assert_select "[data-gallery-ramp-anchor]", count: 1
    end

    document = Nokogiri::HTML(response.body)
    preset = Gallery::ThemePreset.new(accent: "#ff6a00", neutral: :stone)
    assert_equal preset.preview_css, document.at_css("style[data-gallery--customizer-target='previewStyle']").text
    css = document.at_css("code[data-gallery--customizer-target='cssOutput']").text
    assert_includes css, "--nk-brand-500: oklch(70.1% 0.201 44.8);"
    assert_includes css, "--nk-color-primary: var(--nk-brand-500);"

    root = document.at_css("[data-controller='gallery--customizer']")
    assert_equal gallery_customize_brand_path, root["data-gallery--customizer-brand-url-value"]
    ramp = JSON.parse(root["data-gallery--customizer-brand-ramp-value"])
    assert_equal "#ff6a00", ramp.fetch("color")
    assert_equal 500, ramp.fetch("anchor")
    assert_equal 11, ramp.fetch("steps").length
  end

  test "serves deterministic brand ramps as cacheable JSON" do
    get gallery_customize_brand_path(color: "#2563EB")

    assert_response :success
    assert_equal "application/json", response.media_type
    assert_includes response.headers["Cache-Control"], "public"
    ramp = response.parsed_body
    assert_equal "#2563eb", ramp.fetch("color")
    assert_equal "blue", ramp.fetch("family")
    assert_equal 600, ramp.fetch("anchor")
    assert_equal Gallery::BrandRamp::STEPS, ramp.fetch("steps").map { |step| step.fetch("step") }
    assert_equal "var(--nk-brand-600)", ramp.dig("tokens", "light", "--nk-color-primary")
    assert_equal Gallery::BrandRamp.new("#2563eb").as_json.deep_stringify_keys, ramp

    get gallery_customize_brand_path(color: "teal")

    assert_response :unprocessable_entity
  end

  test "reports invalid input without reflecting it and restores safe defaults" do
    get gallery_customize_path(
      v: Gallery::ThemePreset::VERSION,
      accent: '<script>alert("no")</script>',
      font: "comic-sans",
      radius: "lg"
    )

    assert_response :success
    assert_select "[data-gallery='customizer-errors'][role='alert']:not([hidden])", text: /Accent is not supported.*Font is not supported/
    assert_select "[data-gallery='customizer-errors']", text: /script/, count: 0
    assert_select "input[name='accent'][value='neutral'][checked]"
    assert_select "input[name='font'][value='system'][checked]"
    assert_select "input[name='radius'][value='lg'][checked]"

    get gallery_customize_path(v: 99, accent: "rose", font: "serif")

    assert_response :success
    assert_select "[data-gallery='customizer-errors']:not([hidden])", text: /Version 1 defaults were restored/
    assert_select "input[name='accent'][value='neutral'][checked]"
    assert_select "input[name='font'][value='system'][checked]"
  end
end
