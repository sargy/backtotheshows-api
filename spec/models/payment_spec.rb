require 'rails_helper'

RSpec.describe Payment, type: :model do

  # ── associations ──────────────────────────────────────────────────────────────

  describe 'associations' do
    it { is_expected.to belong_to(:booking) }
  end

  # ── validations ───────────────────────────────────────────────────────────────

  describe 'validations' do
    subject { build(:payment) }

    it { is_expected.to validate_presence_of(:payment_provider) }
    it { is_expected.to validate_inclusion_of(:payment_provider).in_array(Payment::PROVIDERS) }
    it { is_expected.to validate_presence_of(:provider_transaction_id) }
    it { is_expected.to validate_uniqueness_of(:provider_transaction_id) }
    it { is_expected.to validate_presence_of(:amount) }
    it { is_expected.to validate_numericality_of(:amount).is_greater_than(0) }
    it { is_expected.to validate_presence_of(:currency) }
    it { is_expected.to validate_inclusion_of(:currency).in_array(Payment::CURRENCIES) }
    it { is_expected.to validate_presence_of(:status) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Payment::STATUSES) }
    it { is_expected.to validate_presence_of(:authorised_at) }

    describe 'amount' do
      it 'is invalid when zero' do
        payment = build(:payment, amount: 0)
        expect(payment).not_to be_valid
        expect(payment.errors[:amount]).to be_present
      end

      it 'is invalid when negative' do
        payment = build(:payment, amount: -10)
        expect(payment).not_to be_valid
      end

      it 'is valid with a positive amount' do
        expect(build(:payment, amount: 45.00)).to be_valid
      end
    end

    describe 'card_last_four' do
      it 'is valid when nil' do
        expect(build(:payment, card_last_four: nil)).to be_valid
      end

      it 'is valid with exactly 4 digits' do
        expect(build(:payment, card_last_four: '4242')).to be_valid
      end

      it 'is invalid with letters' do
        payment = build(:payment, card_last_four: 'abcd')
        expect(payment).not_to be_valid
        expect(payment.errors[:card_last_four]).to be_present
      end

      it 'is invalid with fewer than 4 digits' do
        payment = build(:payment, card_last_four: '123')
        expect(payment).not_to be_valid
      end

      it 'is invalid with more than 4 digits' do
        payment = build(:payment, card_last_four: '12345')
        expect(payment).not_to be_valid
      end
    end

    describe 'captured_at' do
      it 'is required when status is captured' do
        payment = build(:payment, :captured, captured_at: nil)
        expect(payment).not_to be_valid
        expect(payment.errors[:captured_at]).to be_present
      end

      it 'is not required when status is authorised' do
        payment = build(:payment, :authorised, captured_at: nil)
        expect(payment).to be_valid
      end

      it 'is not required when status is failed' do
        payment = build(:payment, :failed, captured_at: nil)
        expect(payment).to be_valid
      end
    end

    describe 'provider_transaction_id uniqueness' do
      it 'is invalid when a duplicate provider_transaction_id exists' do
        create(:payment, provider_transaction_id: 'pi_duplicate123')
        payment = build(:payment, provider_transaction_id: 'pi_duplicate123')
        expect(payment).not_to be_valid
        expect(payment.errors[:provider_transaction_id]).to be_present
      end
    end
  end

  # ── factory ───────────────────────────────────────────────────────────────────

  describe 'factory' do
    it 'has a valid default factory' do
      expect(build(:payment)).to be_valid
    end

    it 'has a valid :authorised trait' do
      expect(build(:payment, :authorised)).to be_valid
    end

    it 'has a valid :captured trait' do
      expect(build(:payment, :captured)).to be_valid
    end

    it 'has a valid :failed trait' do
      expect(build(:payment, :failed)).to be_valid
    end

    it 'has a valid :refunded trait' do
      expect(build(:payment, :refunded)).to be_valid
    end

    it 'has a valid :no_card trait' do
      expect(build(:payment, :no_card)).to be_valid
    end

    it 'has a valid :eur trait' do
      expect(build(:payment, :eur)).to be_valid
    end
  end

  # ── constants ─────────────────────────────────────────────────────────────────

  describe 'STATUSES' do
    it 'contains the expected values' do
      expect(Payment::STATUSES).to contain_exactly(
        'authorised', 'captured', 'failed', 'refunded'
      )
    end
  end

  describe 'PROVIDERS' do
    it 'contains stripe' do
      expect(Payment::PROVIDERS).to include('stripe')
    end
  end

  describe 'CURRENCIES' do
    it 'contains GBP, EUR and USD' do
      expect(Payment::CURRENCIES).to contain_exactly('GBP', 'EUR', 'USD')
    end
  end

  # ── predicate methods ─────────────────────────────────────────────────────────

  describe '#authorised?' do
    it 'returns true when status is authorised' do
      expect(build(:payment, :authorised).authorised?).to be true
    end

    it 'returns false when status is captured' do
      expect(build(:payment, :captured).authorised?).to be false
    end

    it 'returns false when status is failed' do
      expect(build(:payment, :failed).authorised?).to be false
    end
  end

  describe '#captured?' do
    it 'returns true when status is captured' do
      expect(build(:payment, :captured).captured?).to be true
    end

    it 'returns false when status is authorised' do
      expect(build(:payment, :authorised).captured?).to be false
    end
  end

  describe '#failed?' do
    it 'returns true when status is failed' do
      expect(build(:payment, :failed).failed?).to be true
    end

    it 'returns false when status is authorised' do
      expect(build(:payment, :authorised).failed?).to be false
    end
  end

  describe '#refunded?' do
    it 'returns true when status is refunded' do
      expect(build(:payment, :refunded).refunded?).to be true
    end

    it 'returns false when status is captured' do
      expect(build(:payment, :captured).refunded?).to be false
    end
  end

  # ── state transition methods ──────────────────────────────────────────────────

  describe '#capture!' do
    let(:payment) { create(:payment, :authorised) }

    it 'sets status to captured' do
      payment.capture!
      expect(payment.reload.status).to eq('captured')
    end

    it 'sets captured_at to now by default' do
      freeze_time do
        payment.capture!
        expect(payment.reload.captured_at).to be_within(1.second).of(Time.current)
      end
    end

    it 'accepts a custom captured_at' do
      specific_time = Time.new(2026, 6, 10, 20, 0, 0)
      payment.capture!(captured_at: specific_time)
      expect(payment.reload.captured_at).to be_within(1.second).of(specific_time)
    end

    it 'persists the change to the database' do
      payment.capture!
      expect(payment.reload.captured?).to be true
    end
  end

  describe '#fail!' do
    let(:payment) { create(:payment, :authorised) }

    it 'sets status to failed' do
      payment.fail!
      expect(payment.reload.status).to eq('failed')
    end

    it 'persists the change to the database' do
      payment.fail!
      expect(payment.reload.failed?).to be true
    end
  end

  describe '#refund!' do
    let(:payment) { create(:payment, :captured) }

    it 'sets status to refunded' do
      payment.refund!
      expect(payment.reload.status).to eq('refunded')
    end

    it 'persists the change to the database' do
      payment.refund!
      expect(payment.reload.refunded?).to be true
    end
  end

  # ── scopes ────────────────────────────────────────────────────────────────────

  describe 'scopes' do
    before do
      create(:payment, :authorised)
      create(:payment, :captured)
      create(:payment, :failed)
      create(:payment, :refunded)
    end

    describe '.authorised' do
      it 'returns only authorised payments' do
        expect(Payment.authorised.count).to eq(1)
        expect(Payment.authorised.first.status).to eq('authorised')
      end
    end

    describe '.captured' do
      it 'returns only captured payments' do
        expect(Payment.captured.count).to eq(1)
        expect(Payment.captured.first.status).to eq('captured')
      end
    end

    describe '.failed' do
      it 'returns only failed payments' do
        expect(Payment.failed.count).to eq(1)
        expect(Payment.failed.first.status).to eq('failed')
      end
    end

    describe '.refunded' do
      it 'returns only refunded payments' do
        expect(Payment.refunded.count).to eq(1)
        expect(Payment.refunded.first.status).to eq('refunded')
      end
    end
  end

  # ── sensitive data ────────────────────────────────────────────────────────────

  describe 'sensitive data' do
    it 'does not store the full card number' do
      payment = create(:payment, card_last_four: '4242')
      expect(payment.card_last_four.length).to eq(4)
    end

    it 'stores provider_transaction_id not the raw card token' do
      payment = create(:payment, provider_transaction_id: 'pi_test123abc')
      expect(payment.provider_transaction_id).to eq('pi_test123abc')
    end
  end
end
