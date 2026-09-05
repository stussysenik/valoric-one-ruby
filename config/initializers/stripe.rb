# Configure Stripe from ENV. No-op if keys are absent (e.g. local dev).
if ENV['STRIPE_SECRET_KEY'].present?
  Stripe.api_key = ENV['STRIPE_SECRET_KEY']
end

Stripe.api_version = '2024-06-20'
