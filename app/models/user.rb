class User < ApplicationRecord
  has_secure_password

  has_many :api_keys, dependent: :destroy
  has_many :compilations, dependent: :destroy

  validates :email, presence: true, uniqueness: { case_sensitive: false },
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :plan, inclusion: { in: %w[free pro team] }

  before_save :downcase_email

  # Plan limits (compilations per monthly period).
  LIMITS = {
    'free' => 1_000,
    'pro'  => 50_000,
    'team' => 500_000
  }.freeze

  def limit
    LIMITS[plan] || 0
  end

  def over_limit?
    return false if limit.zero?
    period_compilations_count >= limit
  end

  def default_api_key
    api_keys.order(:created_at).first
  end

  def track_compilation!
    reset_period_if_needed
    increment!(:period_compilations_count)
    increment!(:compilations_count)
  end

  def reset_period_if_needed
    update!(period_reset_at: Time.current, period_compilations_count: 0) if period_reset_at.nil? || period_reset_at.before?(Time.current.beginning_of_month)
  end

  def remaining
    [limit - period_compilations_count, 0].max
  end

  private

  def downcase_email
    self.email = email.downcase
  end
end
