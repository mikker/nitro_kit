require "test_helper"
require "tmpdir"
require "nitro_kit/installation"

class InstallationTest < ActiveSupport::TestCase
  test "installs version-routed skills and preserves existing agent guidance" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      root.join("AGENTS.md").write("# Existing application guidance\n")
      installation = NitroKit::Installation.new(root)

      first = installation.install
      second = installation.install

      assert_equal :written, first.fetch("AGENTS.md")
      assert second.values.all? { _1 == :unchanged }
      assert_includes root.join("AGENTS.md").read, "# Existing application guidance"
      assert_equal 1, root.join("AGENTS.md").read.scan(NitroKit::Installation::AGENTS_START).size

      NitroKit::Installation::SKILL_ROOTS.product(NitroKit::Installation::SKILLS).each do |skill_root, skill|
        installed = root.join(skill_root, skill, "SKILL.md")
        source = NitroKit::Installation::ROOT.join("plugins/nitro-kit/skills", skill, "SKILL.md")

        assert_equal source.read, installed.read
      end
    end
  end

  test "refreshes only the managed agents block" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      root.join("AGENTS.md").write(<<~MARKDOWN)
        Before

        #{NitroKit::Installation::AGENTS_START}
        stale
        #{NitroKit::Installation::AGENTS_END}

        After
      MARKDOWN

      NitroKit::Installation.new(root).install
      contents = root.join("AGENTS.md").read

      assert_includes contents, "Before"
      assert_includes contents, "After"
      assert_includes contents, "This application uses Nitro Kit 2.x"
      assert_includes contents, "bin/rails generate phlex:install"
      assert_includes contents, "application layout, route views, and reusable UI"
      assert_includes contents, "capitalized Kit methods"
      assert_includes contents, "use `.new` only when another API requires a component object"
      assert_includes contents, "application-wide migration is explicitly authorized"
      assert_includes contents, "patterns/README.md"
      assert_includes contents, "verifies integration health, not product completeness"
      refute_includes contents, "stale"
      assert_equal 1, contents.scan(NitroKit::Installation::AGENTS_START).size
    end
  end

  test "doctor separates required integration from application next steps" do
    Dir.mktmpdir do |directory|
      installation = NitroKit::Installation.new(directory)
      installation.install
      checks = installation.checks.index_by(&:label)

      assert_equal :pass, checks.fetch("Nitro Kit version").status
      assert_equal :pass, checks.fetch("AGENTS.md guidance").status
      assert_equal :pass, checks.fetch("Project-local skills").status
      assert_equal :pass, checks.fetch("Hotwire dependencies").status
      assert_equal :fail, checks.fetch("Stylesheet and appearance setup").status
      assert_equal :warn, checks.fetch("Phlex Kit base").status
      refute installation.healthy?
    end
  end

  test "installer additively completes a standard Phlex layout and preserves call options" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      root.join("Gemfile").write("gem \"lexxy\"\n")
      write_phlex_layout(root, <<~RUBY)
        render NitroKit::AppearanceBootstrap.new(default: :dark, nonce: layout_nonce)
        stylesheet_link_tag("lexxy", media: "all", nonce: layout_nonce)
        stylesheet_link_tag("application", data: { turbo_track: "reload" }, media: "screen")
      RUBY
      installation = NitroKit::Installation.new(root)

      first = installation.install
      installed = root.join("app/components/ui/application_layout.rb").read
      second = installation.install

      assert_equal :written, first.fetch("app/components/ui/application_layout.rb")
      assert_equal :unchanged, second.fetch("app/components/ui/application_layout.rb")
      assert_equal 1, installed.scan("NitroKit::AppearanceBootstrap").size
      assert_equal 3, installed.scan("stylesheet_link_tag").size
      assert_includes installed, "render NitroKit::AppearanceBootstrap.new(default: :dark, nonce: layout_nonce)"
      assert_includes installed, 'stylesheet_link_tag("lexxy", media: "all", nonce: layout_nonce)'
      assert_includes installed, 'stylesheet_link_tag("application", data: { turbo_track: "reload" }, media: "screen")'
      assert_operator installed.index('"lexxy"'), :<, installed.index('"nitro_kit"')
      assert_operator installed.index('"nitro_kit"'), :<, installed.index('"application"')
      assert_equal :pass, installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup").status
    end
  end

  test "installer adds a safe bootstrap and Tailwind entries without requiring a nonce helper" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      root.join("Gemfile").write("gem \"tailwindcss-rails\"\n")
      write_erb_layout(root, '<%= stylesheet_link_tag "tailwind", "application", "data-turbo-track": "reload", media: "all" %>')

      installation = NitroKit::Installation.new(root)
      installation.install
      installed = root.join("app/views/layouts/application.html.erb").read

      assert_includes installed, "<%= render NitroKit::AppearanceBootstrap.new %>"
      refute_includes installed, "content_security_policy_nonce"
      refute_includes installed, '"nitro_kit-tailwind-v4"'
      assert_includes installed, '<%= stylesheet_link_tag "nitro_kit", "data-turbo-track": "reload" %>'
      assert_includes installed, '<%= stylesheet_link_tag "tailwind", "application", "data-turbo-track": "reload", media: "all" %>'
      assert_operator installed.index("NitroKit::AppearanceBootstrap"), :<, installed.index('"nitro_kit"')
      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
    end
  end

  test "doctor flags the retired Tailwind adapter and the installer leaves the call intact" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      root.join("Gemfile").write("gem \"tailwindcss-rails\"\n")
      write_erb_layout(root, <<~ERB)
        <%= render NitroKit::AppearanceBootstrap.new %>
        <%= stylesheet_link_tag "nitro_kit-tailwind-v4", "nitro_kit", "tailwind", "application", "data-turbo-track": "reload" %>
      ERB

      installation = NitroKit::Installation.new(root)
      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")

      stale = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, stale.status
      assert_includes stale.detail, 'remove stylesheet "nitro_kit-tailwind-v4"; nitro_kit now includes the Tailwind v4 layer order and theme aliases'
      assert_includes stale.detail, %(installer left the layout unchanged: drop "nitro_kit-tailwind-v4" from its stylesheet call)

      write_erb_layout(root, <<~ERB)
        <%= render NitroKit::AppearanceBootstrap.new %>
        <%= stylesheet_link_tag "nitro_kit", "tailwind", "application", "data-turbo-track": "reload" %>
      ERB
      assert_equal :pass, NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup").status
    end
  end

  test "doctor and installer expect only tailwind when the Tailwind build bundles Nitro Kit" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      root.join("Gemfile").write("gem \"tailwindcss-rails\"\n")
      write_file(root, "app/assets/tailwind/application.css", <<~CSS)
        @import "../builds/tailwind/nitro_kit";
        @import "tailwindcss";
      CSS
      write_erb_layout(root, <<~ERB)
        <%= render NitroKit::AppearanceBootstrap.new %>
        <%= stylesheet_link_tag "tailwind", "application", "data-turbo-track": "reload" %>
      ERB

      bundled = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :pass, bundled.status
      assert_includes bundled.detail, "AppearanceBootstrap → tailwind → application"

      write_erb_layout(root, <<~ERB)
        <%= render NitroKit::AppearanceBootstrap.new %>
        <%= stylesheet_link_tag "nitro_kit-tailwind-v4", "nitro_kit", "tailwind", "application", "data-turbo-track": "reload" %>
      ERB
      duplicated = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, duplicated.status
      assert_includes duplicated.detail, 'remove stylesheet "nitro_kit"; app/assets/tailwind/application.css already bundles it'
      assert_includes duplicated.detail, 'remove stylesheet "nitro_kit-tailwind-v4"; nitro_kit now includes'

      write_erb_layout(root, '<%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>')
      installation = NitroKit::Installation.new(root)
      installation.install
      installed = root.join("app/views/layouts/application.html.erb").read

      assert_includes installed, '<%= stylesheet_link_tag "tailwind", "data-turbo-track": "reload" %>'
      refute_includes installed, '"nitro_kit"'
      refute_includes installed, '"nitro_kit-tailwind-v4"'
      assert_equal :pass, installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup").status
    end
  end

  test "installer detects parenthesized and unparenthesized optional Gemfile dependencies" do
    {
      'gem "lexxy"' => "lexxy",
      'gem("lexxy")' => "lexxy",
      'gem "tailwindcss-rails"' => "tailwind",
      'gem("tailwindcss-rails")' => "tailwind"
    }.each do |declaration, expected_asset|
      Dir.mktmpdir do |directory|
        root = Pathname.new(directory)
        root.join("Gemfile").write("#{declaration}\n")
        write_erb_layout(root, "")

        NitroKit::Installation.new(root).install
        installed = root.join("app/views/layouts/application.html.erb").read

        assert_includes installed, %(stylesheet_link_tag "#{expected_asset}"), declaration
      end
    end
  end

  test "installer adds application only when its asset exists or the layout already names it" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_phlex_layout(root, "")

      NitroKit::Installation.new(root).install
      without_asset = root.join("app/components/ui/application_layout.rb").read

      assert_includes without_asset, 'stylesheet_link_tag("nitro_kit"'
      refute_includes without_asset, 'stylesheet_link_tag("application"'

      write_phlex_layout(root, "")
      write_file(root, "app/assets/stylesheets/application.css", "body {}\n")
      NitroKit::Installation.new(root).install
      with_asset = root.join("app/components/ui/application_layout.rb").read

      assert_operator with_asset.index('"nitro_kit"'), :<, with_asset.index('"application"')
    end
  end

  test "installer leaves dynamic and anchor-ambiguous layouts unchanged with actionable diagnostics" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      dynamic = write_erb_layout(root, '<%= stylesheet_link_tag stylesheet_bundle, media: "screen" %>')
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
      assert_equal dynamic, root.join("app/views/layouts/application.html.erb").read
      diagnostic = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :unverified, diagnostic.status
      assert_includes diagnostic.detail, "could not inspect the head"
      assert_includes diagnostic.detail, "dynamic assets"
      assert_includes diagnostic.detail, "check by hand that the rendered head loads AppearanceBootstrap → nitro_kit"

      grouped = write_erb_layout(root, <<~ERB.strip)
        <%= render NitroKit::AppearanceBootstrap.new(default: :dark) %>
        <%= stylesheet_link_tag "lexxy", "application", media: "screen" %>
      ERB
      root.join("Gemfile").write("gem \"lexxy\"\n")
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
      assert_equal grouped, root.join("app/views/layouts/application.html.erb").read
      assert_includes installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup").detail,
        "combined stylesheet call spans a required insertion point"

      custom = write_erb_layout(root, '<%= stylesheet_link_tag "editor", "application", media: "screen" %>')
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
      assert_equal custom, root.join("app/views/layouts/application.html.erb").read
      assert_includes installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup").detail,
        "combines custom and canonical assets"
    end
  end

  test "installer and doctor reject body-only and mixed ERB layout expressions" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      body_setup = <<~ERB.strip
        <%= render NitroKit::AppearanceBootstrap.new %>
        <%= stylesheet_link_tag "nitro_kit", "data-turbo-track": "reload" %>
      ERB
      body_only = write_erb_layout(root, "", body_setup:)
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
      assert_equal body_only, root.join("app/views/layouts/application.html.erb").read
      body_only_check = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, body_only_check.status
      assert_includes body_only_check.detail, "outside the document head"

      mixed = write_erb_layout(root, body_setup, body_setup:)
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
      assert_equal mixed, root.join("app/views/layouts/application.html.erb").read
      mixed_check = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, mixed_check.status
      assert_includes mixed_check.detail, "outside the document head"
    end
  end

  test "installer and doctor reject body-only and mixed Phlex layout expressions" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      body_setup = <<~RUBY
        render NitroKit::AppearanceBootstrap.new
        stylesheet_link_tag("nitro_kit", data: { turbo_track: "reload" })
      RUBY
      body_only = write_phlex_layout(root, "", body_setup:)
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/components/ui/application_layout.rb")
      assert_equal body_only, root.join("app/components/ui/application_layout.rb").read
      body_only_check = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, body_only_check.status
      assert_includes body_only_check.detail, "outside the document head"

      mixed = write_phlex_layout(root, body_setup, body_setup:)
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/components/ui/application_layout.rb")
      assert_equal mixed, root.join("app/components/ui/application_layout.rb").read
      mixed_check = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, mixed_check.status
      assert_includes mixed_check.detail, "outside the document head"
    end
  end

  test "installer leaves layouts with ambiguous head boundaries or ownership unchanged" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      erb = <<~ERB
        <!DOCTYPE html>
        <html>
          <head>
            <%= stylesheet_link_tag "application" %>
          <body><%= yield %></body>
        </html>
      ERB
      write_file(root, "app/views/layouts/application.html.erb", erb)
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/views/layouts/application.html.erb")
      assert_equal erb, root.join("app/views/layouts/application.html.erb").read
      erb_check = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :unverified, erb_check.status
      assert_includes erb_check.detail, "expected one conventional </head> closing tag"
    end

    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      phlex = <<~RUBY
        class ApplicationLayout
          def view_template
            html do
              wrapper do
                head do
                  stylesheet_link_tag("application")
                end
              end
            end
          end
        end
      RUBY
      write_file(root, "app/components/application_layout.rb", phlex)
      installation = NitroKit::Installation.new(root)

      assert_equal :unchanged, installation.install.fetch("app/components/application_layout.rb")
      assert_equal phlex, root.join("app/components/application_layout.rb").read
      phlex_check = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :unverified, phlex_check.status
      assert_includes phlex_check.detail, "head block must be owned directly"
    end
  end

  test "doctor reports missing duplicate and misordered stylesheet setup" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_phlex_layout(root, 'stylesheet_link_tag("nitro_kit", "application", data: { turbo_track: "reload" })')
      installation = NitroKit::Installation.new(root)

      missing = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, missing.status
      assert_includes missing.detail, "add one NitroKit::AppearanceBootstrap"

      write_phlex_layout(root, <<~RUBY)
        stylesheet_link_tag("application", "nitro_kit", "nitro_kit", data: { turbo_track: "reload" })
        render NitroKit::AppearanceBootstrap.new
        render NitroKit::AppearanceBootstrap.new
      RUBY
      duplicate = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, duplicate.status
      assert_includes duplicate.detail, 'remove duplicate stylesheet "nitro_kit"'
      assert_includes duplicate.detail, "remove duplicate NitroKit::AppearanceBootstrap"

      write_phlex_layout(root, <<~RUBY)
        stylesheet_link_tag("application", "nitro_kit", data: { turbo_track: "reload" })
        render NitroKit::AppearanceBootstrap.new
      RUBY
      misordered = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, misordered.status
      assert_includes misordered.detail, "move the existing call without changing its options"
    end
  end

  test "doctor inventories concrete Nitro Kit 1 conventions and migration dispositions" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/views/accounts/show.html.erb", <<~ERB)
        <%= nk_button_link_to "Edit", edit_account_path %>
        <%= nk_datepicker name: "account[start_on]" %>
        <%= nk_email_field_tag "account[email]" %>
        <%= nk_primary_button_link_to "Save", account_path %>
        <%# nk_button_to "Comment only", account_path %>
        <%= "nk_form_with in a string" %>
        <%= :nk_button_to %>
        <%= link_to "Legacy", account_path, class: "btn btn-small" %>
      ERB
      write_file(root, "app/assets/stylesheets/buttons.css", <<~CSS)
        @utility btn {
          border-radius: 9999px;
        }
      CSS
      write_file(root, "app/models/account.rb", <<~RUBY)
        # nk_button_to "Comment only"
        EXAMPLE = "nk_form_with in a string"
        HELPER_NAME = :nk_button_to
      RUBY
      write_file(root, "app/components/nitro_kit/button.rb", "module NitroKit; class Button; end; end\n")
      write_file(root, "app/components/nitro_kit/alert.rb", "module NitroKit; class CustomAlert; end; end\n")
      write_file(root, "app/components/nitro_kit/admin/button.rb", "module NitroKit; module Admin; class Button; end; end; end\n")
      write_file(root, "app/components/nitro_kit/transcript_toolbar.rb", "module NitroKit; class TranscriptToolbar; end; end\n")
      write_file(root, "app/javascript/controllers/nk/dropdown_controller.js", "export default class {}\n")
      write_file(root, "app/javascript/controllers/nk/transcript_controller.js", "export default class {}\n")
      write_file(root, "vendor/javascript/@floating-ui--dom.js", "export {}\n")
      write_file(root, "config/importmap.rb", 'pin "@github/combobox-nav"\n')

      checks = NitroKit::Installation.new(root).checks.index_by(&:label)

      helpers = checks.fetch("Migration: Legacy helpers")
      assert_equal :warn, helpers.status
      assert_includes helpers.detail, "app/views/accounts/show.html.erb:1"
      assert_includes helpers.detail, "replace with Button(..., href:)"
      assert_includes helpers.detail, "Input(type: :email)"
      assert_includes helpers.detail, "pass the old variant explicitly"

      components = checks.fetch("Migration: Copied or shadow components")
      assert_includes components.detail, "unresolved: app/components/nitro_kit/button.rb"
      assert_includes components.detail, "application-owned: app/components/nitro_kit/alert.rb"
      assert_includes components.detail, "application-owned: app/components/nitro_kit/admin/button.rb"
      assert_includes components.detail, "application-owned: app/components/nitro_kit/transcript_toolbar.rb"

      controllers = checks.fetch("Migration: Custom or legacy controllers")
      assert_includes controllers.detail, "unresolved: app/javascript/controllers/nk/dropdown_controller.js"
      assert_includes controllers.detail, "application-owned: app/javascript/controllers/nk/transcript_controller.js"

      dependencies = checks.fetch("Migration: Vendored dependencies")
      assert_includes dependencies.detail, "vendor/javascript/@floating-ui--dom.js"
      assert_includes dependencies.detail, "config/importmap.rb:1"

      buttons = checks.fetch("Migration: Application-owned button treatments")
      assert_equal :warn, buttons.status
      assert_includes buttons.detail, "application-owned: app/views/accounts/show.html.erb:8"
      assert_includes buttons.detail, "migrate ordinary actions to NitroKit::Button"

      replacements = checks.fetch("Migration: Known replacements")
      assert_includes replacements.detail, "NitroKit::Button"
      assert_includes replacements.detail, "gem-owned Nitro behavior"
      refute_includes replacements.detail, "app/views/accounts/show.html.erb"

      dispositions = checks.fetch("Migration: Unresolved or application-owned items")
      assert_includes dispositions.detail, "unresolved:"
      assert_includes dispositions.detail, "application-owned:"
      assert_includes dispositions.detail, "per-file replacement"
      refute_includes helpers.detail, "Comment only"
      assert_equal 4, helpers.detail.lines.size
    end
  end

  test "doctor finds provable Nitro Kit 2 runtime contract errors" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/components/runtime_contracts.rb", <<~RUBY)
        render NitroKit::Table.new do |table|
          table.tr(id: "person-1") {}
          table.td("Ada", html: { id: "person-name" })
        end
        render NitroKit::Button.new(icon: "x")
        render NitroKit::Button.new(icon: "x", label: "Close")
        render NitroKit::Dropdown.new do |dropdown|
          dropdown.trigger(icon: "ellipsis")
          dropdown.trigger(icon: "ellipsis", aria: { label: "More" })
        end
      RUBY
      write_file(root, "app/views/people/_row.html.erb", <<~ERB)
        <%= table.tr(id: dom_id(person)) do %>
          <%= table.td(class: "name") { person.name } %>
        <% end %>
        <tr id="<%= dom_id(person) %>" class="<%= row_class %>"></tr>
        <%= yield :footer %>
      ERB

      check = NitroKit::Installation.new(root).checks.index_by(&:label)
        .fetch("Migration: 2.0 runtime contract errors")

      assert_equal :warn, check.status
      assert_includes check.detail, "app/components/runtime_contracts.rb:2"
      assert_includes check.detail, "Table#tr does not accept id: directly"
      assert_includes check.detail, "app/components/runtime_contracts.rb:5"
      assert_includes check.detail, "icon-only NitroKit::Button requires label:"
      assert_includes check.detail, "app/components/runtime_contracts.rb:8"
      assert_includes check.detail, "icon-only Dropdown#trigger requires label:"
      assert_includes check.detail, "app/views/people/_row.html.erb:1"
      assert_includes check.detail, "Table#tr does not accept id: directly"
      assert_includes check.detail, "app/views/people/_row.html.erb:2"
      assert_includes check.detail, "Table#td does not accept class: directly"
      refute_includes check.detail, "runtime_contracts.rb:3"
      refute_includes check.detail, "runtime_contracts.rb:6"
      refute_includes check.detail, "runtime_contracts.rb:9"
    end
  end

  test "doctor ignores runtime contracts hidden behind forwarded blocks" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/components/forwarded_blocks.rb", <<~RUBY)
        render NitroKit::Table.new, &table_block
        render NitroKit::Dropdown.new, &dropdown_block
        render NitroKit::Sheet.new, &sheet_block
      RUBY

      check = NitroKit::Installation.new(root).checks.index_by(&:label)
        .fetch("Migration: 2.0 runtime contract errors")

      assert_equal :pass, check.status
      assert_equal "migrated: none found", check.detail
    end
  end

  test "doctor passes Stimulus loader check for importmap setup" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "config/importmap.rb", <<~RUBY)
        pin "application"
        pin "@hotwired/stimulus", to: "stimulus.min.js"
        pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
        pin_all_from "app/javascript/controllers", under: "controllers"
      RUBY
      write_file(root, "app/javascript/controllers/index.js", <<~JAVASCRIPT)
        import { application } from "controllers/application"
        import { eagerLoadControllersFrom } from "@hotwired/stimulus-loading"
        eagerLoadControllersFrom("controllers", application)
      JAVASCRIPT

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stimulus loader")

      assert_equal :pass, check.status
      assert_includes check.detail, "importmap controller loading"
    end
  end

  test "doctor passes Stimulus loader check for the documented esbuild setup" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      esbuild_doc = NitroKit::Installation::ROOT.join("docs/rails_integration.md").read
      nitro_kit_js = esbuild_doc[/```js\n(\/\/ app\/javascript\/controllers\/nitro_kit\.js\n.*?)```/m, 1]
      refute_nil nitro_kit_js, "expected documented app/javascript/controllers/nitro_kit.js snippet in docs/rails_integration.md"

      write_file(root, "app/javascript/controllers/index.js", <<~JAVASCRIPT)
        import { application } from "./application"
        import HelloController from "./hello_controller"
        application.register("hello", HelloController)
      JAVASCRIPT
      write_file(root, "app/javascript/controllers/nitro_kit.js", nitro_kit_js)

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stimulus loader")

      assert_equal :pass, check.status
      assert_includes check.detail, "explicit Nitro Kit controller registration covers all"
    end
  end

  test "doctor fails Stimulus loader check for a jsbundling app with Stimulus but no Nitro registrations" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/javascript/controllers/index.js", <<~JAVASCRIPT)
        import { application } from "./application"
        import SearchController from "./search_controller"

        application.register("search", SearchController)
      JAVASCRIPT

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stimulus loader")

      assert_equal :fail, check.status
      assert_includes check.detail, "no Nitro Kit controllers are registered"
      assert_includes check.detail, "nk--dialog"
      assert_includes check.detail, "nk--dropdown"
    end
  end

  test "doctor fails Stimulus loader check when explicit Nitro registrations are incomplete" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/javascript/controllers/nitro_kit.js", <<~JAVASCRIPT)
        import { application } from "./application"
        import DialogController from "controllers/nk/dialog_controller"
        import DropdownController from "controllers/nk/dropdown_controller"

        application.register("nk--dialog", DialogController)
        application.register("nk--dropdown", DropdownController)
      JAVASCRIPT

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stimulus loader")

      assert_equal :fail, check.status
      assert_includes check.detail, "missing:"
      assert_includes check.detail, "nk--tabs"
      refute_includes check.detail, "nk--dialog"
      refute_includes check.detail, "nk--dropdown"
    end
  end

  test "doctor reports unverified when Stimulus loader cannot be determined" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/javascript/application.js", "import '@hotwired/turbo-rails'\n")

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stimulus loader")

      assert_equal :unverified, check.status
      assert_includes check.detail, "could not verify Nitro Kit Stimulus controller registration"
    end
  end

  test "doctor reports unverified when eagerLoadControllersFrom is present without config/importmap.rb" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/javascript/controllers/index.js", <<~JAVASCRIPT)
        import { application } from "controllers/application"
        import { eagerLoadControllersFrom } from "@hotwired/stimulus-loading"
        eagerLoadControllersFrom("controllers", application)
      JAVASCRIPT

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stimulus loader")

      assert_equal :unverified, check.status
      assert_includes check.detail, "config/importmap.rb is absent"
    end
  end

  test "doctor ignores generic btn classes when the application defines no button treatment" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/views/example.html.erb", '<%= link_to "Example", root_path, class: "btn" %>')

      check = NitroKit::Installation.new(root).checks.index_by(&:label)
        .fetch("Migration: Application-owned button treatments")

      assert_equal :pass, check.status
      assert_equal "migrated: none found", check.detail
    end
  end

  test "doctor marks empty migration categories as migrated" do
    Dir.mktmpdir do |directory|
      migration_checks = NitroKit::Installation.new(directory).checks.select { _1.label.start_with?("Migration:") }

      assert migration_checks.all? { _1.status == :pass }
      assert migration_checks.all? { _1.detail == "migrated: none found" }
    end
  end

  test "a manual integration with its own theme, one skill root, and retained dependencies is healthy" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "config/nitro_kit/doctor.yml", <<~YAML)
        theme_owner: application
        skill_roots:
          - .agents/skills
        retained_dependencies:
          "@github/combobox-nav": Retained by the application-owned search combobox controller
      YAML
      write_file(root, "app/assets/stylesheets/application.css", "body {}\n")
      write_file(root, "config/importmap.rb", %(pin "@github/combobox-nav", to: "@github--combobox-nav.js"\n))
      write_file(root, "vendor/javascript/@github--combobox-nav.js", "export {}\n")
      write_erb_layout(root, <<~ERB)
        <% if content_for?(:head) %>
          <%= yield :head %>
        <% end %>
        <%= stylesheet_link_tag "nitro_kit", "data-turbo-track": "reload" %>
        <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
      ERB
      installation = NitroKit::Installation.new(root)

      changes = installation.install
      refute changes.key?(".claude/skills/nitro-kit-ui/SKILL.md")
      refute root.join(".claude/skills").exist?
      assert_equal :unchanged, changes.fetch("app/views/layouts/application.html.erb")
      refute_includes root.join("app/views/layouts/application.html.erb").read, "AppearanceBootstrap"

      checks = installation.checks.index_by(&:label)
      assert_equal :pass, checks.fetch("Doctor configuration").status
      assert_equal :optional, checks.fetch("Project-local skills").status
      assert_includes checks.fetch("Project-local skills").detail, ".claude/skills not adopted"
      assert_equal :unverified, checks.fetch("Stylesheet and appearance setup").status
      assert_includes checks.fetch("Stylesheet and appearance setup").detail, "head contains conditional or executable ERB"
      assert_includes checks.fetch("Stylesheet and appearance setup").detail, "loads nitro_kit → application"
      refute_includes checks.fetch("Stylesheet and appearance setup").detail, "AppearanceBootstrap →"
      assert_equal :optional, checks.fetch("Appearance bootstrap").status
      dependencies = checks.fetch("Migration: Vendored dependencies")
      assert_equal :optional, dependencies.status
      assert_includes dependencies.detail, "retained: config/importmap.rb:1 — @github/combobox-nav: Retained by the application-owned"
      assert_includes dependencies.detail, "retained: vendor/javascript/@github--combobox-nav.js"
      assert_equal :optional, checks.fetch("Migration: Unresolved or application-owned items").status
      assert_equal :pass, checks.fetch("Migration: Known replacements").status
      assert installation.healthy?
    end
  end

  test "an application-owned theme still fails missing and misordered stylesheets" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "config/nitro_kit/doctor.yml", "theme_owner: application\n")
      write_file(root, "app/assets/stylesheets/application.css", "body {}\n")
      write_erb_layout(root, '<%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>')

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, check.status
      assert_includes check.detail, 'add stylesheet "nitro_kit"'
      refute_includes check.detail, "AppearanceBootstrap"

      installation = NitroKit::Installation.new(root)
      installation.install
      installed = root.join("app/views/layouts/application.html.erb").read
      refute_includes installed, "AppearanceBootstrap"
      assert_operator installed.index('"nitro_kit"'), :<, installed.index('"application"')
      passing = installation.checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :pass, passing.status
      assert_includes passing.detail, "nitro_kit → application"

      write_erb_layout(root, <<~ERB)
        <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
        <%= stylesheet_link_tag "nitro_kit", "data-turbo-track": "reload" %>
      ERB
      misordered = NitroKit::Installation.new(root)
      assert_equal :fail, misordered.checks.index_by(&:label).fetch("Stylesheet and appearance setup").status
      refute misordered.healthy?
    end
  end

  test "doctor still fails visible misorder and retired assets in a head it cannot fully inspect" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/assets/stylesheets/application.css", "body {}\n")
      write_erb_layout(root, <<~ERB)
        <%= render NitroKit::AppearanceBootstrap.new %>
        <% if admin? %>
          <%= stylesheet_link_tag "admin" %>
        <% end %>
        <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
        <%= stylesheet_link_tag "nitro_kit", "data-turbo-track": "reload" %>
      ERB

      misordered = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, misordered.status
      assert_includes misordered.detail, "reorder the visible stylesheets to AppearanceBootstrap → nitro_kit → application"

      write_erb_layout(root, <<~ERB)
        <%= render NitroKit::AppearanceBootstrap.new %>
        <%= stylesheet_link_tag current_theme_stylesheet %>
        <%= stylesheet_link_tag "nitro_kit-tailwind-v4", "data-turbo-track": "reload" %>
        <%= stylesheet_link_tag "nitro_kit", "application", "data-turbo-track": "reload" %>
      ERB
      retired = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :fail, retired.status
      assert_includes retired.detail, 'remove stylesheet "nitro_kit-tailwind-v4"'
    end
  end

  test "doctor marks a missing conventional layout unverified only when other layouts exist" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "app/views/layouts/site.html.erb", "<html></html>\n")

      check = NitroKit::Installation.new(root).checks.index_by(&:label).fetch("Stylesheet and appearance setup")
      assert_equal :unverified, check.status
      assert_includes check.detail, "app/views/layouts/site.html.erb"
    end
  end

  test "doctor fails invalid configuration and stale skills outside the configured roots" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "config/nitro_kit/doctor.yml", <<~YAML)
        theme_owner: tailwind
        skill_roots: [.cursor/skills]
        retained_dependencies:
          "@github/combobox-nav": ""
        retained: true
      YAML
      installation = NitroKit::Installation.new(root)

      check = installation.checks.index_by(&:label).fetch("Doctor configuration")
      assert_equal :fail, check.status
      assert_includes check.detail, "unknown settings retained"
      assert_includes check.detail, "theme_owner must be one of nitro_kit, application"
      assert_includes check.detail, "skill_roots must list one or both of .agents/skills, .claude/skills"
      assert_includes check.detail, "non-empty reason: @github/combobox-nav"
      assert_equal NitroKit::Installation::SKILL_ROOTS, installation.configuration.skill_roots
      refute installation.configuration.theme_owned_by_application?

      write_file(root, "config/nitro_kit/doctor.yml", "skill_roots: [.agents/skills]\n")
      installation = NitroKit::Installation.new(root)
      installation.install
      write_file(root, ".claude/skills/nitro-kit-ui/SKILL.md", "stale\n")

      skills = installation.checks.index_by(&:label).fetch("Project-local skills")
      assert_equal :fail, skills.status
      assert_includes skills.detail, "stale outside the configured skill_roots; refresh or remove: .claude/skills/nitro-kit-ui/SKILL.md"
    end
  end

  test "doctor keeps unconfigured retained dependencies as migration warnings" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      write_file(root, "config/nitro_kit/doctor.yml", <<~YAML)
        retained_dependencies:
          "@github/combobox-nav": Retained by the application-owned search combobox controller
      YAML
      write_file(root, "config/importmap.rb", %(pin "@github/combobox-nav"\npin "@floating-ui/dom"\n))

      checks = NitroKit::Installation.new(root).checks.index_by(&:label)
      dependencies = checks.fetch("Migration: Vendored dependencies")

      assert_equal :warn, dependencies.status
      assert_includes dependencies.detail, "retained: config/importmap.rb:1"
      assert_includes dependencies.detail, "unresolved: config/importmap.rb:2"
      refute_includes checks.fetch("Migration: Known replacements").detail, "combobox"
    end
  end

  test "doctor summary separates failures from unverified and optional outcomes" do
    checks = [
      NitroKit::Installation::Check.new(status: :pass, label: "A", detail: ""),
      NitroKit::Installation::Check.new(status: :unverified, label: "B", detail: ""),
      NitroKit::Installation::Check.new(status: :optional, label: "C", detail: "")
    ]
    assert_equal "Doctor found no failures; 1 UNVERIFIED to check by hand; 1 OPTIONAL convention not adopted.",
      NitroKit::Installation.summary(checks)

    checks << NitroKit::Installation::Check.new(status: :fail, label: "D", detail: "")
    assert_match(/\ADoctor found 1 failure;/, NitroKit::Installation.summary(checks))
    assert_equal NitroKit::Installation::STATUS_COLORS.keys.sort, %i[fail optional pass unverified warn]
  end

  test "ships a version-specific initialization prompt" do
    prompt = NitroKit::Installation.new(Dir.pwd).prompt

    assert_includes prompt, "Nitro Kit 2"
    assert_includes prompt, "bundle show nitro_kit"
    assert_includes prompt, "nitro_kit:doctor"
    assert_includes prompt, "patterns/README.md"
    refute_includes prompt, "launch"
  end

  test "copies the initialization prompt through an available clipboard command" do
    Dir.mktmpdir do |directory|
      root = Pathname.new(directory)
      clipboard = root.join("clipboard")
      command = root.join("pbcopy")
      command.write("#!/bin/sh\ncat > #{clipboard}\n")
      command.chmod(0o755)

      previous_path = ENV["PATH"]
      ENV["PATH"] = [ directory, previous_path ].compact.join(File::PATH_SEPARATOR)
      used = NitroKit::Installation.new(root).copy_prompt

      assert_equal "pbcopy", used
      assert_equal NitroKit::Installation.new(root).prompt, clipboard.read
    ensure
      ENV["PATH"] = previous_path
    end
  end

  private
    def write_phlex_layout(root, setup, body_setup: nil)
      body = if body_setup
        <<~RUBY
                body do
        #{body_setup.lines.map { "          #{_1}" }.join.rstrip}
                end
        RUBY
      end
      contents = <<~RUBY
        module UI
          class ApplicationLayout
            def view_template
              html do
                head do
        #{setup.lines.map { "          #{_1}" }.join.rstrip}
                end
        #{body.to_s.rstrip}
              end
            end
          end
        end
      RUBY
      write_file(root, "app/components/ui/application_layout.rb", contents)
      contents
    end

    def write_erb_layout(root, setup, body_setup: nil)
      body = body_setup ? "\n#{body_setup.lines.map { "    #{_1}" }.join.rstrip}\n  " : "<%= yield %>"
      contents = <<~ERB
        <!DOCTYPE html>
        <html>
          <head>
        #{setup.lines.map { "    #{_1}" }.join.rstrip}
          </head>
          <body>#{body}</body>
        </html>
      ERB
      write_file(root, "app/views/layouts/application.html.erb", contents)
      contents
    end

    def write_file(root, name, contents)
      path = root.join(name)
      FileUtils.mkdir_p(path.dirname)
      path.write(contents)
    end
end
