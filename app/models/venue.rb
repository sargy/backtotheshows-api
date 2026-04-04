class Venue < ApplicationRecord
  has_many :sections,     dependent: :destroy
  has_many :performances, dependent: :destroy

  validates :name,     presence: true
  validates :address,  presence: true
  validates :capacity, presence: true,
                       numericality: { only_integer: true, greater_than: 0 }
end
