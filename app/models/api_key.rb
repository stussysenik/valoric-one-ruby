class ApiKey < ApplicationRecord
  belongs_to :user

  validates :name, presence: true

  before_create :generate_token

  def touch_last_used!
    update_column(:last_used_at, Time.current)
  end

  private

  def generate_token
    self.token = "box_#{SecureRandom.hex(24)}"
  end
end
