class SeatPriceBand < ApplicationRecord
  belongs_to :seat
  belongs_to :performance
  belongs_to :price_band

  validates :seat_id, uniqueness: {
    scope: :performance_id,
    message: "Already has a price band assigned for this performance"
  }
end
