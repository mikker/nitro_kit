require "application_system_test_case"

class InteractiveComponentsTest < ApplicationSystemTestCase
  test "accordion uses native keyboard disclosure and single-group exclusivity" do
    path = visit_component("accordion")

    assert_selector "#gallery-accordion-billing details[name='gallery-accordion-billing']", count: 3
    assert_selector "#gallery-accordion-billing [data-key='invoices'][open]"

    find("#gallery-accordion-billing-currency-trigger").send_keys(:space)

    assert_selector "#gallery-accordion-billing [data-key='currency'][open]"
    assert_selector "#gallery-accordion-billing-currency-content", visible: true
    assert_selector "#gallery-accordion-billing [data-key='invoices']:not([open])", visible: :all
    assert_selector "#gallery-accordion-billing-invoices-content", visible: false

    find("#gallery-accordion-billing-currency-trigger").send_keys(:enter)

    assert_selector "#gallery-accordion-billing [data-key='currency']:not([open])", visible: :all
    assert_selector "#gallery-accordion-billing-currency-content", visible: false
    assert_selector "#gallery-accordion-billing-legacy-trigger", visible: true
    assert_no_severe_console_errors(context: path)
  end

  test "accordion reveals a closed item when navigating to its content" do
    path = visit_component("accordion")
    content = "#gallery-accordion-billing-currency-content"

    assert_selector "#gallery-accordion-billing [data-key='currency']:not([open])", visible: :all

    execute_script("window.location.hash = arguments[0].slice(1)", content)

    assert_selector "#gallery-accordion-billing [data-key='currency'][open]"
    assert_selector content, visible: true
    assert_no_severe_console_errors(context: path)
  end

  test "tabs support automatic and manual keyboard activation while skipping disabled tabs" do
    path = visit_component("tabs")

    find("#gallery-tabs-settings-members-tab").send_keys(:arrow_right)

    assert_focused "#gallery-tabs-settings-billing-tab"
    assert_selector "#gallery-tabs-settings-billing-tab[aria-selected='true'][tabindex='0']"
    assert_selector "#gallery-tabs-settings-billing-panel[aria-hidden='false']:not([hidden])"

    find("#gallery-tabs-settings-billing-tab").send_keys(:home)

    assert_focused "#gallery-tabs-settings-general-tab"
    assert_selector "#gallery-tabs-settings-general-tab[aria-selected='true']"

    find("#gallery-tabs-vertical-manual-security-tab").send_keys(:arrow_down, :arrow_down)

    assert_focused "#gallery-tabs-vertical-manual-profile-tab"
    assert_selector "#gallery-tabs-vertical-manual-security-tab[aria-selected='true']"
    assert_selector "#gallery-tabs-vertical-manual-profile-tab[aria-selected='false'][tabindex='0']"
    assert_selector "#gallery-tabs-vertical-manual-legacy-tab[disabled][tabindex='-1']", visible: :all

    find("#gallery-tabs-vertical-manual-profile-tab").send_keys(:end, :enter)

    assert_focused "#gallery-tabs-vertical-manual-notifications-tab"
    assert_selector "#gallery-tabs-vertical-manual-notifications-tab[aria-selected='true']"
    assert_selector "#gallery-tabs-vertical-manual-notifications-panel[aria-hidden='false']:not([hidden])"
    assert_no_severe_console_errors(context: path)
  end

  test "tabs reveal an inactive panel when find in page matches its content" do
    path = visit_component("tabs")
    panel = "#gallery-tabs-settings-billing-panel"

    assert_selector "#{panel}[hidden='until-found']", visible: :all
    assert_equal 0, evaluate_script("document.querySelector('#{panel}').offsetHeight")

    execute_script("window.location.hash = arguments[0].slice(1)", panel)

    assert_selector "#gallery-tabs-settings-billing-tab[aria-selected='true'][tabindex='0']"
    assert_selector "#{panel}[aria-hidden='false']:not([hidden])"
    assert_no_severe_console_errors(context: path)
  end

  test "dialog manages native focus escape dismissal close controls and disabled triggers" do
    path = visit_component("dialog")
    root = "#gallery-dialog-remove-member"
    trigger = "#{root} [data-slot='dialog-trigger']"
    panel = "#{root} [data-slot='dialog-panel']"
    close = "#{root} [data-slot='dialog-close']"

    find(trigger).click

    assert_selector "#{panel}[open]"
    assert_focused close

    active_element.send_keys(:escape)

    assert_selector "#{panel}:not([open])", visible: :all
    assert_focused trigger

    find(trigger).click
    find(close).click

    assert_selector "#{panel}:not([open])", visible: :all
    assert_selector "#gallery-dialog-disabled [data-slot='dialog-trigger'][disabled]:not([command])", visible: :all
    assert_selector "#gallery-dialog-disabled [data-slot='dialog-panel']:not([open])", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "dialog fallback opens and closes stripped controls without double-running native commands" do
    path = visit_component("dialog")
    root = "#gallery-dialog-remove-member"
    trigger = "#{root} [data-slot='dialog-trigger']"
    panel = "#{root} [data-slot='dialog-panel']"
    close = "#{root} [data-slot='dialog-close']"

    execute_script(<<~JAVASCRIPT, panel)
      const panel = document.querySelector(arguments[0]);
      window.__nitroShowModalCalls = 0;
      const showModal = panel.showModal.bind(panel);
      panel.showModal = () => { window.__nitroShowModalCalls += 1; showModal(); };
    JAVASCRIPT
    find(trigger).click
    assert_selector "#{panel}[open]"
    assert_equal 0, evaluate_script("window.__nitroShowModalCalls"),
      "the fallback must not call showModal when the native relationship runs"
    find(close).click

    execute_script(<<~JAVASCRIPT, trigger, close)
      for (const selector of [arguments[0], arguments[1]]) {
        const control = document.querySelector(selector);
        control.removeAttribute("command");
        control.removeAttribute("commandfor");
      }
    JAVASCRIPT
    find(trigger).click
    assert_selector "#{panel}[open]"
    assert_equal 1, evaluate_script("window.__nitroShowModalCalls")
    find(close).click
    assert_selector "#{panel}:not([open])", visible: :all

    required = "#gallery-dialog-required"
    required_trigger = "#{required} [data-slot='dialog-trigger']"
    custom_cancel = "#{required} #gallery-dialog-required-accept"
    find(required_trigger).click
    active_element.send_keys(:escape)
    assert_selector "#{required} [data-slot='dialog-panel'][open]"
    execute_script(<<~JAVASCRIPT, custom_cancel)
      const control = document.querySelector(arguments[0]);
      Object.defineProperty(control, "commandForElement", { value: undefined });
    JAVASCRIPT
    find(custom_cancel).click
    assert_selector "#{required} [data-slot='dialog-panel']:not([open])", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "sheet fallback opens and closes controls with stripped commands" do
    path = visit_component("sheet")
    root = "#gallery-sheet-prompts"
    trigger = "#{root} [data-slot='sheet-trigger']"
    panel = "#{root} [data-slot='sheet-panel']"
    close = "#{root} [data-slot='sheet-close']"

    execute_script(<<~JAVASCRIPT, trigger, close)
      for (const selector of [arguments[0], arguments[1]]) {
        const control = document.querySelector(selector);
        control.removeAttribute("command");
        control.removeAttribute("commandfor");
      }
    JAVASCRIPT
    find(trigger).click
    assert_selector "#{panel}[open]"
    find(close).click
    assert_selector "#{panel}:not([open])", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "dialog submits a real Rails DELETE form and follows its 303 redirect" do
    path = visit_component("dialog")
    root = "#gallery-dialog-remove-member"

    find("#{root} [data-slot='dialog-trigger']").click
    within("#{root} #gallery-dialog-delete-form") do
      click_button "Remove team member"
    end

    assert_current_path gallery_component_path("dialog")
    assert_selector "#{root} [data-slot='dialog-panel']:not([open])", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "dropdown follows menu keyboard focus and closes on escape tab and selection" do
    path = visit_component("dropdown")
    root = "#gallery-dropdown-account"
    trigger = "#{root}-trigger"
    content = "#{root}-content"
    settings = "#{content} a[href='/gallery/settings']"
    duplicate = "#{content} button[data-slot='dropdown-item']"
    delete = "#{content} button[data-variant='destructive']"

    find(trigger).send_keys(:arrow_down)

    assert_selector "#{content}:popover-open"
    assert_focused settings

    find(settings).send_keys(:end)
    assert_focused delete

    find(delete).send_keys(:arrow_up)
    assert_focused duplicate, text: "Duplicate workspace"

    find(duplicate, text: "Duplicate workspace").send_keys(:home)
    assert_focused settings

    find(settings).send_keys(:escape)

    assert_selector "#{content}:not(:popover-open)", visible: :all
    assert_focused trigger

    find(trigger).send_keys(:arrow_up)
    assert_focused delete
    find(delete).send_keys(:tab)

    assert_selector "#{content}:not(:popover-open)", visible: :all

    find(trigger).send_keys(:arrow_down)
    find(settings).send_keys(:arrow_down)
    assert_focused duplicate, text: "Duplicate workspace"
    active_element.send_keys(:enter)

    assert_selector "#{content}:not(:popover-open)", visible: :all
    assert_selector "#gallery-dropdown-disabled-trigger[disabled]:not([popovertarget])", visible: :all
    assert_selector "#gallery-dropdown-disabled:not([data-state])"
    assert_no_severe_console_errors(context: path)
  end

  test "dropdown closes through one outside-pointer fallback listener across Turbo reconnects" do
    visit_component("dropdown")
    root = "#gallery-dropdown-account"
    content = "#{root}-content"

    wait_for_stimulus_controller(root, "nk--dropdown")
    install_dropdown_pointer_listener_counter

    open_dropdown_for_listener_test(content, expected_listeners: 1)

    dispatch_outside_pointer
    assert_selector "#{content}:not(:popover-open)", visible: :all
    assert_equal 1, dropdown_pointer_listener_count("removed")

    open_dropdown_for_listener_test(content, expected_listeners: 2)
    dispatch_outside_pointer
    assert_selector "#{content}:not(:popover-open)", visible: :all
    assert_equal 2, dropdown_pointer_listener_count("removed")

    open_dropdown_for_listener_test(content, expected_listeners: 3)

    execute_script("Turbo.visit(arguments[0])", gallery_component_path("button"))
    assert_current_path gallery_component_path("button")
    assert_equal 3, dropdown_pointer_listener_count("removed")
    click_gallery_navigation_link("Dropdown")
    wait_for_stimulus_controller(root, "nk--dropdown")

    execute_script(<<~JAVASCRIPT, root)
      const controller = window.Stimulus.getControllerForElementAndIdentifier(
        document.querySelector(arguments[0]), "nk--dropdown"
      );
      controller.startOutsidePointerFallback();
      controller.startOutsidePointerFallback();
      controller.stopOutsidePointerFallback();
    JAVASCRIPT
    assert_equal 4, dropdown_pointer_listener_count("added")
    assert_equal 4, dropdown_pointer_listener_count("removed")
    assert_no_severe_console_errors
  end

  test "tooltip opens for focus and pointer intent and closes on escape and pointer leave" do
    path = visit_component("tooltip")
    root = "#gallery-tooltip-primary"
    trigger = "#{root}-trigger"
    content = "#{root}-content"

    execute_script("arguments[0].focus()", find(trigger))

    assert_focused trigger
    wait_for_visibility(content, "visible")

    find(trigger).send_keys(:escape)

    assert_focused trigger
    assert_selector "#{root}[data-dismissed]"
    wait_for_visibility(content, "hidden")

    find("[data-gallery='brand']").hover
    execute_script("arguments[0].blur()", find(trigger))
    assert_selector "#{root}:not([data-dismissed])"
    find(trigger).hover
    wait_for_visibility(content, "visible")
    find("[data-gallery='brand']").hover

    wait_for_visibility(content, "hidden")
    assert_no_severe_console_errors(context: path)
  end

  test "combobox commits keyboard selection and preserves submitted value validity and availability" do
    path = visit_component("combobox")
    root = "#gallery-combobox-empty"
    input = "#{root}-input"
    value = "#{root}-value"

    find(input).click
    find(input).send_keys(:end)

    assert_selector "#{root}[data-state='open']"
    assert_selector "#{input}[aria-activedescendant='gallery-combobox-empty-option-5']"

    find(input).send_keys(:enter)

    assert_focused input
    assert_equal "Iceland", find(input).value
    assert_equal "is", find(value, visible: :all).value
    assert_selector "#{root}[data-state='closed']"
    assert_selector "#{root}-option-5[aria-selected='true']", visible: :all

    find(input).set("Finland")

    assert_equal "", find(value, visible: :all).value
    assert_selector "#{input}[aria-invalid='true']"
    assert_selector "#{root} [data-value='fi'][aria-disabled='true']:not([hidden])"
    find(input).send_keys(:enter, :escape)
    assert_equal "", find(value, visible: :all).value
    assert_selector "#{root}[data-state='closed']"

    required = "#gallery-combobox-required-input"
    required_value = "#gallery-combobox-required-value"
    assert_selector "#{required}[aria-required='true'][aria-invalid='true']:not([required])"

    find(required).set("Denmark")

    assert_selector "#{required}[aria-invalid='false']"
    assert_equal "dk", find(required_value, visible: :all).value
    assert_selector "#gallery-combobox-disabled-input[disabled]", visible: :all
    assert_selector "#gallery-combobox-disabled-value[disabled]", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "switch keeps native keyboard checked submission required and disabled semantics" do
    path = visit_component("switch")
    control = "#gallery-switch-medium-control"

    assert_selector "#{control}:not(:checked)", visible: :all
    assert_equal "0", find("input[type='hidden'][name='preferences[weekly_digest]']", visible: :all).value

    execute_script("arguments[0].focus()", find(control, visible: :all))
    assert_focused control, visible: :all
    active_element.send_keys(:space)

    assert_selector "#{control}:checked", visible: :all
    assert_equal "1", find(control, visible: :all).value

    find("label[for='gallery-switch-medium-control']", text: "Weekly digest").click

    assert_selector "#{control}:not(:checked)", visible: :all

    required = find("#gallery-switch-required-control", visible: :all)
    execute_script("arguments[0].focus()", required)
    active_element.send_keys(:space)
    assert_not evaluate_script("arguments[0].checkValidity()", required)
    active_element.send_keys(:space)
    assert evaluate_script("arguments[0].checkValidity()", required)

    disabled = "#gallery-switch-disabled-control"
    assert_selector "#{disabled}[disabled]:checked", visible: :all
    find("label[for='gallery-switch-disabled-control']", text: "Legacy synchronization").click
    assert_selector "#{disabled}:checked", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "date input exposes native value range required readonly and disabled behavior" do
    path = visit_component("input")
    required = find("#gallery-input-date-required")

    set_native_value(required, "")
    assert evaluate_script("arguments[0].validity.valueMissing", required)

    set_native_value(required, "2026-07-12")
    assert evaluate_script("arguments[0].validity.rangeUnderflow", required)

    set_native_value(required, "2026-07-20")
    assert_equal "2026-07-20", required.value
    assert evaluate_script("arguments[0].checkValidity()", required)

    assert_field "gallery-input-date-selected", with: "2026-07-13", type: :date
    assert_selector "#gallery-input-date-readonly[readonly][value='2026-07-13']"
    assert_selector "#gallery-input-date-disabled[disabled][value='2026-07-13']", visible: :all
    assert_no_severe_console_errors(context: path)
  end

  test "toast visibly pauses resumes auto-dismisses and supports explicit dismissal" do
    path = visit_component("toast")
    root = "#gallery-toast-integration-result"
    item = "#{root} [data-nk='toast-item']"
    timed_item = "#gallery-toast-timed [data-nk='toast-item']"
    timed_dismiss = "#{timed_item} [data-slot='toast-item-dismiss']"

    execute_script <<~JAVASCRIPT
      window.__toastReplayLoaded = false
      document.querySelector("#gallery-toast-timed-frame").addEventListener(
        "turbo:frame-load",
        () => window.__toastReplayLoaded = true,
        { once: true }
      )
    JAVASCRIPT
    find("#gallery-toast-timed-replay").click
    wait_until(message: "Timed toast did not replay") do
      evaluate_script("window.__toastReplayLoaded")
    end
    execute_script("arguments[0].focus()", find(timed_dismiss))

    assert_focused timed_dismiss
    sleep 1.4
    assert_selector "#{timed_item}[data-state='open']"

    assert_selector "#gallery-toast-permanent [data-nk='toast-item']"
    assert_no_selector "#gallery-toast-permanent [data-slot='toast-item-dismiss']"

    execute_script("arguments[0].focus()", find("[data-gallery='brand']"))
    assert_no_selector timed_item, wait: 2.5

    find("#{item} [data-slot='toast-item-dismiss']").click

    assert_no_selector item
    assert_no_severe_console_errors(context: path)
  end

  private
    def visit_component(slug)
      path = gallery_component_path(slug)
      visit path

      assert_current_path path
      assert_selector "div[data-gallery='page'][data-gallery-page='#{slug}']"
      path
    end

    def set_native_value(element, value)
      execute_script(<<~JAVASCRIPT, element, value)
        arguments[0].value = arguments[1]
        arguments[0].dispatchEvent(new Event("input", { bubbles: true }))
        arguments[0].dispatchEvent(new Event("change", { bubbles: true }))
      JAVASCRIPT
    end

    def install_dropdown_pointer_listener_counter
      execute_script <<~JAVASCRIPT
        window.__dropdownPointerListeners = { added: 0, removed: 0 };
        const addEventListener = document.addEventListener.bind(document);
        const removeEventListener = document.removeEventListener.bind(document);
        document.addEventListener = (type, listener, options) => {
          if (type === "pointerdown" && listener.name === "bound outsidePointerDown") {
            window.__dropdownPointerListeners.added += 1;
          }
          addEventListener(type, listener, options);
        };
        document.removeEventListener = (type, listener, options) => {
          if (type === "pointerdown" && listener.name === "bound outsidePointerDown") {
            window.__dropdownPointerListeners.removed += 1;
          }
          removeEventListener(type, listener, options);
        };
      JAVASCRIPT
    end

    def dropdown_pointer_listener_count(kind)
      evaluate_script("window.__dropdownPointerListeners[arguments[0]]", kind)
    end

    def wait_for_stimulus_controller(selector, identifier)
      wait_until do
        evaluate_script(<<~JAVASCRIPT, selector, identifier)
          Boolean(window.Stimulus?.getControllerForElementAndIdentifier(
            document.querySelector(arguments[0]), arguments[1]
          ))
        JAVASCRIPT
      end
    end

    def wait_for_visibility(selector, visibility)
      wait_until do
        evaluate_script(
          "getComputedStyle(document.querySelector(arguments[0])).visibility",
          selector
        ) == visibility
      end
    end

    def open_dropdown_for_listener_test(content, expected_listeners:)
      assert_selector content, visible: :all
      execute_script("document.querySelector(arguments[0]).showPopover()", content)
      assert_selector "#{content}:popover-open"
      wait_until do
        dropdown_pointer_listener_count("added") == expected_listeners
      end
    end

    def dispatch_outside_pointer
      execute_script <<~JAVASCRIPT
        document.querySelector("h1").dispatchEvent(
          new PointerEvent("pointerdown", { bubbles: true, composed: true })
        );
      JAVASCRIPT
    end
end
