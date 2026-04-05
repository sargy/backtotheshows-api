require 'json'

# ── Background helpers ────────────────────────────────────────────────────────

Given('a performance exists for that show and venue') do
  @performance = create(:performance,
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(2026, 6, 10, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 10, 18, 30)
  )
end

Given('a section exists for the venue') do
  @section = create(:section, venue: @venue)
end

Given('a seat exists in that section') do
  @seat = create(:seat, section: @section)
end

Given('a second performance exists') do
  @second_performance = create(:performance,
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(2026, 6, 11, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 11, 18, 30)
  )
end

# ── Creation steps ────────────────────────────────────────────────────────────

When('I create a seat availability with status {string}') do |status|
  @sa = SeatAvailability.new(
    seat:        @seat,
    performance: @performance,
    status:      status
  )
end

When('I create a held seat availability without a held_until') do
  @sa = SeatAvailability.new(
    seat:               @seat,
    performance:        @performance,
    status:             'held',
    held_until:         nil,
    held_by_session_id: SecureRandom.uuid
  )
end

When('I create a held seat availability without a held_by_session_id') do
  @sa = SeatAvailability.new(
    seat:               @seat,
    performance:        @performance,
    status:             'held',
    held_until:         15.minutes.from_now,
    held_by_session_id: nil
  )
end

Given('a seat availability record already exists for this seat and performance') do
  SeatAvailability.create!(
    seat:        @seat,
    performance: @performance,
    status:      'available'
  )
end

When('I create another seat availability for the same seat and performance') do
  @sa = SeatAvailability.new(
    seat:        @seat,
    performance: @performance,
    status:      'available'
  )
end

When('I create a seat availability for the same seat on the second performance') do
  @sa = SeatAvailability.new(
    seat:        @seat,
    performance: @second_performance,
    status:      'available'
  )
end

# ── State setup ───────────────────────────────────────────────────────────────

Given('an available seat availability exists') do
  @sa = create(:seat_availability, :available,
    seat: @seat, performance: @performance)
end

Given('a held seat availability exists') do
  @sa = create(:seat_availability, :held,
    seat: @seat, performance: @performance)
end

Given('a sold seat availability exists') do
  @sa = create(:seat_availability, :sold,
    seat: @seat, performance: @performance)
end

Given('an expired held seat availability exists') do
  @sa = create(:seat_availability, :held_expired,
    seat: @seat, performance: @performance)
end

Given('a held seat availability exists with session jti {string}') do |jti|
  @sa = create(:seat_availability, :held,
    seat:               @seat,
    performance:        @performance,
    held_by_session_id: jti
  )
end

# Steps for creating records on *different* seats (for scope tests)

Given('a held seat availability exists for a different seat') do
  other_seat = create(:seat, section: @section, seat_number: 99)
  create(:seat_availability, :held,
    seat:        other_seat,
    performance: @performance
  )
end

Given('a sold seat availability exists for a different seat') do
  other_seat = create(:seat, section: @section, seat_number: 98)
  create(:seat_availability, :sold,
    seat:        other_seat,
    performance: @performance
  )
end

Given('an expired held seat availability exists for a different seat') do
  other_seat = create(:seat, section: @section, seat_number: 97)
  create(:seat_availability, :held_expired,
    seat:        other_seat,
    performance: @performance
  )
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I place a hold with session jti {string}') do |jti|
  @sa.place_hold!(jti)
end

When('I place a hold with session jti {string} for {int} minutes') do |jti, mins|
  @sa.place_hold!(jti, duration_minutes: mins)
end

When('I release the hold') do
  @sa.release_hold!
end

When('I mark the seat as sold') do
  @sa.mark_sold!
end

When('I query the available scope') do
  @results = SeatAvailability.available
end

When('I query the expired_holds scope') do
  @results = SeatAvailability.expired_holds
end

When('I query the active_holds scope') do
  @results = SeatAvailability.active_holds
end

# ── Basic validity assertions ─────────────────────────────────────────────────

Then('the seat availability should be valid') do
  expect(@sa).to be_valid
end

Then('the seat availability should be invalid') do
  expect(@sa).not_to be_valid
end

Then('the seat availability should be persisted') do
  @sa.save!
  expect(@sa).to be_persisted
end

Then('the seat availability errors should include {string}') do |message|
  @sa.valid?
  expect(@sa.errors.full_messages.join(' ')).to include(message)
end

# ── Predicate assertions ──────────────────────────────────────────────────────

Then('the seat availability should be available') do
  expect(@sa.available?).to be true
end

Then('the seat availability should be held') do
  expect(@sa.held?).to be true
end

Then('the seat availability should be sold') do
  expect(@sa.sold?).to be true
end

Then('the seat availability should be expired') do
  expect(@sa.expired?).to be true
end

Then('the seat availability should not be expired') do
  expect(@sa.expired?).to be false
end

Then('the seat availability should have an active hold') do
  expect(@sa.active_hold?).to be true
end

Then('the seat availability should be held by {string}') do |jti|
  expect(@sa.held_by?(jti)).to be true
end

Then('the seat availability should not be held by {string}') do |jti|
  expect(@sa.held_by?(jti)).to be false
end

# ── State assertions ──────────────────────────────────────────────────────────

Then('the seat availability status should be {string} - model') do |status|
  expect(@sa.reload.status).to eq(status)
end

Then('the held_by_session_id should be {string}') do |jti|
  expect(@sa.reload.held_by_session_id).to eq(jti)
end

Then('the held_by_session_id should be nil') do
  expect(@sa.reload.held_by_session_id).to be_nil
end

Then('the held_until should be nil') do
  expect(@sa.reload.held_until).to be_nil
end

Then('the held_until should be approximately {int} minutes from now - model') do |mins|
  expect(@sa.reload.held_until)
    .to be_within(5.seconds).of(mins.minutes.from_now)
end

# ── Scope assertions ──────────────────────────────────────────────────────────

Then('I should get {int} seat availability back') do |count|
  expect(@results.count).to eq(count)
end

Then('I should get {int} seat availabilities back') do |count|
  expect(@results.count).to eq(count)
end
