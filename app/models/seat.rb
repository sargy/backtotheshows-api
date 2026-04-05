class Seat < ApplicationRecord
  belongs_to :section

  has_one :venue, through: :section

  has_many :seat_price_bands, dependent: :destroy
  has_many :price_bands,      through: :seat_price_bands
  has_many :seat_availabilities, dependent: :destroy
  has_many :booking_seats, dependent: :destroy

  validates :row_label,   presence: true
  validates :seat_number, presence: true,
                          numericality: { only_integer: true, greater_than: 0 }
  validates :is_accessible,      inclusion: { in: [true, false] }
  validates :has_restricted_view, inclusion: { in: [true, false] }

  def label
    "#{row_label}#{seat_number}"
  end
end
