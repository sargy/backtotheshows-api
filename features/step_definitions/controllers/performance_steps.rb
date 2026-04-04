require 'json'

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

Given('I am authenticated as a guest customer') do
  @customer = create(:customer, is_guest: true)
  @session  = Session.create!(
    data:         { user_id: @customer.id, is_guest: true },
    last_seen_at: Time.current,
    expires_at:   30.minutes.from_now
  )
  @auth_headers = { 'Authorization' => "Bearer #{@session.jti}" }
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

Given('a performance on {string} exists for that show and venue') do |date|
  d = Date.parse(date)
  create(:performance,
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(d.year, d.month, d.day, 19, 30),
    doors_open_datetime:  Time.new(d.year, d.month, d.day, 18, 30),
    status:               'scheduled'
  )
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I request all performances') do
  get '/api/v1/performances', headers: @auth_headers
  @json = JSON.parse(last_response.body)
end

When('I request all performances without a token') do
  get '/api/v1/performances'
  @json = JSON.parse(last_response.body)
end

When('I request that performance by id') do
  get "/api/v1/performances/#{@performance.id}", headers: @auth_headers
  @json = JSON.parse(last_response.body)
end

When('I request that performance by id without a token') do
  get "/api/v1/performances/#{@performance.id}"
  @json = JSON.parse(last_response.body)
end

When('I request performance with id {int}') do |id|
  get "/api/v1/performances/#{id}", headers: @auth_headers
  @json = JSON.parse(last_response.body)
end

# ── Assertions — status ───────────────────────────────────────────────────────

Then('the response status should be {int}') do |status|
  expect(last_response.status).to eq(status)
end

# ── Assertions — index ────────────────────────────────────────────────────────

Then('the response should be an empty list') do
  expect(@json).to eq([])
end

Then('the response should contain {int} performance') do |count|
  expect(@json.length).to eq(count)
end

Then('the performance should include the show title {string}') do |title|
  expect(@json.first['show']['title']).to eq(title)
end

Then('the performance should include the venue name {string}') do |name|
  expect(@json.first['venue']['name']).to eq(name)
end

Then('the performance should include the status {string}') do |status|
  expect(@json.first['status']).to eq(status)
end

Then('the performance should not include {string}') do |key|
  expect(@json.first).not_to have_key(key)
end

Then('the show in the response should not include {string}') do |key|
  expect(@json.first['show']).not_to have_key(key)
end

Then('the venue in the response should not include {string}') do |key|
  expect(@json.first['venue']).not_to have_key(key)
end

Then('the performances should be ordered by date ascending') do
  dates = @json.map { |p| Time.parse(p['performance_datetime']) }
  expect(dates).to eq(dates.sort)
end

# ── Assertions — show (detail) ────────────────────────────────────────────────

Then('the response should include the show title {string}') do |title|
  expect(@json['show']['title']).to eq(title)
end

Then('the response should include the show description') do
  expect(@json['show']['description']).to be_present
end

Then('the response should include the venue capacity') do
  expect(@json['venue']['capacity']).to be_present
end

Then('the response should not include {string}') do |key|
  expect(@json).not_to have_key(key)
end

Then('the response error should be {string}') do |message|
  expect(@json['error']).to eq(message)
end
