require "test_helper"
require "json"
require "yaml"

class AgentGuidanceTest < ActiveSupport::TestCase
  ROOT = NitroKit::Engine.root
  PLUGIN_ROOT = ROOT.join("plugins/nitro-kit")
  PATTERNS = %w[
    destructive_action
    flash_and_toast
    inline_edit
    queryable_collection
    resource_form
  ].freeze
  FLOW_PATTERNS = %w[
    account-settings
    application-shell
    authentication
    crud-resource
    file-uploads
    nitro-kit-1-upgrade
    onboarding
    subscription-billing
    team-management
    webhook-deliveries
  ].freeze
  SKILLS = %w[nitro-kit-hotwire nitro-kit-rails nitro-kit-ui].freeze

  test "ships version-matched agent guidance and recipes in the gem" do
    specification = Gem::Specification.load(ROOT.join("nitro_kit.gemspec").to_s)

    assert_includes specification.files, "docs/agent_guide.md"
    assert_includes specification.files, "docs/browser_support.md"
    assert_includes specification.files, "docs/hotwire.md"
    assert_includes specification.files, "docs/initialization_prompt.md"
    assert_includes specification.files, "docs/rails_conventions.md"
    assert_includes specification.files, ".agents/plugins/marketplace.json"
    assert_includes specification.files, "plugins/nitro-kit/.codex-plugin/plugin.json"
    PATTERNS.each do |pattern|
      assert_includes specification.files, "docs/patterns/#{pattern}.md"
    end
    assert_includes specification.files, "patterns/README.md"
    FLOW_PATTERNS.each do |pattern|
      assert_includes specification.files, "patterns/#{pattern}/pattern.md"
    end
    SKILLS.each do |skill|
      assert_includes specification.files, "plugins/nitro-kit/skills/#{skill}/SKILL.md"
    end
  end

  test "publishes one consumer plugin with Rails UI and Hotwire skills" do
    manifest = JSON.parse(PLUGIN_ROOT.join(".codex-plugin/plugin.json").read)
    marketplace = JSON.parse(ROOT.join(".agents/plugins/marketplace.json").read)
    plugin = marketplace.fetch("plugins").sole

    assert_equal "nitro-kit", manifest.fetch("name")
    assert_equal "./skills/", manifest.fetch("skills")
    assert_equal SKILLS, PLUGIN_ROOT.join("skills").children.select(&:directory?).map(&:basename).map(&:to_s).sort
    refute SKILLS.any? { |skill| skill.include?("contribut") }
    assert_equal "nitro-kit", plugin.fetch("name")
    assert_equal "./plugins/nitro-kit", plugin.dig("source", "path")
  end

  test "skills resolve the installed gem before using its contract" do
    SKILLS.each do |skill|
      instructions = PLUGIN_ROOT.join("skills", skill, "SKILL.md").read

      assert_includes instructions, "bundle show nitro_kit"
      assert_includes instructions, "docs/agent_guide.md"
      assert_includes instructions, "installed"
      assert_includes instructions, "2"
      refute_includes instructions, "TODO"
    end
  end

  test "migration guidance preserves unsupported application controls" do
    guide = ROOT.join("docs/agent_guide.md").read
    migration = ROOT.join("docs/migration_1_to_2.md").read

    assert_includes guide, "migration_1_to_2.md"
    assert_match(/genuine semantic\s+and behavioral equivalent/, migration)
    assert_match(/application-owned\s+Rails and semantic\s+HTML/, migration)
    assert_match(/copied\s+Nitro Kit 1\.x source/, migration)
  end

  test "application guidance prefers full-stack Phlex only for greenfield applications" do
    guidance = [
      ROOT.join("docs/agent_guide.md"),
      ROOT.join("docs/initialization_prompt.md")
    ]

    guidance.each do |path|
      instructions = path.read

      assert_includes instructions, "bin/rails generate phlex:install"
      assert_includes instructions, "application layout"
      assert_match(/reusable\s+UI/, instructions)
      assert_match(/established\s+application/, instructions)
      assert_includes instructions, "application-wide migration"
      assert_match(/explicitly\s+authorized/, instructions)
    end
  end

  test "installation and migration docs use the current RubyGems prerelease" do
    [ "README.md", "docs/rails_integration.md", "docs/migration_1_to_2.md" ].each do |name|
      guidance = ROOT.join(name).read

      assert_includes guidance, 'gem "nitro_kit", "2.0.0.beta.3"'
      assert_match(/bundle update nitro_kit/, guidance)
      assert_match(/review the\s+changelog/i, guidance)
      assert_includes guidance, "Gemfile.lock"
      assert_match(/released gem/i, guidance)
      assert_match(/prerelease/i, guidance)
      refute_includes guidance, 'git: "https://github.com/mikker/nitro_kit.git"'
      refute_includes guidance, "REPLACE_WITH_FULL_REVIEWED_COMMIT_SHA"
    end
  end

  test "Hotwire recipes preserve the shared response grammar" do
    resource_form = ROOT.join("docs/patterns/resource_form.md").read
    destructive_action = ROOT.join("docs/patterns/destructive_action.md").read
    queryable_collection = ROOT.join("docs/patterns/queryable_collection.md").read
    flash_and_toast = ROOT.join("docs/patterns/flash_and_toast.md").read

    assert_includes resource_form, "status: :unprocessable_entity"
    assert_includes resource_form, "status: :see_other"
    assert_includes destructive_action, "NitroKit::Dialog"
    refute_includes destructive_action, "data: { turbo_confirm:"
    assert_includes destructive_action, "member removal"
    assert_includes destructive_action, "invitation revocation"
    assert_includes destructive_action, "dialog.close_button"
    assert_includes queryable_collection, "NitroKit::Table"
    assert_includes queryable_collection, "Turbo Drive"
    assert_includes queryable_collection, "default caching"
    assert_includes queryable_collection, "When a frame is useful"
    assert_includes flash_and_toast, "NitroKit::Toast::FlashMessages"
  end

  test "agent task corpus points only to shipped references and skills" do
    tasks = YAML.safe_load_file(ROOT.join("test/agent_tasks.yml"))

    assert_equal 5, tasks.size
    tasks.each do |task|
      assert task.fetch("prompt").present?
      assert task.fetch("expectations").many?
      task.fetch("skills").each { |skill| assert_includes SKILLS, skill }
      task.fetch("references").each { |path| assert ROOT.join(path).file?, path }
    end
  end
end
