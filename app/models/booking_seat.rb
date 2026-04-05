class BookingSeat < ApplicationRecord
  belongs_to :booking
  belongs_to :seat
  belongs_to :price_band

  validates :price_paid, presence: true,
                         numericality: { greater_than_or_equal_to: 0 }

  validates :seat_id, uniqueness: {
    scope:   :booking_id,
    message: 'has already been added to this booking'
  }
end
