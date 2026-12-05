module Gallery
  class Home < Page
    private

    def page_template
      render NitroKit::PageHeader.new(
        eyebrow: "Nitro Kit for Rails",
        title: "Nitro Kit",
        description: "Nitro Kit is a set of Phlex UI components for Rails, composed in Ruby. " \
          "This gallery is the test bed and the reference a coding agent reads.",
        data: { gallery: "page-header" }
      )

      render NitroKit::Typeset.new(data: { gallery: "introduction" }) do
        section(aria: { labelledby: "nitro-kit-gallery" }) do
          h2(id: "nitro-kit-gallery") { "What this is" }
          p do
            "Every gem-owned component appears here across its variants, sizes, and states, " \
              "driven by the same catalog the test suite runs against."
          end
          p do
            plain "Installation and overview links live at "
            a(href: HumanGuide::SITE_URL) { "nitrokit.dev" }
            plain ", and the full docs and workflow patterns live in the "
            a(href: HumanGuide::GITHUB_URL) { "GitHub repository" }
            plain "."
          end
        end

        section(aria: { labelledby: "nitro-kit-surfaces" }) do
          h2(id: "nitro-kit-surfaces") { "What is in here" }
          ul do
            li do
              plain "The "
              a(href: gallery_agent_guide_path) { "agent guide" }
              plain " covers the composition model, the system rules, and what the API rejects. "
              plain "It is also served as plain text at "
              a(href: "/llms.txt") { "/llms.txt" }
              plain "."
            end
            li do
              plain "The "
              a(href: gallery_guide_path) { "human guide" }
              plain " explains how to read a component page, what the compositions are, and how "
              plain "theming works."
            end
            li do
              plain "The "
              a(href: gallery_customize_path) { "Customizer" }
              plain " previews theme tokens and custom brand ramps in a live workspace and exports "
              plain "copyable CSS."
            end
            li do
              plain "Component pages show one component at a time with copyable Ruby examples, "
              plain "its option contract, its patterns, and the system rules."
            end
            li do
              plain "Compositions are executable full-screen tests built from Nitro components "
              plain "across their real states."
            end
          end
        end

        section(aria: { labelledby: "nitro-kit-idea" }) do
          h2(id: "nitro-kit-idea") { "The idea" }
          p do
            "Nitro Kit owns the reusable parts: component markup, plain CSS, and small Stimulus " \
              "controllers where native HTML falls short. Your app themes it with CSS custom " \
              "properties and keeps all product logic in its own code."
          end
          ul do
            li do
              "Compose in Ruby. APIs validate their keywords and values, so a bad option raises " \
                "ArgumentError instead of rendering broken HTML."
            end
            li do
              "Use the platform first. Rails, native HTML, and CSS come before custom JavaScript."
            end
            li do
              "Keep ownership clear. Nitro Kit owns the reusable UI. Your app owns its data, " \
                "routes, authorization, and product logic."
            end
            li do
              "Build up from small parts. Components combine into sections and full application layouts."
            end
          end
        end
      end
    end
  end
end
