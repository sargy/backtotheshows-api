require 'json'

# ── Seat setup helpers ────────────────────────────────────────────────────────

def make_section(name:, type: 'Seated', order: 1)
  create(:section,
    venue:         @venue,
    name:          name,
    section_type:  type,
    display_order: order
  )
end

def make_seat(section:, row: 'A', number: 1, accessible: false, restricted: false, notes: nil)
  create(:seat,
    section:             section,
    row_label:           row,
    seat_number:         number,
    is_accessible:       accessible,
    has_restricted_view: restricted,
    notes:               notes
  )
end

def make_price_band(name: 'A Reserve', price: 30.00)
  create(:price_band,
    performance: @performance,
    name:        name,
    price:       price,
    currency:    'GBP'
  )
end

def assign_seat(seat, band)
  create(:seat_price_band,
    seat:        seat,
    performance: @performance,
    price_band:  band
  )
end

# ── Seat setup steps ──────────────────────────────────────────────────────────

Given('the performance has seats') do
  section = make_section(name: 'Stalls')
  band    = make_price_band
  3.times { |i| assign_seat(make_seat(section: section, number: i + 1), band) }
end

Given('the performance has seats with no availability records') do
  section = make_section(name: 'Stalls')
  band    = make_price_band
  3.times { |i| assign_seat(make_seat(section: section, number: i + 1), band) }
  # Deliberately do NOT create any SeatAvailability records
end

Given('the performance has {int} stalls seats and {int} circle seats') do |stalls_count, circle_count|
  stalls  = make_section(name: 'Stalls', order: 1)
  circle  = make_section(name: 'Circle', order: 2)
  premium = make_price_band(name: 'Premium', price: 45.00)
  reserve = make_price_band(name: 'A Reserve', price: 30.00)

  stalls_count.times { |i| assign_seat(make_seat(section: stalls, number: i + 1), premium) }
  circle_count.times { |i| assign_seat(make_seat(section: circle, number: i + 1), reserve) }
end

Given('the performance has seats in the {string} section of type {string}') do |name, type|
  @section = make_section(name: name, type: type)
  band     = make_price_band
  3.times  { |i| assign_seat(make_seat(section: @section, number: i + 1), band) }
end

Given('the performance has seats priced at {float} GBP in the {string} band') do |price, band_name|
  section = make_section(name: 'Stalls')
  band    = make_price_band(name: band_name, price: price)
  3.times { |i| assign_seat(make_seat(section: section, number: i + 1), band) }
end

Given('the performance has seats in stalls and circle sections') do
  stalls  = make_section(name: 'Stalls', order: 1)
  circle  = make_section(name: 'Circle', order: 2)
  premium = make_price_band(name: 'Premium', price: 45.00)
  reserve = make_price_band(name: 'A Reserve', price: 30.00)

  3.times { |i| assign_seat(make_seat(section: stalls, number: i + 1), premium) }
  3.times { |i| assign_seat(make_seat(section: circle, number: i + 1), reserve) }
end

Given('the performance has an available seat') do
  section = make_section(name: 'Stalls')
  band    = make_price_band
  @seat   = make_seat(section: section, number: 1)
  assign_seat(@seat, band)
  SeatAvailability.create!(
    seat:        @seat,
    performance: @performance,
    status:      'available'
  )
end

Given('the performance has a held seat') do
  section = make_section(name: 'Stalls')
  band    = make_price_band
  @seat   = make_seat(section: section, number: 1)
  assign_seat(@seat, band)
  SeatAvailability.create!(
    seat:               @seat,
    performance:        @performance,
    status:             'held',
    held_until:         15.minutes.from_now,
    held_by_session_id: SecureRandom.uuid
  )
end

Given('the performance has a sold seat') do
  section = make_section(name: 'Stalls')
  band    = make_price_band
  @seat   = make_seat(section: section, number: 1)
  assign_seat(@seat, band)
  SeatAvailability.create!(
    seat:        @seat,
    performance: @performance,
    status:      'sold'
  )
end

Given('the performance has an accessible seat in row {string} seat {int}') do |row, number|
  section = make_section(name: 'Stalls')
  band    = make_price_band
  seat    = make_seat(section: section, row: row, number: number, accessible: true)
  assign_seat(seat, band)
end

Given('the performance has a restricted view seat') do
  section = make_section(name: 'Circle')
  band    = make_price_band
  seat    = make_seat(section: section, number: 1, restricted: true, notes: 'Pillar obstruction')
  assign_seat(seat, band)
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I request the seats for the performance') do
  get "/api/v1/performances/#{@performance.id}/seats"
  @json = JSON.parse(last_response.body)
end

When('I request the seats for performance id {int}') do |id|
  get "/api/v1/performances/#{id}/seats"
  @json = JSON.parse(last_response.body)
end

# ── Assertions ────────────────────────────────────────────────────────────────

Then('the response should contain {int} seats') do |count|
  expect(@json.length).to eq(count)
end

Then('each seat should include a section name of {string}') do |name|
  expect(@json.all? { |s| s['section']['name'] == name }).to be true
end

Then('each seat should include a section type of {string}') do |type|
  expect(@json.all? { |s| s['section']['section_type'] == type }).to be true
end

Then('each seat should include a price band of {string}') do |band|
  expect(@json.all? { |s| s['pricing']['price_band'] == band }).to be true
end

Then('each seat should include a price of {float}') do |price|
  expect(@json.all? { |s| s['pricing']['price'] == price }).to be true
end

Then('each seat should include a currency of {string}') do |currency|
  expect(@json.all? { |s| s['pricing']['currency'] == currency }).to be true
end

Then('the seat availability should be {string}') do |status|
  expect(@json.first['availability']).to eq(status)
end

Then('all seats should have availability of {string}') do |status|
  expect(@json.all? { |s| s['availability'] == status }).to be true
end

Then('stalls seats should appear before circle seats') do
  sections = @json.map { |s| s['section']['name'] }
  first_circle = sections.index('Circle')
  last_stalls  = sections.rindex('Stalls')
  expect(last_stalls).to be < first_circle
end

Then('the seat with seat number {int} should be marked as accessible') do |number|
  seat = @json.find { |s| s['seat_number'] == number }
  expect(seat['is_accessible']).to be true
end

Then('one seat should be marked as having a restricted view') do
  restricted = @json.select { |s| s['has_restricted_view'] }
  expect(restricted.length).to eq(1)
end