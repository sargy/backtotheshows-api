class Performance < ApplicationRecord
  belongs_to :show
  belongs_to :venue

  has_many :price_bands,     dependent: :destroy
  has_many :seat_price_bands, dependent: :destroy
  has_many :seats,            through: :seat_price_bands
  has_many :seat_availabilities, dependent: :destroy
  has_many :bookings, dependent: :destroy

  STATUSES = %w[scheduled cancelled sold_out].freeze

  validates :performance_datetime, presence: true
  validates :doors_open_datetime,  presence: true
  validates :status,               presence: true,
                                   inclusion: { in: STATUSES }

  validate :doors_open_before_performance

  private

  def doors_open_before_performance
    return unless doors_open_datetime && performance_datetime
    if doors_open_datetime >= performance_datetime
      errors.add(:doors_open_datetime, "must be before the performance start time")
    end
  end
end
