require 'json'

# ── Background setup ──────────────────────────────────────────────────────────

Given('a price band exists for the performance') do
  @price_band = create(:price_band, performance: @performance)
end

Given('the seat is assigned to the performance via the price band') do
  create(:seat_price_band,
    seat:        @seat,
    performance: @performance,
    price_band:  @price_band
  )
end

Given('I have an active session') do
  @session  = Session.create!(
    jti:          SecureRandom.uuid,
    data:         { is_guest: true },
    last_seen_at: Time.current,
    expires_at:   30.minutes.from_now
  )
  @token = JsonWebToken.encode(
    jti:     @session.jti,
    exp:     24.hours.from_now.to_i
  )
  header 'Authorization', "Bearer #{@token}"
end

# ── Seat state setup ──────────────────────────────────────────────────────────

Given('the seat is already held by my session') do
  SeatAvailability.find_or_initialize_by(
    seat:        @seat,
    performance: @performance
  ).tap do |a|
    a.assign_attributes(
      status:             'held',
      held_until:         15.minutes.from_now,
      held_by_session_id: @session.jti
    )
    a.save!
  end
end

Given('the seat is held by a different session') do
  @other_session  = Session.create!(
    jti:          SecureRandom.uuid,
    data:         { is_guest: true },
    last_seen_at: Time.current,
    expires_at:   30.minutes.from_now
  )
  SeatAvailability.create!(
    seat:               @seat,
    performance:        @performance,
    status:             'held',
    held_until:         15.minutes.from_now,
    held_by_session_id: @other_session.jti
  )
end

Given('the seat has an expired hold from another session') do
  @other_session  = Session.create!(
    jti:          SecureRandom.uuid,
    data:         { is_guest: true },
    last_seen_at: Time.current,
    expires_at:   30.minutes.from_now
  )
  SeatAvailability.create!(
    seat:               @seat,
    performance:        @performance,
    status:             'held',
    held_until:         1.minute.ago,
    held_by_session_id: @other_session.jti
  )
end

Given('the seat is sold') do
  SeatAvailability.create!(
    seat:        @seat,
    performance: @performance,
    status:      'sold'
  )
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I POST to hold the seat') do
  post "/api/v1/performances/#{@performance.id}/seats/#{@seat.id}/hold"
  @json = JSON.parse(last_response.body)
end

When('I POST to hold the seat without a token') do
  header 'Authorization', nil
  post "/api/v1/performances/#{@performance.id}/seats/#{@seat.id}/hold"
  @json = JSON.parse(last_response.body)
end

When('I POST to hold the seat for performance id {int}') do |perf_id|
  post "/api/v1/performances/#{perf_id}/seats/#{@seat.id}/hold"
  @json = JSON.parse(last_response.body)
end

When('I POST to hold seat id {int}') do |seat_id|
  post "/api/v1/performances/#{@performance.id}/seats/#{seat_id}/hold"
  @json = JSON.parse(last_response.body)
end

When('I DELETE the hold on the seat') do
  delete "/api/v1/performances/#{@performance.id}/seats/#{@seat.id}/hold"
  @json = JSON.parse(last_response.body)
end

When('I DELETE the hold on the seat without a token') do
  header 'Authorization', nil
  delete "/api/v1/performances/#{@performance.id}/seats/#{@seat.id}/hold"
  @json = JSON.parse(last_response.body)
end

# ── Response assertions ───────────────────────────────────────────────────────

Then('the response status field should be {string}') do |status|
  expect(@json['status']).to eq(status)
end

Then('the response message should be {string}') do |message|
  expect(@json['message']).to eq(message)
end

Then('the response error code should be {string}') do |code|
  expect(@json['code']).to eq(code)
end

Then('the response should include the seat id') do
  expect(@json['seat_id']).to eq(@seat.id)
end

Then('the response should include the performance id') do
  expect(@json['performance_id']).to eq(@performance.id)
end

Then('the held_by_session_id should match my session jti') do
  expect(@json['held_by_session_id']).to eq(@session.jti)
end

Then('the held_until should be approximately {int} minutes from now') do |minutes|
  held_until = Time.parse(@json['held_until'])
  expect(held_until).to be_within(10.seconds).of(minutes.minutes.from_now)
end

# ── Database assertions ───────────────────────────────────────────────────────

Then('the seat availability status should be {string}') do |status|
  availability = SeatAvailability.find_by(seat: @seat, performance: @performance)
  expect(availability.status).to eq(status)
end

Then('the held_by_session_id in the database should be my session jti') do
  availability = SeatAvailability.find_by(seat: @seat, performance: @performance)
  expect(availability.held_by_session_id).to eq(@session.jti)
end

Then('the held_by_session_id in the database should be nil') do
  availability = SeatAvailability.find_by(seat: @seat, performance: @performance)
  expect(availability.held_by_session_id).to be_nil
end

Then('the held_until in the database should be nil') do
  availability = SeatAvailability.find_by(seat: @seat, performance: @performance)
  expect(availability.held_until).to be_nil
end

Then('only one availability record should exist') do
  expect(SeatAvailability.count).to eq(1)
end

Then('the hold should still belong to the other session') do
  availability = SeatAvailability.find_by(seat: @seat, performance: @performance)
  expect(availability.held_by_session_id).to eq(@other_session.jti)
end
