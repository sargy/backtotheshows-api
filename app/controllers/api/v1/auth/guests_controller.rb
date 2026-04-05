class Api::V1::Auth::GuestsController < ApplicationController
  def create
    jti = SecureRandom.uuid
    jwt_payload = {jti: jti}

    Session.create!(
      jti: jti,
      data: {is_guest: true},
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    )

    payload = {token: JsonWebToken.encode(jwt_payload, exp = 30.minutes.from_now)}
    render json: payload, status: :created
  end
end
