# frozen_string_literal: true

class ApiToken < ApplicationRecord
  belongs_to :user

  has_secure_token :token

  validates :name, presence: true, length: { maximum: 100 }
  validates :token, presence: true, uniqueness: true

  scope :active, -> { where("expires_at IS NULL OR expires_at > ?", Time.current) }
  scope :expired, -> { where("expires_at IS NOT NULL AND expires_at <= ?", Time.current) }

  def expired?
    expires_at.present? && expires_at <= Time.current
  end

  def touch_last_used!
    update_column(:last_used_at, Time.current)
  end
end
