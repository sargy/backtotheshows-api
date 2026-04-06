# ── Setup ─────────────────────────────────────────────────────────────────────

Given('a venue called {string} exists') do |name|
  @venue = create(:venue, name: name, address: '1 Theatre Street, London, W1A 1AA', capacity: 500)
end

Given('a show called {string} exists') do |title|
  @show = create(:show,
    title:            title,
    description:      'An evening of classic hits.',
    duration_minutes: 120,
    age_guidance:     'PG'
  )
end

Given('a scheduled performance exists for that show and venue') do
  @performance = create(:performance,
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(2026, 6, 10, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 10, 18, 30),
    status:               'scheduled'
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
    exp:     30.minutes.from_now.to_i
  )
  header 'Authorization', "Bearer #{@token}"
end

Given('I have an active session with customer information') do
  @customer = create(:customer, is_guest: true)
  @session  = Session.create!(
    jti:          SecureRandom.uuid,
    data:         { is_guest: @customer.is_guest, customer_id: @customer.id, email_address: @customer.email_address, first_name: @customer.first_name, last_name: @customer.last_name },
    last_seen_at: Time.current,
    expires_at:   30.minutes.from_now
  )
  @token = JsonWebToken.encode(
    jti:     @session.jti,
    exp:     30.minutes.from_now.to_i
  )
  header 'Authorization', "Bearer #{@token}"
end

Then('the response status should be {int}') do |status|
  expect(last_response.status).to eq(status)
end

Then('the response should not include {string}') do |key|
    if @json.is_a?(Hash)
      expect(@json).not_to have_key(key)
    else
      expect(@json.first).not_to have_key(key)
    end
end

Then('the response error should be {string}') do |message|
  expect(@json['error']).to eq(message)
end

Then('the response should be an empty list') do
  expect(@json).to eq([])
end

Then('the response error code should be {string}') do |code|
  expect(@json['code']).to eq(code)
end

Then('the response message should be {string}') do |message|
  expect(@json['message']).to eq(message)
end