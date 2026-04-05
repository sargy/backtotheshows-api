require 'rails_helper'

RSpec.describe Customer, type: :model do

  # ── validations ──────────────────────────────────────────────────────────────

  describe 'validations' do
    subject { build(:customer) }

    it { is_expected.to validate_presence_of(:email_address) }
    it { is_expected.to validate_presence_of(:first_name) }
    it { is_expected.to validate_presence_of(:last_name) }
    it { is_expected.to validate_presence_of(:phone) }
    it { is_expected.to validate_uniqueness_of(:email_address).case_insensitive }

    describe 'email_address format' do
      it 'is valid with a properly formatted email' do
        expect(build(:customer, email_address: 'user@example.com')).to be_valid
      end

      it 'is invalid without an @ symbol' do
        customer = build(:customer, email_address: 'notanemail')
        expect(customer).not_to be_valid
        expect(customer.errors[:email_address]).to be_present
      end

      it 'is invalid with a missing domain' do
        customer = build(:customer, email_address: 'user@')
        expect(customer).not_to be_valid
      end

      it 'is case insensitive for uniqueness' do
        create(:customer, email_address: 'User@Example.com')
        duplicate = build(:customer, email_address: 'user@example.com')
        expect(duplicate).not_to be_valid
      end
    end

    describe 'phone validation' do
      it 'is valid with a UK mobile number' do
        expect(build(:customer, phone: '07700900123')).to be_valid
      end

      it 'is valid with a number including spaces' do
        expect(build(:customer, phone: '077 0090 0123')).to be_valid
      end

      it 'is valid with a number including a + prefix' do
        expect(build(:customer, phone: '+447700900123')).to be_valid
      end

      it 'is valid with parentheses' do
        expect(build(:customer, phone: '(0770) 090 0123')).to be_valid
      end

      it 'is invalid with letters' do
        customer = build(:customer, phone: 'notaphone')
        expect(customer).not_to be_valid
        expect(customer.errors[:phone]).to include('must be a valid phone number')
      end

      it 'is invalid when too short' do
        customer = build(:customer, phone: '123')
        expect(customer).not_to be_valid
      end
    end

    describe 'password for registered customers' do
      it 'requires password when not a guest' do
        customer = build(:customer, :registered, password: nil)
        expect(customer).not_to be_valid
        expect(customer.errors[:password]).to be_present
      end

      it 'requires password_confirmation when not a guest' do
        customer = build(:customer, :registered, password_confirmation: nil)
        expect(customer).not_to be_valid
        expect(customer.errors[:password_confirmation]).to be_present
      end

      it 'requires password to be at least 8 characters' do
        customer = build(:customer, :registered, password: 'short', password_confirmation: 'short')
        expect(customer).not_to be_valid
        expect(customer.errors[:password]).to be_present
      end
    end

    describe 'password for guest customers' do
      it 'does not require password when is_guest is true' do
        customer = build(:customer, :guest)
        expect(customer).to be_valid
      end

      it 'does not require password_confirmation when is_guest is true' do
        customer = build(:customer, :guest, password_confirmation: nil)
        expect(customer).to be_valid
      end
    end
  end

  # ── factory ───────────────────────────────────────────────────────────────────

  describe 'factory' do
    it 'has a valid default factory' do
      expect(build(:customer)).to be_valid
    end

    it 'has a valid :guest trait' do
      expect(build(:customer, :guest)).to be_valid
    end

    it 'has a valid :registered trait' do
      expect(build(:customer, :registered)).to be_valid
    end
  end

  # ── #full_name ────────────────────────────────────────────────────────────────

  describe '#full_name' do
    it 'returns first and last name combined' do
      customer = build(:customer, first_name: 'John', last_name: 'Smith')
      expect(customer.full_name).to eq('John Smith')
    end
  end

  # ── has_secure_password ───────────────────────────────────────────────────────

  describe 'password security' do
    it 'stores a password digest not the raw password' do
      customer = create(:customer, :registered)
      expect(customer.password_digest).to be_present
      expect(customer.password_digest).not_to eq('password123')
    end

    it 'authenticates with the correct password' do
      customer = create(:customer, :registered,
        password: 'mypassword123', password_confirmation: 'mypassword123')
      expect(customer.authenticate('mypassword123')).to eq(customer)
    end

    it 'does not authenticate with the wrong password' do
      customer = create(:customer, :registered)
      expect(customer.authenticate('wrongpassword')).to be false
    end
  end
end
