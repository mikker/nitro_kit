# frozen_string_literal: true

class Settings::AccountDeletionsController < Settings::BaseController
  before_action :ensure_account_deletion_allowed

  def show
    render_deletion AccountSettings::AccountClosure.new(user: Current.user)
  end

  def destroy
    closure = AccountSettings::AccountClosure.new(user: Current.user, **deletion_params)

    if closure.save
      Current.session = nil
      cookies.delete(:session_id)
      reset_session
      redirect_to new_session_path, status: :see_other, notice: "Your account was deleted."
    else
      render_deletion closure, status: :unprocessable_entity
    end
  end

  private
    def deletion_params
      params.expect(account_deletion: %i[current_password confirmation]).to_h.symbolize_keys
    end

    def ensure_account_deletion_allowed
      head :forbidden unless account_deletion_allowed?
    end

    def render_deletion(closure, status: :ok)
      render_settings UI::AccountSettings::AccountDeletion.new(closure), status:
    end
end
