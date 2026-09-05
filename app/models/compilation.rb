class Compilation < ApplicationRecord
  belongs_to :user
  belongs_to :api_key, optional: true

  validates :kind, inclusion: { in: %w[api showcase] }
end
