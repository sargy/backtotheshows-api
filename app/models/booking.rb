class Booking < ApplicationRecord
  belongs_to :customer
  belongs_to :performance

  has_many :booking_seats, dependent: :destroy
  has_many :seats,         through: :booking_seats
  has_many :payments,      dependent: :destroy
  
  STATUSES         = %w[pending confirmed cancelled].freeze
  DELIVERY_METHODS = %w[email print collect].freeze

  before_validation :set_booking_reference, on: :create
  before_validation :set_booked_at, on: :create

  validates :booking_reference, presence: true, uniqueness: true
  validates :booking_status,    presence: true,
                                inclusion: { in: STATUSES }
  validates :delivery_method,   presence: true,
                                inclusion: { in: DELIVERY_METHODS }
  validates :total_amount,      presence: true,
                                numericality: { greater_than_or_equal_to: 0 }
  validates :booked_at,         presence: true

  scope :pending,   -> { where(booking_status: 'pending') }
  scope :confirmed, -> { where(booking_status: 'confirmed') }
  scope :cancelled, -> { where(booking_status: 'cancelled') }

  def pending?
    booking_status == 'pending'
  end

  def confirmed?
    booking_status == 'confirmed'
  end

  def cancelled?
    booking_status == 'cancelled'
  end

  def confirm!
    update!(booking_status: 'confirmed')
  end

  def cancel!
    update!(booking_status: 'cancelled')
  end

  private

  def set_booking_reference
    self.booking_reference ||= generate_booking_reference
  end

  def set_booked_at
    self.booked_at ||= Time.current
  end

  def generate_booking_reference
    loop do
      ref = "BTS-#{SecureRandom.alphanumeric(8).upcase}"
      break ref unless Booking.exists?(booking_reference: ref)
    end
  end
end
