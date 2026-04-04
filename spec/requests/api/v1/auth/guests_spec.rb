require 'rails_helper'

RSpec.describe "Api::V1::Auth::Guests", type: :request do
  describe 'POST /api/v1/auth/guests' do
    it 'returns http success' do
      post '/api/v1/auth/guest'
      expect(response).to have_http_status(:success)
    end

    describe 'JWT token' do
      before { post "/api/v1/auth/guest" }

      it 'returns a token in the response' do
        json = JSON.parse(response.body)
        expect(json['token']).to be_present
      end

      it 'returns a correctly structured JWT with three segments' do
        token = JSON.parse(response.body)['token']
        expect(token.split('.').length).to eq(3)
      end

      it 'returns a token that contains a jti' do
        token   = JSON.parse(response.body)['token']
        decoded = JsonWebToken.decode(token)
        expect(decoded[:jti]).to be_present
      end

      describe 'jti' do
        UUID_REGEX_FOR_JTI = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

        before { 
          token   = JSON.parse(response.body)['token']
          decoded = JsonWebToken.decode(token)
          @jti = decoded[:jti]
        }

        it 'value is a valid UUID' do
          expect(@jti).to match(UUID_REGEX_FOR_JTI)
        end

        it 'length is correct' do
          expect(@jti.length).to eq(36)
        end

      end

      it 'returns a token that has not yet expired' do
        token   = JSON.parse(response.body)['token']
        decoded = JsonWebToken.decode(token)
        expect(decoded[:exp]).to be > Time.current.to_i
      end
      
      it 'returns a token that expires in approximately 30 minutes' do
        token   = JSON.parse(response.body)['token']
        decoded = JsonWebToken.decode(token)
        expect(decoded[:exp]).to be_within(60).of(30.minutes.from_now.to_i)
      end
    end
  end

  describe 'session creation' do
    it 'creates a session record' do
      post "/api/v1/auth/guest"
      expect {
        post '/api/v1/auth/guest'
      }.to change(Session, :count).by(1)
    end

    it 'creates the session with a data hash with is_guest set to true' do
      post "/api/v1/auth/guest"
      expect(Session.last.data['is_guest']).to be true
    end

    it 'creates the session with last_seen_at set to now' do
      freeze_time do
        post '/api/v1/auth/guest'
        expect(Session.last.last_seen_at).to eq(Time.current)
      end
    end

    it 'creates the session with expires_at 30 minutes from now' do
      freeze_time do
        post '/api/v1/auth/guest'
        expect(Session.last.expires_at).to eq(30.minutes.from_now)
      end
    end

    it 'creates the session with a valid UUID jti' do
      post "/api/v1/auth/guest"
      expect(Session.last.jti).to match(
        /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i
      )
    end

    it 'creates an active session' do
      post "/api/v1/auth/guest"
      expect(Session.last).to be_active
    end

    it 'creates the session with the correct jti' do
      post "/api/v1/auth/guest"
      token   = JSON.parse(response.body)['token']
      decoded = JsonWebToken.decode(token)
      @jti = decoded[:jti]
      session = Session.last
      expect(session.jti).to eq(@jti)
    end
  end
end