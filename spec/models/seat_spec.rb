require 'rails_helper'

RSpec.describe Seat, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:section) }
    it { is_expected.to have_one(:venue).through(:section) }
    it { is_expected.to have_many(:seat_price_bands).dependent(:destroy) }
    it { is_expected.to have_many(:price_bands).through(:seat_price_bands) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:row_label) }
    it { is_expected.to validate_presence_of(:seat_number) }
    it { is_expected.to validate_numericality_of(:seat_number).only_integer.is_greater_than(0) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:seat)).to be_valid
    end

    it 'has a valid :accessible trait' do
      seat = build(:seat, :accessible)
      expect(seat).to be_valid
      expect(seat.is_accessible).to be true
    end

    it 'has a valid :restricted_view trait' do
      seat = build(:seat, :restricted_view)
      expect(seat).to be_valid
      expect(seat.has_restricted_view).to be true
    end
  end

  describe '#label' do
    it 'returns row and seat number combined' do
      seat = build(:seat, row_label: 'C', seat_number: 14)
      expect(seat.label).to eq('C14')
    end
  end

  describe 'boolean fields' do
    it 'defaults is_accessible to false' do
      seat = build(:seat)
      expect(seat.is_accessible).to be false
    end

    it 'defaults has_restricted_view to false' do
      seat = build(:seat)
      expect(seat.has_restricted_view).to be false
    end
  end
end
