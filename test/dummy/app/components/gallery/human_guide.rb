module Gallery
  # How a person reads this gallery.
  class HumanGuide < Phlex::HTML
    include Phlex::Rails::Helpers::Routes

    SITE_URL = "https://nitrokit.dev".freeze
    GITHUB_URL = "https://github.com/mikker/nitro_kit".freeze
    TITLE = "Human guide".freeze
    INTRO = "The gallery tests every component across its states using the same suite that ships " \
      "the gem. This page explains how to read it.".freeze

    def view_template
      div(data: { gallery: "page", gallery_page: "guide" }) do
        render NitroKit::PageHeader.new(
          eyebrow: "Nitro Kit 2.0",
          title: TITLE,
          description: INTRO,
          data: { gallery: "page-header" }
        )

        render NitroKit::Typeset.new(data: { gallery: "guide" }) do
          reading_a_component_page
          compositions
          theming
          elsewhere
        end
      end
    end

    private

    def reading_a_component_page
      topic("component-pages", "Reading a component page") do
        p do
          plain "Every component has one page in the sidebar. It starts with the component's "
          plain "purpose, then shows plain examples followed by variants, sizes, states, long "
          plain "content, disabled and error cases, and narrow widths."
        end
        ul do
          li { "Preview shows the rendered example in an isolated canvas." }
          li do
            plain "Responsive shows the same example at fixed device widths without resizing your window."
          end
          li do
            plain "Code shows the Ruby that rendered the preview. It is extracted from the live "
            plain "source, so it stays copyable and current."
          end
          li do
            plain "The appearance picker in the sidebar switches light, dark, and system themes."
          end
        end
        p do
          plain "Below the examples, each page includes three reference sections: the component's "
          plain "contract, the application patterns it belongs to, and the system rules. Coding "
          plain "agents can fetch one page and have everything they need. Full docs live in the "
          a(href: GITHUB_URL) { "GitHub repository" }
          plain "."
        end
      end
    end

    def compositions
      topic("compositions", "What the compositions are") do
        p do
          plain "Each entry under Compositions in the sidebar is an executable test of a full "
          plain "screen, such as sign in, billing, settings, or an application shell, built from "
          plain "Nitro components and run by the test suite."
        end
        p do
          plain "Most compositions have states in their URL, such as empty, loading, error, dense, "
          plain "and mobile. They verify that components hold up together under real content and "
          plain "show how much application code a screen takes."
        end
      end
    end

    def theming
      topic("theming", "Theming basics") do
        p do
          plain "Nitro Kit owns component CSS and its default light and dark themes. Customize it "
          plain "by overriding documented "
          code { "--nk-*" }
          plain " custom properties for colors, typography, spacing, radii, borders, focus rings, "
          plain "shadows, motion, control heights, content widths, and shell chrome."
        end
        ul do
          li do
            plain "Load "
            code { "nitro_kit" }
            plain " first and your own stylesheet after it. Nitro's selectors sit inside "
            code { ":where()" }
            plain " in named cascade layers, so an ordinary rule wins without "
            code { "!important" }
            plain "."
          end
          li do
            plain "Override globally on "
            code { ":root" }
            plain ", or scope a subtree by setting the variables on a wrapper element."
          end
          li do
            plain "Color tokens need three selectors: light, a "
            code { "prefers-color-scheme" }
            plain " fallback for visitors without JavaScript, and explicit "
            code { "[data-theme=\"dark\"]" }
            plain "."
          end
          li do
            plain "Variables beginning with "
            code { "--_nk-" }
            plain " are private component internals. Do not override them or edit the generated stylesheet."
          end
        end
        p do
          plain "Use the "
          a(href: gallery_customize_path) { "Customizer" }
          plain " to preview accent colors, custom brand ramps, neutral scales, radii, density, "
          plain "and typography, then copy the generated CSS. See the "
          a(href: "#{GITHUB_URL}/blob/main/docs/customization.md") { "customization guide" }
          plain " for the full token reference."
        end
      end
    end

    def elsewhere
      topic("elsewhere", "Where to go next") do
        ul do
          li do
            a(href: gallery_customize_path) { "Customizer" }
            plain ": preview theme tokens and brand ramps, then copy the CSS."
          end
          li do
            a(href: SITE_URL) { "nitrokit.dev" }
            plain ": overview and quick install."
          end
          li do
            a(href: GITHUB_URL) { "GitHub repository" }
            plain ": source code, guides, and open-source Rails workflow patterns."
          end
          li do
            plain "The "
            a(href: gallery_agent_guide_path) { "agent guide" }
            plain " and "
            a(href: "/llms.txt") { "/llms.txt" }
            plain ": the same system written for coding agents."
          end
        end
      end
    end

    def topic(slug, title, &block)
      section(aria: { labelledby: slug }, data: { gallery: "guide-topic" }) do
        h2(id: slug) { title }
        yield
      end
    end
  end
end
