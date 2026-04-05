require 'rails_helper'

RSpec.describe BookingSeat, type: :model do

  # ── associations ──────────────────────────────────────────────────────────────

  describe 'associations' do
    it { is_expected.to belong_to(:booking) }
    it { is_expected.to belong_to(:seat) }
    it { is_expected.to belong_to(:price_band) }
  end

  # ── validations ───────────────────────────────────────────────────────────────

  describe 'validations' do
    subject { build(:booking_seat) }

    it { is_expected.to validate_presence_of(:price_paid) }
    it { is_expected.to validate_numericality_of(:price_paid).is_greater_than_or_equal_to(0) }

    it 'is invalid with a negative price_paid' do
      bs = build(:booking_seat, price_paid: -1)
      expect(bs).not_to be_valid
      expect(bs.errors[:price_paid]).to be_present
    end

    it 'is valid with a price_paid of zero (free seat)' do
      bs = build(:booking_seat, price_paid: 0)
      expect(bs).to be_valid
    end

    describe 'uniqueness of seat per booking' do
      it 'is invalid when the same seat is added to the same booking twice' do
        existing = create(:booking_seat)
        duplicate = build(:booking_seat,
          booking: existing.booking,
          seat:    existing.seat
        )
        expect(duplicate).not_to be_valid
        expect(duplicate.errors[:seat_id]).to be_present
      end

      it 'allows the same seat to appear in different bookings' do
        seat         = create(:seat, section: create(:section, venue: create(:venue)))
        booking_one  = create(:booking)
        booking_two  = create(:booking)
        price_band   = create(:price_band, performance: booking_one.performance)
        price_band_2 = create(:price_band, performance: booking_two.performance)

        bs_one = create(:booking_seat, booking: booking_one, seat: seat, price_band: price_band)
        bs_two = build(:booking_seat,  booking: booking_two, seat: seat, price_band: price_band_2)

        expect(bs_two).to be_valid
      end
    end
  end

  # ── factory ───────────────────────────────────────────────────────────────────

  describe 'factory' do
    it 'has a valid default factory' do
      expect(build(:booking_seat)).to be_valid
    end
  end

  # ── price_paid snapshot ───────────────────────────────────────────────────────

  describe 'price_paid is a snapshot' do
    it 'stores the price at the time of booking' do
      price_band  = create(:price_band, price: 45.00,
        performance: create(:performance,
          show:  create(:show),
          venue: create(:venue),
          performance_datetime: Time.new(2026, 6, 10, 19, 30),
          doors_open_datetime:  Time.new(2026, 6, 10, 18, 30)
        )
      )
      booking_seat = create(:booking_seat, price_band: price_band, price_paid: 45.00)

      # Simulate price band changing after booking
      price_band.update!(price: 60.00)

      # price_paid on the booking_seat should remain unchanged
      expect(booking_seat.reload.price_paid).to eq(45.00)
    end
  end

  # ── booking destruction ───────────────────────────────────────────────────────

  describe 'when booking is destroyed' do
    it 'is destroyed along with the booking' do
      booking_seat = create(:booking_seat)
      expect { booking_seat.booking.destroy }
        .to change(BookingSeat, :count).by(-1)
    end
  end
end
