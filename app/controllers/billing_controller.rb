class BillingController < ApplicationController
  before_action :require_login!

  PLANS = [
    { id: 'free', name: 'Free', price: '$0', limit: '1,000', features: ['1,000 compilations/month', 'Showcase access', 'Community support'] },
    { id: 'pro', name: 'Pro', price: '$19', period: '/mo', limit: '50,000', features: ['50,000 compilations/month', 'Email support', 'Priority rendering'] },
    { id: 'team', name: 'Team', price: '$79', period: '/mo', limit: '500,000', features: ['500,000 compilations/month', 'Team API keys', 'Dedicated support'] }
  ].freeze

  def index
    @plans = PLANS
  end

  # POST /billing/checkout — create a Stripe Checkout session for the chosen plan.
  # Downgrading to free is applied immediately (no Stripe session needed).
  def checkout
    plan = params[:plan]

    if plan == 'free'
      current_user.update!(plan: 'free', subscription_status: 'canceled')
      return redirect_to billing_path, notice: 'Switched to Free.'
    end

    price_id = stripe_price_id_for(plan)
    unless price_id
      return redirect_to billing_path, alert: 'Stripe is not configured for that plan yet.'
    end

    session = ::Stripe::Checkout::Session.create(
      customer: stripe_customer_id,
      mode: 'subscription',
      line_items: [{ price: price_id, quantity: 1 }],
      success_url: "#{app_host}/billing?session_id={CHECKOUT_SESSION_ID}",
      cancel_url: "#{app_host}/billing",
      metadata: { user_id: current_user.id, plan: plan }
    )
    redirect_to session.url, allow_other_host: true
  end

  # POST /billing/portal — open the Stripe billing portal.
  def portal
    raise unless current_user.stripe_customer_id

    session = ::Stripe::BillingPortal::Session.create(
      customer: current_user.stripe_customer_id,
      return_url: "#{app_host}/billing"
    )
    redirect_to session.url, allow_other_host: true
  end

  private

  def stripe_price_id_for(plan)
    case plan
    when 'pro' then ENV['STRIPE_PRICE_PRO']
    when 'team' then ENV['STRIPE_PRICE_TEAM']
    end
  end

  def stripe_customer_id
    if current_user.stripe_customer_id.blank?
      customer = ::Stripe::Customer.create(email: current_user.email, name: current_user.name, metadata: { user_id: current_user.id })
      current_user.update!(stripe_customer_id: customer.id)
    end
    current_user.stripe_customer_id
  end

  def app_host
    ENV.fetch('APP_HOST', "http://#{request.host}")
  end
end
