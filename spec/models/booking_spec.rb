require 'rails_helper'

RSpec.describe Booking, type: :model do

  # ── associations ──────────────────────────────────────────────────────────────

  describe 'associations' do
    it { is_expected.to belong_to(:customer) }
    it { is_expected.to belong_to(:performance) }
    it { is_expected.to have_many(:booking_seats).dependent(:destroy) }
    it { is_expected.to have_many(:seats).through(:booking_seats) }
    it { is_expected.to have_many(:payments).dependent(:destroy) }
  end

  # ── validations ───────────────────────────────────────────────────────────────

  describe 'validations' do
    subject { build(:booking) }

    it { is_expected.to validate_presence_of(:booking_reference) }
    it { is_expected.to validate_uniqueness_of(:booking_reference) }
    it { is_expected.to validate_presence_of(:booking_status) }
    it { is_expected.to validate_inclusion_of(:booking_status).in_array(Booking::STATUSES) }
    it { is_expected.to validate_presence_of(:delivery_method) }
    it { is_expected.to validate_inclusion_of(:delivery_method).in_array(Booking::DELIVERY_METHODS) }
    it { is_expected.to validate_presence_of(:total_amount) }
    it { is_expected.to validate_numericality_of(:total_amount).is_greater_than_or_equal_to(0) }
    it { is_expected.to validate_presence_of(:booked_at) }

    it 'is invalid with an unrecognised booking_status' do
      booking = build(:booking, booking_status: 'unknown')
      expect(booking).not_to be_valid
      expect(booking.errors[:booking_status]).to be_present
    end

    it 'is invalid with an unrecognised delivery_method' do
      booking = build(:booking, delivery_method: 'carrier_pigeon')
      expect(booking).not_to be_valid
      expect(booking.errors[:delivery_method]).to be_present
    end

    it 'is invalid with a negative total_amount' do
      booking = build(:booking, total_amount: -1)
      expect(booking).not_to be_valid
    end

    it 'is valid with a total_amount of zero (free booking)' do
      booking = build(:booking, total_amount: 0)
      expect(booking).to be_valid
    end
  end

  # ── factory ───────────────────────────────────────────────────────────────────

  describe 'factory' do
    it 'has a valid default factory' do
      expect(build(:booking)).to be_valid
    end

    it 'has a valid :pending trait' do
      expect(build(:booking, :pending)).to be_valid
    end

    it 'has a valid :confirmed trait' do
      expect(build(:booking, :confirmed)).to be_valid
    end

    it 'has a valid :cancelled trait' do
      expect(build(:booking, :cancelled)).to be_valid
    end

    it 'has a valid :print trait' do
      expect(build(:booking, :print)).to be_valid
    end

    it 'has a valid :collect trait' do
      expect(build(:booking, :collect)).to be_valid
    end
  end

  # ── STATUSES constant ─────────────────────────────────────────────────────────

  describe 'STATUSES' do
    it 'contains the expected statuses' do
      expect(Booking::STATUSES).to contain_exactly('pending', 'confirmed', 'cancelled')
    end
  end

  # ── DELIVERY_METHODS constant ─────────────────────────────────────────────────

  describe 'DELIVERY_METHODS' do
    it 'contains the expected delivery methods' do
      expect(Booking::DELIVERY_METHODS).to contain_exactly('email', 'print', 'collect')
    end
  end

  # ── booking_reference auto generation ─────────────────────────────────────────

  describe 'booking_reference auto generation' do
    it 'generates a booking_reference on create if not provided' do
      booking = create(:booking)
      expect(booking.booking_reference).to be_present
    end

    it 'generates a reference starting with BTS-' do
      booking = create(:booking)
      expect(booking.booking_reference).to start_with('BTS-')
    end

    it 'generates a reference of the correct length' do
      booking = create(:booking)
      # BTS- (4) + 8 alphanumeric chars = 12
      expect(booking.booking_reference.length).to eq(12)
    end

    it 'does not overwrite an explicitly set reference' do
      booking = create(:booking, booking_reference: 'BTS-MYREF123')
      expect(booking.booking_reference).to eq('BTS-MYREF123')
    end

    it 'generates unique references across multiple bookings' do
      references = Array.new(10) { create(:booking).booking_reference }
      expect(references.uniq.length).to eq(10)
    end
  end

  # ── booked_at auto set ────────────────────────────────────────────────────────

  describe 'booked_at auto set' do
    it 'sets booked_at to now on create if not provided' do
      freeze_time do
        booking = create(:booking)
        expect(booking.booked_at).to be_within(1.second).of(Time.current)
      end
    end

    it 'does not overwrite an explicitly set booked_at' do
      specific_time = Time.new(2026, 6, 10, 19, 30, 0)
      booking = create(:booking, booked_at: specific_time)
      expect(booking.booked_at).to be_within(1.second).of(specific_time)
    end
  end

  # ── predicate methods ─────────────────────────────────────────────────────────

  describe '#pending?' do
    it 'returns true when booking_status is pending' do
      expect(build(:booking, :pending).pending?).to be true
    end

    it 'returns false when booking_status is confirmed' do
      expect(build(:booking, :confirmed).pending?).to be false
    end

    it 'returns false when booking_status is cancelled' do
      expect(build(:booking, :cancelled).pending?).to be false
    end
  end

  describe '#confirmed?' do
    it 'returns true when booking_status is confirmed' do
      expect(build(:booking, :confirmed).confirmed?).to be true
    end

    it 'returns false when booking_status is pending' do
      expect(build(:booking, :pending).confirmed?).to be false
    end
  end

  describe '#cancelled?' do
    it 'returns true when booking_status is cancelled' do
      expect(build(:booking, :cancelled).cancelled?).to be true
    end

    it 'returns false when booking_status is pending' do
      expect(build(:booking, :pending).cancelled?).to be false
    end
  end

  # ── state transition methods ──────────────────────────────────────────────────

  describe '#confirm!' do
    let(:booking) { create(:booking, :pending) }

    it 'sets booking_status to confirmed' do
      booking.confirm!
      expect(booking.reload.booking_status).to eq('confirmed')
    end

    it 'persists the change' do
      booking.confirm!
      expect(booking.reload.confirmed?).to be true
    end
  end

  describe '#cancel!' do
    let(:booking) { create(:booking, :pending) }

    it 'sets booking_status to cancelled' do
      booking.cancel!
      expect(booking.reload.booking_status).to eq('cancelled')
    end

    it 'persists the change' do
      booking.cancel!
      expect(booking.reload.cancelled?).to be true
    end
  end

  # ── scopes ────────────────────────────────────────────────────────────────────

  describe 'scopes' do
    before do
      create(:booking, :pending)
      create(:booking, :pending)
      create(:booking, :confirmed)
      create(:booking, :cancelled)
    end

    describe '.pending' do
      it 'returns only pending bookings' do
        expect(Booking.pending.count).to eq(2)
        expect(Booking.pending.map(&:booking_status).uniq).to eq(['pending'])
      end
    end

    describe '.confirmed' do
      it 'returns only confirmed bookings' do
        expect(Booking.confirmed.count).to eq(1)
        expect(Booking.confirmed.first.booking_status).to eq('confirmed')
      end
    end

    describe '.cancelled' do
      it 'returns only cancelled bookings' do
        expect(Booking.cancelled.count).to eq(1)
        expect(Booking.cancelled.first.booking_status).to eq('cancelled')
      end
    end
  end

  # ── booking_seats destruction ─────────────────────────────────────────────────

  describe 'dependent destroy' do
    it 'destroys associated booking_seats when booking is destroyed' do
      booking = create(:booking)
      create(:booking_seat, booking: booking)
      expect { booking.destroy }.to change(BookingSeat, :count).by(-1)
    end
  end
end
