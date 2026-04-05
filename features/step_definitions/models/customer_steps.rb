require 'json'

# ── Factory steps ─────────────────────────────────────────────────────────────

When('I build a customer from the factory') do
  @customer = build(:customer)
end

When('I build a guest customer from the factory') do
  @customer = build(:customer, :guest)
end

When('I build a registered customer from the factory') do
  @customer = build(:customer, :registered)
end

# ── Attribute steps ───────────────────────────────────────────────────────────

When('I build a customer without an email_address') do
  @customer = build(:customer, email_address: nil)
end

When('I build a customer with email_address {string}') do |email|
  @customer = build(:customer, email_address: email)
end

When('I build a customer without a first_name') do
  @customer = build(:customer, first_name: nil)
end

When('I build a customer without a last_name') do
  @customer = build(:customer, last_name: nil)
end

When('I build a customer without a phone') do
  @customer = build(:customer, phone: nil)
end

When('I build a customer with phone {string}') do |phone|
  @customer = build(:customer, phone: phone)
end

When('I build a customer with first_name {string} and last_name {string}') do |first, last|
  @customer = build(:customer, first_name: first, last_name: last)
end

# ── Existing customer setup ───────────────────────────────────────────────────

Given('a registered customer exists with email {string} - model') do |email|
  create(:customer, :registered, email_address: email)
end

# ── Registered customer steps ─────────────────────────────────────────────────

When('I build a registered customer without a password') do
  @customer = build(:customer, :registered, password: nil, password_confirmation: nil)
end

When('I build a registered customer without a password_confirmation') do
  @customer = build(:customer, :registered, password_confirmation: nil)
end

When('I build a registered customer with a password of {string}') do |password|
  @customer = build(:customer, :registered,
    password:              password,
    password_confirmation: password
  )
end

When('I build a registered customer with mismatched passwords') do
  @customer = build(:customer, :registered,
    password:              'securepassword123',
    password_confirmation: 'doesnotmatch'
  )
end

# ── Guest customer steps ──────────────────────────────────────────────────────

When('I build a guest customer without a password') do
  @customer = build(:customer, :guest, password: nil)
end

When('I build a guest customer without a password_confirmation') do
  @customer = build(:customer, :guest, password_confirmation: nil)
end

# ── Password security steps ───────────────────────────────────────────────────

When('I create a registered customer with password {string}') do |password|
  @customer = create(:customer, :registered,
    password:              password,
    password_confirmation: password
  )
end

# ── Persistence steps ─────────────────────────────────────────────────────────

When('I create a valid registered customer') do
  @customer = create(:customer, :registered)
end

When('I create a valid guest customer') do
  @customer = create(:customer, :guest)
end

When('I try to create a customer without an email_address') do
  @customer = Customer.new(
    email_address: nil,
    first_name:    'John',
    last_name:     'Smith',
    phone:         '07700900123',
    is_guest:      false,
    password:      'password123',
    password_confirmation: 'password123'
  )
  @customer.save
end

# ── Validity assertions ───────────────────────────────────────────────────────

Then('the customer should be valid') do
  expect(@customer).to be_valid
end

Then('the customer should be invalid') do
  @customer.valid?
  expect(@customer).not_to be_valid
end

Then('the customer errors should include {string}') do |message|
  @customer.valid?
  expect(@customer.errors.full_messages.join(' ')).to include(message)
end

# ── State assertions ──────────────────────────────────────────────────────────

Then('the customer is_guest should be true - model') do
  expect(@customer.is_guest).to be true
end

Then('the customer is_guest should be false - model') do
  expect(@customer.is_guest).to be false
end

Then('the full_name should be {string}') do |name|
  expect(@customer.full_name).to eq(name)
end

# ── Password assertions ───────────────────────────────────────────────────────

Then('the password_digest should not equal {string}') do |password|
  expect(@customer.password_digest).not_to eq(password)
end

Then('the password_digest should be present') do
  expect(@customer.password_digest).to be_present
end

Then('the customer should authenticate with {string}') do |password|
  expect(@customer.authenticate(password)).to eq(@customer)
end

Then('the customer should not authenticate with {string}') do |password|
  expect(@customer.authenticate(password)).to be false
end

# ── Persistence assertions ────────────────────────────────────────────────────

Then('the customer should be persisted') do
  expect(@customer).to be_persisted
end

Then('the customer should not be persisted') do
  expect(@customer).not_to be_persisted
end

Then('the customer count should be {int}') do |count|
  expect(Customer.count).to eq(count)
end
