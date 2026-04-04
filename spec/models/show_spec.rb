require 'rails_helper'

RSpec.describe Show, type: :model do
  describe 'associations' do
    it { is_expected.to have_many(:performances).dependent(:destroy) }
  end

  describe 'validations' do
    it { is_expected.to validate_presence_of(:title) }
    it { is_expected.to validate_presence_of(:duration_minutes) }
    it { is_expected.to validate_numericality_of(:duration_minutes).only_integer.is_greater_than(0) }
  end

  describe 'factory' do
    it 'has a valid factory' do
      expect(build(:show)).to be_valid
    end
  end

  it 'is invalid without a title' do
    show = build(:show, title: nil)
    expect(show).not_to be_valid
    expect(show.errors[:title]).to include("can't be blank")
  end

  it 'is invalid with a zero duration' do
    show = build(:show, duration_minutes: 0)
    expect(show).not_to be_valid
  end

  it 'is invalid with a negative duration' do
    show = build(:show, duration_minutes: -10)
    expect(show).not_to be_valid
  end
end
