require 'rails_helper'

RSpec.describe SeatAvailability, type: :model do

  # ── associations ─────────────────────────────────────────────────────────────

  describe 'associations' do
    it { is_expected.to belong_to(:seat) }
    it { is_expected.to belong_to(:performance) }
  end

  # ── validations ──────────────────────────────────────────────────────────────

  describe 'validations' do
    subject { build(:seat_availability) }

    it { is_expected.to validate_presence_of(:status) }
    
    it 'is invalid with an unrecognised status' do
      sa = build(:seat_availability, status: 'unknown')
      expect(sa).not_to be_valid
      expect(sa.errors[:status]).to include("'unknown' is not a valid status")
    end

    it 'is invalid with an unrecognised status' do
      sa = build(:seat_availability, status: 'unknown')
      expect(sa).not_to be_valid
      expect(sa.errors[:status]).to be_present
    end

    it 'is invalid when the same seat and performance already has a record' do
      existing = create(:seat_availability)
      duplicate = build(:seat_availability,
        seat:        existing.seat,
        performance: existing.performance
      )
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:seat_id]).to be_present
    end

    it 'allows the same seat to have records for different performances' do
      sa_one = create(:seat_availability)
      sa_two = build(:seat_availability,
        seat:        sa_one.seat,
        performance: create(:performance,
          show:                 create(:show),
          venue:                sa_one.seat.section.venue,
          performance_datetime: Time.new(2026, 7, 1, 19, 30),
          doors_open_datetime:  Time.new(2026, 7, 1, 18, 30)
        )
      )
      expect(sa_two).to be_valid
    end

    context 'when status is held' do
      it 'requires held_until' do
        sa = build(:seat_availability, :held, held_until: nil)
        expect(sa).not_to be_valid
        expect(sa.errors[:held_until]).to be_present
      end

      it 'requires held_by_session_id' do
        sa = build(:seat_availability, :held, held_by_session_id: nil)
        expect(sa).not_to be_valid
        expect(sa.errors[:held_by_session_id]).to be_present
      end
    end

    context 'when status is available' do
      it 'does not require held_until' do
        sa = build(:seat_availability, :available)
        expect(sa).to be_valid
      end

      it 'does not require held_by_session_id' do
        sa = build(:seat_availability, :available)
        expect(sa).to be_valid
      end
    end
  end

  # ── factory ───────────────────────────────────────────────────────────────────

  describe 'factory' do
    it 'has a valid default factory' do
      expect(build(:seat_availability)).to be_valid
    end

    it 'has a valid :available trait' do
      expect(build(:seat_availability, :available)).to be_valid
    end

    it 'has a valid :held trait' do
      expect(build(:seat_availability, :held)).to be_valid
    end

    it 'has a valid :held_expired trait' do
      sa = build(:seat_availability, :held_expired)
      expect(sa).to be_valid
      expect(sa.expired?).to be true
    end

    it 'has a valid :sold trait' do
      expect(build(:seat_availability, :sold)).to be_valid
    end

    it 'has a valid :unavailable trait' do
      expect(build(:seat_availability, :unavailable)).to be_valid
    end
  end

  # ── STATUSES constant ─────────────────────────────────────────────────────────

  describe 'STATUSES' do
    it 'includes all expected statuses' do
      expect(SeatAvailability::STATUSES).to contain_exactly(
        'available', 'held', 'sold', 'unavailable'
      )
    end
  end

  # ── predicate methods ─────────────────────────────────────────────────────────

  describe '#available?' do
    it 'returns true when status is available' do
      expect(build(:seat_availability, :available).available?).to be true
    end

    it 'returns false when status is held' do
      expect(build(:seat_availability, :held).available?).to be false
    end

    it 'returns false when status is sold' do
      expect(build(:seat_availability, :sold).available?).to be false
    end
  end

  describe '#held?' do
    it 'returns true when status is held' do
      expect(build(:seat_availability, :held).held?).to be true
    end

    it 'returns false when status is available' do
      expect(build(:seat_availability, :available).held?).to be false
    end
  end

  describe '#sold?' do
    it 'returns true when status is sold' do
      expect(build(:seat_availability, :sold).sold?).to be true
    end

    it 'returns false when status is available' do
      expect(build(:seat_availability, :available).sold?).to be false
    end
  end

  describe '#unavailable?' do
    it 'returns true when status is unavailable' do
      expect(build(:seat_availability, :unavailable).unavailable?).to be true
    end

    it 'returns false when status is available' do
      expect(build(:seat_availability, :available).unavailable?).to be false
    end
  end

  # ── expired? ──────────────────────────────────────────────────────────────────

  describe '#expired?' do
    it 'returns true when held and held_until is in the past' do
      sa = build(:seat_availability, :held_expired)
      expect(sa.expired?).to be true
    end

    it 'returns false when held and held_until is in the future' do
      sa = build(:seat_availability, :held)
      expect(sa.expired?).to be false
    end

    it 'returns false when status is available' do
      sa = build(:seat_availability, :available)
      expect(sa.expired?).to be false
    end

    it 'returns false when status is sold' do
      sa = build(:seat_availability, :sold)
      expect(sa.expired?).to be false
    end
  end

  # ── active_hold? ──────────────────────────────────────────────────────────────

  describe '#active_hold?' do
    it 'returns true when held and held_until is in the future' do
      sa = build(:seat_availability, :held)
      expect(sa.active_hold?).to be true
    end

    it 'returns false when held but held_until is in the past' do
      sa = build(:seat_availability, :held_expired)
      expect(sa.active_hold?).to be false
    end

    it 'returns false when status is available' do
      sa = build(:seat_availability, :available)
      expect(sa.active_hold?).to be false
    end
  end

  # ── held_by? ──────────────────────────────────────────────────────────────────

  describe '#held_by?' do
    let(:jti) { SecureRandom.uuid }

    it 'returns true when held by the given jti' do
      sa = build(:seat_availability, :held, held_by_session_id: jti)
      expect(sa.held_by?(jti)).to be true
    end

    it 'returns false when held by a different jti' do
      sa = build(:seat_availability, :held, held_by_session_id: SecureRandom.uuid)
      expect(sa.held_by?(jti)).to be false
    end

    it 'returns false when status is not held' do
      sa = build(:seat_availability, :available)
      expect(sa.held_by?(jti)).to be false
    end
  end

  # ── place_hold! ───────────────────────────────────────────────────────────────

  describe '#place_hold!' do
    let(:jti) { SecureRandom.uuid }
    let(:sa)  { create(:seat_availability, :available) }

    it 'sets status to held' do
      sa.place_hold!(jti)
      expect(sa.reload.status).to eq('held')
    end

    it 'sets held_by_session_id to the given jti' do
      sa.place_hold!(jti)
      expect(sa.reload.held_by_session_id).to eq(jti)
    end

    it 'sets held_until to 15 minutes from now by default' do
      freeze_time do
        sa.place_hold!(jti)
        expect(sa.reload.held_until).to be_within(1.second).of(15.minutes.from_now)
      end
    end

    it 'accepts a custom duration' do
      freeze_time do
        sa.place_hold!(jti, duration_minutes: 30)
        expect(sa.reload.held_until).to be_within(1.second).of(30.minutes.from_now)
      end
    end

    it 'persists the changes to the database' do
      sa.place_hold!(jti)
      expect(sa.reload.held?).to be true
    end
  end

  # ── release_hold! ────────────────────────────────────────────────────────────

  describe '#release_hold!' do
    let(:jti) { SecureRandom.uuid }
    let(:sa)  { create(:seat_availability, :held, held_by_session_id: jti) }

    it 'sets status back to available' do
      sa.release_hold!
      expect(sa.reload.status).to eq('available')
    end

    it 'clears held_until' do
      sa.release_hold!
      expect(sa.reload.held_until).to be_nil
    end

    it 'clears held_by_session_id' do
      sa.release_hold!
      expect(sa.reload.held_by_session_id).to be_nil
    end
  end

  # ── mark_sold! ───────────────────────────────────────────────────────────────

  describe '#mark_sold!' do
    let(:sa) { create(:seat_availability, :held, held_by_session_id: SecureRandom.uuid) }

    it 'sets status to sold' do
      sa.mark_sold!
      expect(sa.reload.status).to eq('sold')
    end

    it 'clears held_until' do
      sa.mark_sold!
      expect(sa.reload.held_until).to be_nil
    end

    it 'clears held_by_session_id' do
      sa.mark_sold!
      expect(sa.reload.held_by_session_id).to be_nil
    end
  end

  # ── scopes ───────────────────────────────────────────────────────────────────

  describe 'scopes' do
    let(:venue)       { create(:venue) }
    let(:show)        { create(:show) }
    let(:section)     { create(:section, venue: venue) }

    def make_perf(hour)
      create(:performance, show: show, venue: venue,
        performance_datetime: Time.new(2026, 6, 10, hour, 0),
        doors_open_datetime:  Time.new(2026, 6, 10, hour - 1, 0))
    end

    def make_sa(trait)
      seat = create(:seat, section: section)
      perf = make_perf(19)
      create(:seat_availability, trait, seat: seat, performance: perf)
    end

    before do
      make_sa(:available)
      make_sa(:held)
      make_sa(:held_expired)
      make_sa(:sold)
      make_sa(:unavailable)
    end

    describe '.available' do
      it 'returns only available records' do
        expect(SeatAvailability.available.count).to eq(1)
        expect(SeatAvailability.available.first.status).to eq('available')
      end
    end

    describe '.held' do
      it 'returns all held records including expired' do
        expect(SeatAvailability.held.count).to eq(2)
      end
    end

    describe '.sold' do
      it 'returns only sold records' do
        expect(SeatAvailability.sold.count).to eq(1)
      end
    end

    describe '.unavailable' do
      it 'returns only unavailable records' do
        expect(SeatAvailability.unavailable.count).to eq(1)
      end
    end

    describe '.expired_holds' do
      it 'returns only held records where held_until is in the past' do
        expect(SeatAvailability.expired_holds.count).to eq(1)
        expect(SeatAvailability.expired_holds.first.expired?).to be true
      end
    end

    describe '.active_holds' do
      it 'returns only held records where held_until is in the future' do
        expect(SeatAvailability.active_holds.count).to eq(1)
        expect(SeatAvailability.active_holds.first.active_hold?).to be true
      end
    end
  end
end
