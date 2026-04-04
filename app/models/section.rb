class Section < ApplicationRecord
  belongs_to :venue
  has_many   :seats, dependent: :destroy

  SECTION_TYPES = %w[Seated GA\ Standing Boxes Terrace VIP\ Seating].freeze

  validates :name,          presence: true
  validates :section_type,  presence: true
  validates :display_order, presence: true,
                            numericality: { only_integer: true, greater_than_or_equal_to: 0 }
end
