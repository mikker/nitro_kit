# frozen_string_literal: true

class BillingController < Billing::BaseController
  def show
    render_billing UI::Billing::Show.new(
      subscription: Current.team.billing_subscription,
      plans: Billing::Plan.all,
      notice: flash[:notice],
      alert: checkout_canceled? ? "Checkout canceled. Nothing was charged." : flash[:alert]
    )
  end

  private
    def checkout_canceled?
      params[:checkout] == "canceled"
    end
end
