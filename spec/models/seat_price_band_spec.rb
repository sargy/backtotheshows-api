require 'rails_helper'

RSpec.describe SeatPriceBand, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:seat) }
    it { is_expected.to belong_to(:performance) }
    it { is_expected.to belong_to(:price_band) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(create(:seat_price_band)).to be_valid
    end
  end

  describe 'uniqueness constraint' do
    it 'prevents the same seat being assigned two price bands for the same performance' do
      existing = create(:seat_price_band)

      duplicate = build(:seat_price_band,
        seat:        existing.seat,
        performance: existing.performance,
        price_band:  existing.price_band
      )

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:seat_id]).to be_present
    end

    it 'allows the same seat to have price bands for different performances' do
      venue    = create(:venue)
      show     = create(:show)
      section  = create(:section, venue: venue)
      seat     = create(:seat, section: section)

      perf_one = create(:performance, show: show, venue: venue,
        performance_datetime: Time.new(2026, 6, 10, 19, 30),
        doors_open_datetime:  Time.new(2026, 6, 10, 18, 30))
      perf_two = create(:performance, show: show, venue: venue,
        performance_datetime: Time.new(2026, 6, 11, 19, 30),
        doors_open_datetime:  Time.new(2026, 6, 11, 18, 30))

      band_one = create(:price_band, performance: perf_one)
      band_two = create(:price_band, performance: perf_two)

      spb_one = create(:seat_price_band, seat: seat, performance: perf_one, price_band: band_one)
      spb_two = build(:seat_price_band, seat: seat, performance: perf_two, price_band: band_two)

      expect(spb_two).to be_valid
    end
  end
end
