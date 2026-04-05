class SeatAvailability < ApplicationRecord
  belongs_to :seat
  belongs_to :performance

  STATUSES = %w[available held sold unavailable].freeze

  validates :status, presence: true,
                     inclusion: { in: STATUSES, message: "'%{value}' is not a valid status" }

  validates :seat_id, uniqueness: {
    scope:   :performance_id,
    message: 'already has an availability record for this performance'
  }

  validates :held_until,         presence: true, if: :held?
  validates :held_by_session_id, presence: true, if: :held?

  scope :available,     -> { where(status: 'available') }
  scope :held,          -> { where(status: 'held') }
  scope :sold,          -> { where(status: 'sold') }
  scope :unavailable,   -> { where(status: 'unavailable') }
  scope :expired_holds, -> { held.where('held_until < ?', Time.current) }
  scope :active_holds,  -> { held.where('held_until >= ?', Time.current) }

  def available?
    status == 'available'
  end

  def held?
    status == 'held'
  end

  def sold?
    status == 'sold'
  end

  def unavailable?
    status == 'unavailable'
  end

  def expired?
    held? && held_until.present? && held_until < Time.current
  end

  def active_hold?
    held? && held_until.present? && held_until >= Time.current
  end

  def held_by?(session_jti)
    held? && held_by_session_id == session_jti
  end

  def place_hold!(session_jti, duration_minutes: 15)
    update!(
      status:             'held',
      held_until:         duration_minutes.minutes.from_now,
      held_by_session_id: session_jti
    )
  end

  def release_hold!
    update!(
      status:             'available',
      held_until:         nil,
      held_by_session_id: nil
    )
  end

  def mark_sold!
    update!(
      status:             'sold',
      held_until:         nil,
      held_by_session_id: nil
    )
  end
end
