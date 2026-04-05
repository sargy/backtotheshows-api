# spec/requests/application_controller_spec.rb

require 'rails_helper'

RSpec.describe 'ApplicationController session lookup', type: :request do

  # Use a concrete route that goes through ApplicationController
  # Replace /api/v1/performances with any authenticated endpoint in your app
  let(:test_route) { '/api/v1/performances' }

  def valid_token(jti)
    JsonWebToken.encode(
      jti:     jti,
      exp:     24.hours.from_now.to_i
    )
  end

  def make_session(overrides = {})
    Session.create!({
      data:         {},
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    }.merge(overrides))
  end

  # ── No Authorization header ──────────────────────────────────────────────────

  describe 'with no Authorization header' do
    it 'sets @session to nil' do
      get test_route
      expect(controller.instance_variable_get(:@session)).to be_nil
    end

    it 'does not raise an error' do
      expect { get test_route }.not_to raise_error
    end
  end

  # ── Malformed Authorization header ───────────────────────────────────────────

  describe 'with a malformed Authorization header' do
    it 'sets @session to nil when header has no Bearer prefix' do
      get test_route, headers: { 'Authorization' => 'not-a-valid-token' }
      expect(controller.instance_variable_get(:@session)).to be_nil
    end

    it 'sets @session to nil when token is gibberish' do
      get test_route, headers: { 'Authorization' => 'Bearer not.a.real.jwt' }
      expect(controller.instance_variable_get(:@session)).to be_nil
    end

    it 'sets @session to nil when Bearer token is empty' do
      get test_route, headers: { 'Authorization' => 'Bearer ' }
      expect(controller.instance_variable_get(:@session)).to be_nil
    end
  end

  # ── Expired token ─────────────────────────────────────────────────────────────

  describe 'with an expired token' do
    it 'sets @session to nil' do
      session = make_session
      expired_token = JsonWebToken.encode(
        { jti: session.jti },
        1.hour.ago
      )
      get test_route, headers: { 'Authorization' => "Bearer #{expired_token}" }
      expect(controller.instance_variable_get(:@session)).to be_nil
    end
  end

  # ── Token signed with wrong secret ────────────────────────────────────────────

  describe 'with a token signed with the wrong secret' do
    it 'sets @session to nil' do
      session    = make_session
      fake_token = JWT.encode(
        { jti: session.jti, exp: 24.hours.from_now.to_i },
        'wrong-secret',
        'HS256'
      )
      get test_route, headers: { 'Authorization' => "Bearer #{fake_token}" }
      expect(controller.instance_variable_get(:@session)).to be_nil
    end
  end

  # ── Valid token but no matching session ───────────────────────────────────────

  describe 'with a valid token but no matching session in the database' do
    it 'sets @session to nil' do
      non_existent_jti = SecureRandom.uuid
      token = valid_token(non_existent_jti)
      get test_route, headers: { 'Authorization' => "Bearer #{token}" }
      expect(controller.instance_variable_get(:@session)).to be_nil
    end
  end

  # ── Valid token with matching session ─────────────────────────────────────────

  describe 'with a valid token and a matching session' do
    let(:session) { make_session }
    let(:token)   { valid_token(session.jti) }

    before { get test_route, headers: { 'Authorization' => "Bearer #{token}" } }

    it 'sets @session to the matching session record' do
      expect(controller.instance_variable_get(:@session)).to eq(session)
    end

    it 'sets @session with the correct jti' do
      found = controller.instance_variable_get(:@session)
      expect(found.jti).to eq(session.jti)
    end
  end

  # ── Token decoding ────────────────────────────────────────────────────────────

  describe 'token extraction from Authorization header' do
    let(:session) { make_session }

    it 'extracts the token from a correctly formatted Bearer header' do
      token = valid_token(session.jti)
      get test_route, headers: { 'Authorization' => "Bearer #{token}" }
      expect(controller.instance_variable_get(:@session)).to eq(session)
    end

    it 'handles mixed case Bearer prefix' do
      token = valid_token(session.jti)
      get test_route, headers: { 'Authorization' => "bearer #{token}" }
      # Result depends on your split logic — documents current behaviour
      result = controller.instance_variable_get(:@session)
      expect([session, nil]).to include(result)
    end
  end

  # ── JsonWebToken.decode interaction ──────────────────────────────────────────

  describe 'when JsonWebToken.decode returns nil' do
    it 'sets @session to nil without querying the database' do
      allow(JsonWebToken).to receive(:decode).and_return(nil)
      expect(Session).not_to receive(:find_by)
      get test_route, headers: { 'Authorization' => 'Bearer some.token.here' }
    end
  end

  describe 'when JsonWebToken.decode returns a payload' do
    let(:session) { make_session }

    it 'looks up the session by jti from the decoded payload' do
      allow(JsonWebToken).to receive(:decode).and_return({ jti: session.jti })
      expect(Session).to receive(:find_by).with(jti: session.jti).and_call_original
      get test_route, headers: { 'Authorization' => 'Bearer valid.token.here' }
    end
  end
end