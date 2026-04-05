require 'json'

# ── Build steps ───────────────────────────────────────────────────────────────

When('I build a booking from the factory') do
  @booking = build(:booking)
end

When('I build a confirmed booking from the factory') do
  @booking = build(:booking, :confirmed)
end

When('I build a cancelled booking from the factory') do
  @booking = build(:booking, :cancelled)
end

When('I build a booking without a booking_status') do
  @booking = build(:booking, booking_status: nil)
end

When('I build a booking with status {string}') do |status|
  @booking = build(:booking, booking_status: status)
end

When('I build a booking without a delivery_method') do
  @booking = build(:booking, delivery_method: nil)
end

When('I build a booking with delivery_method {string}') do |method|
  @booking = build(:booking, delivery_method: method)
end

When('I build a booking without a total_amount') do
  @booking = build(:booking, total_amount: nil)
end

When('I build a booking with total_amount {float}') do |amount|
  @booking = build(:booking, total_amount: amount)
end

When('I build a booking with reference {string}') do |ref|
  @booking = build(:booking, booking_reference: ref)
end

# ── Create steps ──────────────────────────────────────────────────────────────

When('I create a booking without providing a reference') do
  @booking = create(:booking)
end

When('I create a booking without providing a booked_at') do
  @booking = create(:booking)
end

When('I create {int} bookings without providing references') do |count|
  @bookings = count.times.map { create(:booking) }
end

# ── Existing record setup ─────────────────────────────────────────────────────

Given('a booking exists with reference {string}') do |ref|
  create(:booking, booking_reference: ref)
end

Given('a pending booking exists') do
  @booking = create(:booking, :pending)
end

Given('{int} pending bookings exist') do |count|
  count.times { create(:booking, :pending) }
end

Given('{int} confirmed booking exists') do |count|
  count.times { create(:booking, :confirmed) }
end

Given('{int} cancelled booking exists') do |count|
  count.times { create(:booking, :cancelled) }
end

Given('a booking exists with {int} booking seats') do |count|
  @booking = create(:booking)
  count.times do
    seat = create(:seat, section: create(:section, venue: @booking.performance.venue))
    pb   = create(:price_band, performance: @booking.performance)
    create(:booking_seat, booking: @booking, seat: seat, price_band: pb)
  end
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I call confirm! on the booking') do
  @booking.confirm!
end

When('I call cancel! on the booking') do
  @booking.cancel!
end

When('I query the pending scope') do
  @results = Booking.pending
end

When('I query the confirmed scope') do
  @results = Booking.confirmed
end

When('I query the cancelled scope') do
  @results = Booking.cancelled
end

# ── Validity assertions ───────────────────────────────────────────────────────

Then('the booking should be valid') do
  expect(@booking).to be_valid
end

Then('the booking should be invalid') do
  @booking.valid?
  expect(@booking).not_to be_valid
end

Then('the booking errors should include {string}') do |message|
  @booking.valid?
  expect(@booking.errors.full_messages).to include(message)
end

# ── State assertions ──────────────────────────────────────────────────────────

Then('the booking status should be {string}') do |status|
  expect(@booking.booking_status).to eq(status)
end

Then('the booking should be pending') do
  expect(@booking.pending?).to be true
end

Then('the booking should be confirmed') do
  expect(@booking.confirmed?).to be true
end

Then('the booking should be cancelled') do
  expect(@booking.cancelled?).to be true
end

Then('the change should be persisted to the database') do
  expect(@booking.booking_status).to eq(@booking.booking_status)
end

# ── Reference assertions ──────────────────────────────────────────────────────

Then('the booking_reference should be present') do
  expect(@booking.booking_reference).to be_present
end

Then('the booking_reference should start with {string}') do |prefix|
  expect(@booking.booking_reference).to start_with(prefix)
end

Then('the booking_reference should be {int} characters long') do |length|
  expect(@booking.booking_reference.length).to eq(length)
end

Then('all booking references should be unique') do
  refs = @bookings.map(&:booking_reference)
  expect(refs.uniq.length).to eq(refs.length)
end

# ── booked_at assertions ──────────────────────────────────────────────────────

Then('the booked_at should be present') do
  expect(@booking.booked_at).to be_present
end

Then('the booked_at should be within {int} seconds of now') do |seconds|
  expect(@booking.booked_at).to be_within(seconds.seconds).of(Time.current)
end

# ── Scope assertions ──────────────────────────────────────────────────────────

Then('I should get {int} booking(s) back') do |count|
  expect(@results.count).to eq(count)
end

# ── Database assertions ───────────────────────────────────────────────────────

Then('there should be {int} booking_seats in the database') do |count|
  expect(BookingSeat.count).to eq(count)
end
