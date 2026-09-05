class WebhooksController < ActionController::API
  # Stripe webhook endpoint. Verifies the signature and updates subscription state.
  def stripe
    payload = request.body.read
    sig = request.env['HTTP_STRIPE_SIGNATURE']
    endpoint_secret = ENV['STRIPE_WEBHOOK_SECRET']

    begin
      event = ::Stripe::Webhook.construct_event(payload, sig, endpoint_secret)
    rescue JSON::ParserError
      return head :bad_request
    rescue ::Stripe::SignatureVerificationError
      return head :bad_request
    end

    case event.type
    when 'checkout.session.completed'
      handle_checkout_completed(event.data.object)
    when 'customer.subscription.updated', 'customer.subscription.created'
      handle_subscription_changed(event.data.object)
    when 'customer.subscription.deleted'
      handle_subscription_deleted(event.data.object)
    end

    head :ok
  end

  private

  def handle_checkout_completed(session)
    user = User.find_by(id: session.metadata&.user_id)
    return unless user
    user.update!(
      stripe_subscription_id: session.subscription,
      subscription_status: 'active'
    )
    # Plan is set on the subscription.created/updated event where we have items.
  end

  def handle_subscription_changed(subscription)
    customer = User.find_by(stripe_customer_id: subscription.customer)
    return unless customer

    price_id = subscription.items.data.first&.price&.id
    plan = plan_for_price(price_id) || customer.plan
    customer.update!(
      plan: plan,
      stripe_subscription_id: subscription.id,
      subscription_status: subscription.status
    )
  end

  def handle_subscription_deleted(subscription)
    customer = User.find_by(stripe_customer_id: subscription.customer)
    return unless customer
    customer.update!(plan: 'free', subscription_status: 'canceled')
  end

  def plan_for_price(price_id)
    return 'pro' if price_id == ENV['STRIPE_PRICE_PRO']
    return 'team' if price_id == ENV['STRIPE_PRICE_TEAM']
    nil
  end
end
