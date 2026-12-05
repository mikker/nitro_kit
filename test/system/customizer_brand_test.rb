# frozen_string_literal: true

require "application_system_test_case"

class CustomizerBrandTest < ApplicationSystemTestCase
  test "typing a brand hex selects the brand accent, previews its family, and shares it" do
    visit "/gallery/customize"
    assert_selector "[data-gallery='customizer-brand-ramp']", visible: :hidden

    fill_in "brand", with: "#ff6a00"

    assert_selector "[data-gallery='customizer-brand-ramp']:not([hidden])"
    assert_selector "[data-gallery-ramp-step='500'][data-gallery-ramp-anchor='true'][title='500 #ff6a00']"
    assert find("input[name='accent'][value='brand']", visible: :all).checked?
    assert_equal "#ff6a00", find("input[name='brand_picker']", visible: :all).value
    assert_includes preview_css, "--nk-brand-500: oklch(70.1% 0.201 44.8);"
    assert_includes preview_css, "--nk-color-primary: var(--nk-brand-500);"
    assert_includes preview_css, %([data-gallery-page="customize"] {)
    assert_includes current_url, "accent=%23ff6a00"
    assert_includes find("code[data-gallery--customizer-target='cssOutput']").text, "--nk-brand-950: oklch("

    assert_equal(
      "oklch(0.701 0.201 44.8)",
      page.evaluate_script("getComputedStyle(document.querySelector('[data-gallery-ramp-step=\"500\"]')).backgroundColor")
    )
    assert_equal(
      "oklch(0.701 0.201 44.8)",
      page.evaluate_script("getComputedStyle(document.querySelector('[data-gallery=\"theme-preview\"] [data-nk=\"button\"][data-variant=\"primary\"]')).backgroundColor")
    )
  end

  test "the color picker, named accents, shell layout, and reset hand over cleanly" do
    visit "/gallery/customize?v=1&accent=%232563eb&neutral=zinc&radius=md&density=comfortable&font=system&shell=sidebar"

    assert_selector "[data-gallery-ramp-step='600'][data-gallery-ramp-anchor='true'][title='600 #2563eb']"
    assert_includes preview_css, "--nk-brand-600: oklch(54.6% 0.215 262.9);"

    page.execute_script(<<~JS)
      const picker = document.querySelector("input[name='brand_picker']")
      picker.value = "#7c3aed"
      picker.dispatchEvent(new Event("input", { bubbles: true }))
    JS

    assert_selector "[data-gallery-ramp-step='600'][data-gallery-ramp-anchor='true'][title='600 #7c3aed']"
    assert_equal "#7c3aed", find("input[name='brand']").value
    assert_includes preview_css, "--nk-brand-600: oklch(54.1% 0.247 293)"
    assert_includes current_url, "accent=%237c3aed"

    find("[data-gallery-option='blue']").click

    assert_selector "[data-gallery='customizer-brand-ramp']", visible: :hidden
    refute_includes preview_css, "--nk-brand-"
    assert_includes preview_css, "--nk-color-primary: var(--nk-blue-600);"
    assert_includes current_url, "accent=blue"
    assert_equal "#7c3aed", find("input[name='brand']").value

    find("[data-gallery-option='topbar']").click
    assert_selector "[data-gallery='theme-preview'] [data-gallery-customizer-shell][data-layout='topbar']"

    click_button "Reset"
    assert_selector "[data-gallery-customizer-shell][data-layout='sidebar']"
    assert_text "Version 1 defaults restored."
  end

  private

  def preview_css
    page.evaluate_script("document.querySelector(\"style[data-gallery--customizer-target='previewStyle']\").textContent")
  end
end
