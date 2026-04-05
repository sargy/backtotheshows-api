require 'rails_helper'

RSpec.describe 'POST /api/v1/customers', type: :request do

  # ── helpers ───────────────────────────────────────────────────────────────────

  def make_session(data: {})
    Session.create!(
      data:         data,
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    )
  end

  def auth_headers(session)
    token = JsonWebToken.encode(jti: session.jti, exp: 24.hours.from_now.to_i)
    { 'Authorization' => "Bearer #{token}" }
  end

  let(:session) { make_session }
  let(:headers) { auth_headers(session) }

  let(:registered_params) do
    {
      customer: {
        email_address:         'john.smith@example.com',
        first_name:            'John',
        last_name:             'Smith',
        phone:                 '07700900123',
        password:              'securepassword123',
        password_confirmation: 'securepassword123'
      }
    }
  end

  let(:guest_params) do
    {
      customer: {
        email_address: 'john.smith@example.com',
        first_name:    'John',
        last_name:     'Smith',
        phone:         '07700900123'
      }
    }
  end

  # ── authentication ────────────────────────────────────────────────────────────

  describe 'authentication' do
    it 'returns 401 when no token is provided' do
      post '/api/v1/customers', params: registered_params
      expect(response).to have_http_status(:unauthorized)
    end

    it 'returns 401 when session cannot be found' do
      fake_token = JsonWebToken.encode(jti: SecureRandom.uuid, exp: 24.hours.from_now.to_i)
      post '/api/v1/customers',
        params:  registered_params,
        headers: { 'Authorization' => "Bearer #{fake_token}" }
      expect(response).to have_http_status(:unauthorized)
    end
  end

  # ── is_guest determination ────────────────────────────────────────────────────

  describe 'is_guest is determined by whether password params are supplied' do
    context 'when password and password_confirmation are supplied' do
      it 'creates a registered customer (is_guest: false)' do
        post '/api/v1/customers', params: registered_params, headers: headers
        expect(Customer.last.is_guest).to be false
      end

      it 'returns is_guest: false in the response' do
        post '/api/v1/customers', params: registered_params, headers: headers
        json = JSON.parse(response.body)
        expect(json['customer']['is_guest']).to be false
      end
    end

    context 'when password params are omitted' do
      it 'creates a guest customer (is_guest: true)' do
        post '/api/v1/customers', params: guest_params, headers: headers
        expect(Customer.last.is_guest).to be true
      end

      it 'returns is_guest: true in the response' do
        post '/api/v1/customers', params: guest_params, headers: headers
        json = JSON.parse(response.body)
        expect(json['customer']['is_guest']).to be true
      end
    end

    context 'when only password is supplied but not password_confirmation' do
      it 'treats as a guest (is_guest: true)' do
        params = guest_params.deep_merge(customer: { password: 'securepassword123' })
        post '/api/v1/customers', params: params, headers: headers
        expect(Customer.last.is_guest).to be true
      end
    end

    context 'when only password_confirmation is supplied but not password' do
      it 'treats as a guest (is_guest: true)' do
        params = guest_params.deep_merge(customer: { password_confirmation: 'securepassword123' })
        post '/api/v1/customers', params: params, headers: headers
        expect(Customer.last.is_guest).to be true
      end
    end
  end

  # ── creating a new registered customer ───────────────────────────────────────

  describe 'creating a new registered customer (with password)' do
    before { post '/api/v1/customers', params: registered_params, headers: headers }

    it 'returns 201 created' do
      expect(response).to have_http_status(:created)
    end

    it 'creates one customer record' do
      expect(Customer.count).to eq(1)
    end

    it 'returns the email_address' do
      expect(JSON.parse(response.body)['customer']['email_address'])
        .to eq('john.smith@example.com')
    end

    it 'returns the first_name' do
      expect(JSON.parse(response.body)['customer']['first_name']).to eq('John')
    end

    it 'returns the last_name' do
      expect(JSON.parse(response.body)['customer']['last_name']).to eq('Smith')
    end

    it 'returns the phone' do
      expect(JSON.parse(response.body)['customer']['phone']).to eq('07700900123')
    end

    it 'does not return password_digest' do
      expect(JSON.parse(response.body)['customer']).not_to have_key('password_digest')
    end

    it 'does not return password' do
      expect(JSON.parse(response.body)['customer']).not_to have_key('password')
    end

    it 'does not return created_at' do
      expect(JSON.parse(response.body)['customer']).not_to have_key('created_at')
    end
  end

  # ── creating a new guest customer ─────────────────────────────────────────────

  describe 'creating a new guest customer (without password)' do
    before { post '/api/v1/customers', params: guest_params, headers: headers }

    it 'returns 201 created' do
      expect(response).to have_http_status(:created)
    end

    it 'creates one customer record' do
      expect(Customer.count).to eq(1)
    end

    it 'sets is_guest to true' do
      expect(Customer.last.is_guest).to be true
    end

    it 'stores no password_digest' do
      expect(Customer.last.password_digest).to be_nil
    end
  end

  # ── validation failures ───────────────────────────────────────────────────────

  describe 'validation failures' do
    it 'returns 422 when email_address is missing' do
      params = registered_params.deep_merge(customer: { email_address: nil })
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when first_name is missing' do
      params = registered_params.deep_merge(customer: { first_name: nil })
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when last_name is missing' do
      params = registered_params.deep_merge(customer: { last_name: nil })
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when phone is missing' do
      params = registered_params.deep_merge(customer: { phone: nil })
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when phone is invalid' do
      params = registered_params.deep_merge(customer: { phone: 'notaphone' })
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when password is too short' do
      params = registered_params.deep_merge(
        customer: { password: 'short', password_confirmation: 'short' }
      )
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns 422 when passwords do not match' do
      params = registered_params.deep_merge(
        customer: { password_confirmation: 'doesnotmatch' }
      )
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:unprocessable_content)
    end

    it 'returns error messages in the response' do
      params = registered_params.deep_merge(customer: { email_address: nil })
      post '/api/v1/customers', params: params, headers: headers
      expect(JSON.parse(response.body)['errors']).to be_present
    end

    it 'does not create a customer on validation failure' do
      params = registered_params.deep_merge(customer: { email_address: nil })
      expect {
        post '/api/v1/customers', params: params, headers: headers
      }.not_to change(Customer, :count)
    end
  end

  # ── session data ──────────────────────────────────────────────────────────────

  describe 'session data after success' do
    before { post '/api/v1/customers', params: registered_params, headers: headers }

    it 'adds customer_id to the session' do
      expect(session.reload.data['customer_id']).to eq(Customer.last.id)
    end

    it 'adds email_address to the session' do
      expect(session.reload.data['email_address']).to eq('john.smith@example.com')
    end

    it 'adds first_name to the session' do
      expect(session.reload.data['first_name']).to eq('John')
    end

    it 'adds is_guest to the session' do
      expect(session.reload.data['is_guest']).to be false
    end

    it 'preserves existing non-customer data in the session' do
      session_with_data = make_session(data: { 'seat_hold' => 'some-hold-data' })
      post '/api/v1/customers',
        params:  registered_params.deep_merge(
          customer: { email_address: Faker::Internet.unique.email }
        ),
        headers: auth_headers(session_with_data)
      expect(session_with_data.reload.data['seat_hold']).to eq('some-hold-data')
    end
  end

  # ── existing registered customer ──────────────────────────────────────────────

  describe 'when a registered customer already exists with that email' do
    before do
      create(:customer, email_address: 'john.smith@example.com', is_guest: false)
      post '/api/v1/customers', params: registered_params, headers: headers
    end

    it 'returns 409 conflict' do
      expect(response).to have_http_status(:conflict)
    end

    it 'returns CUSTOMER_EXISTS error code' do
      expect(JSON.parse(response.body)['code']).to eq('CUSTOMER_EXISTS')
    end

    it 'does not create another customer record' do
      expect(Customer.count).to eq(1)
    end
  end

  # ── existing guest customer — with password ───────────────────────────────────

  describe 'when a guest customer exists and password params are supplied' do
    let!(:guest) do
      create(:customer,
        email_address: 'john.smith@example.com',
        first_name:    'Old',
        last_name:     'Name',
        phone:         '07700000000',
        is_guest:      true
      )
    end

    before { post '/api/v1/customers', params: registered_params, headers: headers }

    it 'returns 200 ok' do
      expect(response).to have_http_status(:ok)
    end

    it 'does not create a duplicate customer' do
      expect(Customer.count).to eq(1)
    end

    it 'converts the guest to a registered customer' do
      expect(guest.reload.is_guest).to be false
    end

    it 'updates the customer details' do
      expect(guest.reload.first_name).to eq('John')
      expect(guest.reload.last_name).to eq('Smith')
      expect(guest.reload.phone).to eq('07700900123')
    end

    it 'returns is_guest: false' do
      expect(JSON.parse(response.body)['customer']['is_guest']).to be false
    end

    it 'adds customer data to the session' do
      expect(session.reload.data['customer_id']).to eq(guest.id)
      expect(session.reload.data['is_guest']).to be false
    end
  end

  # ── existing guest customer — without password ────────────────────────────────

  describe 'when a guest customer exists and no password params are supplied' do
    let!(:guest) do
      create(:customer,
        email_address: 'john.smith@example.com',
        first_name:    'Old',
        last_name:     'Name',
        phone:         '07700000000',
        is_guest:      true
      )
    end

    before { post '/api/v1/customers', params: guest_params, headers: headers }

    it 'returns 200 ok' do
      expect(response).to have_http_status(:ok)
    end

    it 'keeps the customer as a guest' do
      expect(guest.reload.is_guest).to be true
    end

    it 'returns is_guest: true' do
      expect(JSON.parse(response.body)['customer']['is_guest']).to be true
    end

    it 'still updates other details' do
      expect(guest.reload.first_name).to eq('John')
      expect(guest.reload.phone).to eq('07700900123')
    end

    it 'adds customer data to the session with is_guest: true' do
      expect(session.reload.data['is_guest']).to be true
    end
  end

  # ── email case insensitivity ──────────────────────────────────────────────────

  describe 'email case insensitivity' do
    before { create(:customer, email_address: 'john.smith@example.com', is_guest: false) }

    it 'treats upper case email as a match' do
      params = registered_params.deep_merge(
        customer: { email_address: 'JOHN.SMITH@EXAMPLE.COM' }
      )
      post '/api/v1/customers', params: params, headers: headers
      expect(response).to have_http_status(:conflict)
    end
  end
end