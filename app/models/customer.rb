class Customer < ApplicationRecord
  has_many :bookings, dependent: :destroy

  has_secure_password validations: false

  PHONE_REGEX = /\A[\+\d\s\(\)\-]{7,20}\z/

  validates :email_address, presence: true,
                            uniqueness: { case_sensitive: false },
                            format: { with: URI::MailTo::EMAIL_REGEXP }

  validates :first_name, presence: true
  validates :last_name,  presence: true
  validates :phone,      presence: true,
                         format: {
                           with:    PHONE_REGEX,
                           message: 'must be a valid phone number'
                         }

  validates :is_guest, inclusion: { in: [true, false] }

  with_options if: -> { !is_guest } do
    validates :password,              presence: true, length: { minimum: 8 }
    validates :password_confirmation, presence: true
  end

  # Explicit confirmation match — has_secure_password validations: false
  # disables the built-in check so we need to add it back manually
  validate :passwords_match, if: -> { !is_guest && password.present? }

  def full_name
    "#{first_name} #{last_name}"
  end

  private

  def passwords_match
    return if password == password_confirmation
    errors.add(:password_confirmation, "doesn't match Password")
  end
end