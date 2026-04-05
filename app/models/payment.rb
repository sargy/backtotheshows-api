class Payment < ApplicationRecord
  belongs_to :booking

  STATUSES   = %w[authorised captured failed refunded].freeze
  PROVIDERS  = %w[stripe].freeze
  CURRENCIES = %w[GBP EUR USD].freeze

  CARD_LAST_FOUR_REGEX = /\A\d{4}\z/

  validates :payment_provider,       presence: true,
                                     inclusion: { in: PROVIDERS }
  validates :provider_transaction_id, presence: true, uniqueness: true
  validates :amount,                 presence: true,
                                     numericality: { greater_than: 0 }
  validates :currency,               presence: true,
                                     inclusion: { in: CURRENCIES }
  validates :status,                 presence: true,
                                     inclusion: { in: STATUSES }
  validates :authorised_at,          presence: true
  validates :card_last_four,         format: {
                                       with:    CARD_LAST_FOUR_REGEX,
                                       message: 'must be exactly 4 digits'
                                     },
                                     allow_nil: true

  validates :captured_at, presence: true, if: :captured?

  scope :authorised, -> { where(status: 'authorised') }
  scope :captured,   -> { where(status: 'captured') }
  scope :failed,     -> { where(status: 'failed') }
  scope :refunded,   -> { where(status: 'refunded') }

  def authorised?
    status == 'authorised'
  end

  def captured?
    status == 'captured'
  end

  def failed?
    status == 'failed'
  end

  def refunded?
    status == 'refunded'
  end

  def capture!(captured_at: Time.current)
    update!(status: 'captured', captured_at: captured_at)
  end

  def fail!
    update!(status: 'failed')
  end

  def refund!
    update!(status: 'refunded')
  end
end