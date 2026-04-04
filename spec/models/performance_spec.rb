require 'rails_helper'

RSpec.describe Performance, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:show) }
    it { is_expected.to belong_to(:venue) }
    it { is_expected.to have_many(:price_bands).dependent(:destroy) }
    it { is_expected.to have_many(:seat_price_bands).dependent(:destroy) }
    it { is_expected.to have_many(:seats).through(:seat_price_bands) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:performance_datetime) }
    it { is_expected.to validate_presence_of(:doors_open_datetime) }
    it { is_expected.to validate_presence_of(:status) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Performance::STATUSES) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:performance)).to be_valid
    end

    it 'has a valid :cancelled trait' do
      expect(build(:performance, :cancelled)).to be_valid
    end

    it 'has a valid :sold_out trait' do
      expect(build(:performance, :sold_out)).to be_valid
    end
  end

  describe 'doors open validation' do
    it 'is invalid when doors open at the same time as the performance' do
      perf = build(:performance,
        performance_datetime: Time.new(2026, 6, 10, 19, 30),
        doors_open_datetime:  Time.new(2026, 6, 10, 19, 30)
      )
      expect(perf).not_to be_valid
      expect(perf.errors[:doors_open_datetime]).to be_present
    end

    it 'is invalid when doors open after the performance starts' do
      perf = build(:performance,
        performance_datetime: Time.new(2026, 6, 10, 19, 30),
        doors_open_datetime:  Time.new(2026, 6, 10, 20, 00)
      )
      expect(perf).not_to be_valid
    end

    it 'is valid when doors open before the performance' do
      perf = build(:performance,
        performance_datetime: Time.new(2026, 6, 10, 19, 30),
        doors_open_datetime:  Time.new(2026, 6, 10, 18, 30)
      )
      expect(perf).to be_valid
    end
  end

  describe 'STATUSES constant' do
    it 'includes scheduled, cancelled and sold_out' do
      expect(Performance::STATUSES).to contain_exactly('scheduled', 'cancelled', 'sold_out')
    end
  end
end
