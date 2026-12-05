# frozen_string_literal: true

class Onboarding < ApplicationRecord
  BRANCHES = %w[company personal].freeze
  INVITATION_DECISIONS = %w[pending planned skipped].freeze
  TEAM_SIZES = [ 1, 5, 20, 50 ].freeze
  PRIMARY_USES = %w[projects clients personal].freeze
  MAX_INVITEES = 20
  STEP_TITLES = {
    branch: "Setup type",
    details: "Workspace details",
    invitations: "Invite teammates",
    review: "Review"
  }.freeze

  belongs_to :team
  belongs_to :started_by, class_name: "User"
  has_one :completion, dependent: :destroy

  validates :team_id, uniqueness: true
  validates :branch, inclusion: { in: BRANCHES }, allow_nil: true
  validates :invitation_decision, inclusion: { in: INVITATION_DECISIONS }
  validates :workspace_name, presence: true, on: %i[company_details personal_details]
  validates :team_size, inclusion: { in: TEAM_SIZES }, on: :company_details
  validates :primary_use, inclusion: { in: PRIMARY_USES }, on: :personal_details
  validate :validate_invitation_plan, on: :invitations
  validate :validate_completion, on: :completion

  def step
    return :finished if finished?
    return :branch if branch_in_database.blank?
    return :details if details_completed_at_in_database.blank?
    return :invitations if company? && invitation_decision_in_database == "pending"

    :review
  end

  def steps
    return [ :branch ] if branch_in_database.blank?

    company? ? %i[branch details invitations review] : %i[branch details review]
  end

  def finished?
    completion&.persisted? || false
  end

  def unfinished?
    !finished?
  end

  def company?
    branch_in_database == "company"
  end

  def personal?
    branch_in_database == "personal"
  end

  def choose_branch(value)
    transition_from(:branch) do
      self.branch = value
      valid?(:branch) && save!(validate: false)
    end
  end

  def save_details(attributes)
    transition_from(:details) do
      allowed = company? ? %i[workspace_name team_size] : %i[workspace_name primary_use]
      assign_attributes(attributes.slice(*allowed))
      context = company? ? :company_details : :personal_details
      next false unless valid?(context)

      self.details_completed_at = Time.current
      save!(validate: false)
    end
  end

  def save_invitation_plan(decision:, invitee_list:)
    transition_from(:invitations) do
      self.invitation_decision = decision
      self.invitee_list = decision == "skipped" ? "" : invitee_list
      valid?(:invitations) && save!(validate: false)
    end
  end

  def invitee_list
    invitee_emails.to_a.join("\n")
  end

  def invitee_list=(value)
    self.invitee_emails = value.to_s.lines.map { _1.strip.downcase }.reject(&:blank?).uniq
  end

  def finish!(completed_by:)
    completed = with_lock do
      existing_completion = Onboarding::Completion.find_by(onboarding_id: id)
      next existing_completion if existing_completion
      unless step == :review && valid?(:completion)
        errors.add(:base, "Complete every onboarding step before finishing")
        next false
      end

      team.update!(name: workspace_name)
      invitations = create_pending_invitations!
      create_completion!(completed_by:).tap do |completion|
        invitations.each do |invitation|
          completion.invitation_deliveries.create!(invitation:)
        end
      end
    end

    completed.enqueue_pending_invitations if completed
    completed
  end

  private
    def transition_from(expected_step)
      restore_attributes if has_changes_to_save?

      with_lock do
        errors.clear
        unless step == expected_step
          errors.add(:base, "This onboarding step is no longer current")
          next false
        end

        yield
      end
    end

    def validate_invitation_plan
      unless %w[planned skipped].include?(invitation_decision)
        errors.add(:invitation_decision, "must continue or skip")
      end
      if invitation_decision == "planned" && invitee_emails.to_a.empty?
        errors.add(:invitee_list, "must include at least one address or skip for now")
      end
      if invitee_emails.to_a.size > MAX_INVITEES
        errors.add(:invitee_list, "cannot contain more than #{MAX_INVITEES} addresses")
      end

      invitee_emails.to_a.each do |email|
        errors.add(:invitee_list, "contains an invalid address") unless URI::MailTo::EMAIL_REGEXP.match?(email)
        errors.add(:invitee_list, "cannot include your own address") if email.casecmp?(started_by.team_email.to_s)
        errors.add(:invitee_list, "already belongs to this team") if team.users.any? { _1.team_email.to_s.casecmp?(email) }
      end
    end

    def validate_completion
      errors.add(:workspace_name, :blank) if workspace_name.blank?
      if company?
        errors.add(:team_size, :inclusion) unless TEAM_SIZES.include?(team_size)
        validate_invitation_plan
      elsif personal?
        errors.add(:primary_use, :inclusion) unless PRIMARY_USES.include?(primary_use)
      else
        errors.add(:branch, :inclusion)
      end
    end

    def create_pending_invitations!
      return [] unless invitation_decision == "planned"

      invitee_emails.filter_map do |email|
        invitation = team.invitations.find_or_initialize_by(email:)
        next if invitation.persisted?

        invitation.invited_by = started_by
        invitation.save!
        invitation
      end
    end
end
