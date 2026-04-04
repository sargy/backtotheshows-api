class Show < ApplicationRecord
  has_many :performances, dependent: :destroy

  validates :title,            presence: true
  validates :duration_minutes, presence: true,
                               numericality: { only_integer: true, greater_than: 0 }
end
