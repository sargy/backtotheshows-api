require 'rails_helper'

RSpec.describe Venue, type: :model do
  describe 'associations' do
    it { is_expected.to have_many(:sections).dependent(:destroy) }
    it { is_expected.to have_many(:performances).dependent(:destroy) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:address) }
    it { is_expected.to validate_presence_of(:capacity) }
    it { is_expected.to validate_numericality_of(:capacity).only_integer.is_greater_than(0) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:venue)).to be_valid
    end
  end

  describe '#sections' do
    it 'destroys sections when venue is destroyed' do
      venue   = create(:venue)
      section = create(:section, venue: venue)
      expect { venue.destroy }.to change(Section, :count).by(-1)
    end
  end

  describe '#performances' do
    it 'destroys performances when venue is destroyed' do
      venue       = create(:venue)
      performance = create(:performance, venue: venue)
      expect { venue.destroy }.to change(Performance, :count).by(-1)
    end
  end
end
