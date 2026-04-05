require 'json'

# ── Session setup ─────────────────────────────────────────────────────────────

Given('my session has existing data with key {string} and value {string}') do |key, value|
  @session.update!(data: @session.data.merge(key => value))
end

# ── Existing customer setup ───────────────────────────────────────────────────

Given('a registered customer exists with email {string}') do |email|
  @existing_customer = create(:customer,
    email_address: email,
    is_guest:      false
  )
end

Given('a guest customer exists with email {string}') do |email|
  @existing_customer = create(:customer, :guest,
    email_address: email,
    first_name:    'Old',
    last_name:     'Name',
    phone:         '07700000000'
  )
end

# ── Request helpers ───────────────────────────────────────────────────────────

def base_params(overrides = {})
  {
    customer: {
      email_address: 'john.smith@example.com',
      first_name:    'John',
      last_name:     'Smith',
      phone:         '07700900123'
    }.merge(overrides)
  }
end

def params_with_password(overrides = {})
  base_params({
    password:              'securepassword123',
    password_confirmation: 'securepassword123'
  }.merge(overrides))
end

# ── POST actions ──────────────────────────────────────────────────────────────

# Replace every step that contains /api/v1/customers

When('I POST to \/api\/v1\/customers with valid details and a password') do
  post '/api/v1/customers', params_with_password
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with details but no password') do
  post '/api/v1/customers', base_params
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers without a token') do
  header 'Authorization', nil
  post '/api/v1/customers', params_with_password
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers without an email_address') do
  post '/api/v1/customers', params_with_password(email_address: nil)
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers without a first_name') do
  post '/api/v1/customers', params_with_password(first_name: nil)
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers without a last_name') do
  post '/api/v1/customers', params_with_password(last_name: nil)
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers without a phone') do
  post '/api/v1/customers', params_with_password(phone: nil)
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with phone {string}') do |phone|
  post '/api/v1/customers', params_with_password(phone: phone)
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with a password that is too short') do
  post '/api/v1/customers', params_with_password(password: 'short', password_confirmation: 'short')
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with mismatched passwords') do
  post '/api/v1/customers', params_with_password(password_confirmation: 'doesnotmatch')
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with only a password and no confirmation') do
  post '/api/v1/customers', base_params(password: 'securepassword123')
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with only a confirmation and no password') do
  post '/api/v1/customers', base_params(password_confirmation: 'securepassword123')
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with email {string} and a password') do |email|
  post '/api/v1/customers', params_with_password(email_address: email)
  @json = JSON.parse(last_response.body)
end

When('I POST to \/api\/v1\/customers with email {string} and no password') do |email|
  post '/api/v1/customers', base_params(email_address: email)
  @json = JSON.parse(last_response.body)
end

# ── Response assertions ───────────────────────────────────────────────────────

Then('the response should include the customer email_address') do
  expect(@json['customer']['email_address']).to be_present
end

Then('the response should include the customer first_name') do
  expect(@json['customer']['first_name']).to be_present
end

Then('the response should include the customer last_name') do
  expect(@json['customer']['last_name']).to be_present
end

Then('the response should include the customer phone') do
  expect(@json['customer']['phone']).to be_present
end

Then('the customer is_guest should be false') do
  expect(@json['customer']['is_guest']).to be false
end

Then('the customer is_guest should be true') do
  expect(@json['customer']['is_guest']).to be true
end

Then('the response should contain errors') do
  expect(@json['errors']).to be_present
end

# ── Database assertions ───────────────────────────────────────────────────────

Then('the database customer is_guest should be false') do
  expect(Customer.last.is_guest).to be false
end

Then('the database customer is_guest should be true') do
  expect(Customer.last.is_guest).to be true
end

Then('only one customer record should exist') do
  expect(Customer.count).to eq(1)
end

Then('the customer first_name should be updated to {string}') do |name|
  expect(@existing_customer.reload.first_name).to eq(name)
end

Then('the customer last_name should be updated to {string}') do |name|
  expect(@existing_customer.reload.last_name).to eq(name)
end

# ── Session assertions ────────────────────────────────────────────────────────

Then('the session data should contain the customer id') do
  expect(@session.reload.data['customer_id']).to be_present
end

Then('the session data should contain the email_address') do
  expect(@session.reload.data['email_address']).to be_present
end

Then('the session data should contain first_name {string}') do |name|
  expect(@session.reload.data['first_name']).to eq(name)
end

Then('the session data should contain is_guest false') do
  expect(@session.reload.data['is_guest']).to be false
end

Then('the session data should contain is_guest true') do
  expect(@session.reload.data['is_guest']).to be true
end

Then('the session data should still contain {string} with value {string}') do |key, value|
  expect(@session.reload.data[key]).to eq(value)
end