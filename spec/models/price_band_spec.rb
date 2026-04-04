require 'rails_helper'

RSpec.describe PriceBand, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:performance) }
    it { is_expected.to have_many(:seat_price_bands).dependent(:destroy) }
    it { is_expected.to have_many(:seats).through(:seat_price_bands) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:price) }
    it { is_expected.to validate_numericality_of(:price).is_greater_than_or_equal_to(0) }
    it { is_expected.to validate_presence_of(:currency) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:price_band)).to be_valid
    end

    it 'has a valid :premium trait' do
      band = build(:price_band, :premium)
      expect(band).to be_valid
      expect(band.price).to eq(45.00)
    end

    it 'has a valid :budget trait' do
      band = build(:price_band, :budget)
      expect(band).to be_valid
      expect(band.price).to eq(20.00)
    end
  end

  it 'is invalid with a negative price' do
    band = build(:price_band, price: -1)
    expect(band).not_to be_valid
  end

  it 'is valid with a price of zero (free tickets)' do
    band = build(:price_band, price: 0)
    expect(band).to be_valid
  end
end
