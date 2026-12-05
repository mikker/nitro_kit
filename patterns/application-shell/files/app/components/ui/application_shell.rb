# frozen_string_literal: true

module UI
  class ApplicationShell < Phlex::HTML
    include Phlex::Rails::Helpers::Routes

    PRODUCT_NAME = "Racecamp"

    def initialize(
      title:,
      current:,
      actions: [],
      back: nil,
      layout: :sidebar,
      collapsible: false,
      product_name: PRODUCT_NAME,
      logo_url: nil,
      workspace: nil,
      identity: nil,
      navigation: nil
    )
      @title = title
      @current = current
      @actions = actions
      @back = back
      @layout = layout
      @collapsible = collapsible
      @product_name = product_name
      @logo_url = logo_url
      @workspace = workspace
      @identity = identity
      @navigation = navigation
    end

    def view_template(&content)
      raise ArgumentError, "ApplicationShell requires page content" unless content

      resolve_defaults

      render NitroKit::AppShell.new(
        id: "application-shell",
        layout: @layout,
        collapsible: @collapsible,
        data: { ui: "application-shell" }
      ) do |shell|
        shell.brand { render_brand } unless sidebar?
        shell.navigation { render_navigation }
        shell.topbar { render_toolbar } if sidebar?
        shell.main { render_main(content) }
      end
    end

    private

    def resolve_defaults
      @navigation ||= [
        { key: :projects, label: "Projects", href: projects_path, icon: :folder },
        { key: :team, label: "Team", href: teams_path, icon: :users }
      ]
      @workspace ||= { name: Current.team.name, href: teams_path }
      @identity ||= {
        name: Current.user.team_display_name,
        detail: Current.user.team_email
      }
    end

    def render_navigation
      render NitroKit::AppNavigation.new(id: "application-navigation", label: "Primary navigation") do |navigation|
        navigation.header do
          render_brand
          render_workspace_switcher
        end
        navigation.body { render_navigation_items(navigation) }
        navigation.footer do
          render_command_palette
          render_identity
        end
      end
    end

    def render_brand
      if @logo_url
        img(src: @logo_url, alt: @product_name, width: 132, height: 28, data: { ui: "application-logo" })
      else
        strong { @product_name }
      end
    end

    def render_workspace_switcher
      render NitroKit::Dropdown.new(id: "application-workspace-switcher") do |dropdown|
        dropdown.trigger(
          @workspace.fetch(:name),
          icon_end: :chevrons_up_down,
          size: :md
        )
        dropdown.title("Workspace")
        dropdown.item(@workspace.fetch(:name), href: @workspace.fetch(:href), icon: :check)
        dropdown.item("Manage teams", href: @workspace.fetch(:href), icon: :settings)
      end
    end

    def render_navigation_items(navigation)
      @navigation.each do |item|
        navigation.item(
          item.fetch(:label),
          href: item.fetch(:href),
          icon: item[:icon],
          badge: item[:badge],
          current: item.fetch(:key) == @current
        )
      end
    end

    def render_identity
      render NitroKit::Dropdown.new(id: "application-account-menu", placement: sidebar? ? :top_start : :bottom_end,
                                    data: { ui: "account-menu" }) do |menu|
        menu.trigger(icon_end: :chevrons_up_down, label: @identity.fetch(:name)) do
          span(data: { ui: "account-identity" }) do
            render NitroKit::Avatar.new(src: @identity[:avatar_url], alt: @identity.fetch(:name), size: :xs,
                                        decorative: true)
            span { @identity.fetch(:name) }
          end
        end
        menu.title(@identity.fetch(:detail))
        menu.item("Account", href: @identity.fetch(:account_href, "/settings/profile"), icon: :circle_user)
        menu.item("Settings", href: @identity.fetch(:settings_href, "/settings/preferences"), icon: :settings)
        menu.separator
        menu.item("Sign out", href: @identity.fetch(:sign_out_href, "/session"), icon: :log_out,
                              data: { turbo_method: :delete })
      end
    end

    def render_command_palette
      render NitroKit::CommandPalette.new(
        id: "application-command-palette",
        label: "Search #{@product_name}",
        placeholder: "Search #{@product_name}…"
      ) do |palette|
        @navigation.each do |item|
          palette.destination("Go to #{item.fetch(:label)}", href: item.fetch(:href))
        end
      end
    end

    def render_toolbar
      render NitroKit::Toolbar.new(id: "application-toolbar") do |toolbar|
        toolbar.leading do
          render_back if @back
          h1 { @title }
        end
        toolbar.trailing { render_actions } if @actions.any?
      end
    end

    def render_back
      render NitroKit::Button.new(
        "Back",
        href: @back.fetch(:href),
        icon: :arrow_left,
        label: @back.fetch(:label),
        size: :sm
      )
    end

    def render_actions
      @actions.each do |action|
        options = action.dup
        label = options.delete(:label)
        render NitroKit::Button.new(label, size: :sm, **options)
      end
    end

    def render_main(content)
      div(data: { ui: "application-shell-content" }) do
        render_toolbar unless sidebar?
        render(content)
      end
    end

    def sidebar?
      @layout == :sidebar
    end
  end
end
