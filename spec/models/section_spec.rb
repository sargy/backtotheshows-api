require 'rails_helper'

RSpec.describe Section, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:venue) }
    it { is_expected.to have_many(:seats).dependent(:destroy) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:section_type) }
    it { is_expected.to validate_presence_of(:display_order) }
    it { is_expected.to validate_numericality_of(:display_order).only_integer.is_greater_than_or_equal_to(0) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:section)).to be_valid
    end

    it 'has a valid :circle trait' do
      expect(build(:section, :circle)).to be_valid
    end

    it 'has a valid :gallery trait' do
      expect(build(:section, :gallery)).to be_valid
    end
  end

  describe 'seats destruction' do
    it 'destroys associated seats when section is destroyed' do
      section = create(:section)
      create(:seat, section: section)
      expect { section.destroy }.to change(Seat, :count).by(-1)
    end
  end
end
