class PriceBand < ApplicationRecord
  belongs_to :performance

  has_many :seat_price_bands, dependent: :destroy
  has_many :seats,            through: :seat_price_bands
  has_many :booking_seats

  validates :name,     presence: true
  validates :price,    presence: true,
                       numericality: { greater_than_or_equal_to: 0 }
  validates :currency, presence: true
end
