class Session < ApplicationRecord
  self.primary_key = 'jti'

  before_validation :set_jti, on: :create  # ← before_validation not before_create

  validates :jti,        presence: true, uniqueness: true
  validates :expires_at, presence: true
  validate  :data_must_be_hash  # ← custom validator instead of presence

  scope :active,  -> { where('expires_at > ?', Time.current) }
  scope :expired, -> { where('expires_at <= ?', Time.current) }

  def expired?
    expires_at <= Time.current
  end

  def active?
    !expired?
  end

  def touch_last_seen!
    update!(last_seen_at: Time.current)
  end

  private

  def set_jti
    self.jti ||= SecureRandom.uuid
  end

  def data_must_be_hash
    errors.add(:data, "can't be blank") if data.nil?
  end
end