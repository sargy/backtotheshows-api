require 'json'

# ── Build steps ───────────────────────────────────────────────────────────────

When('I build a booking seat from the factory') do
  @booking_seat = build(:booking_seat)
end

When('I build a booking seat without a price_paid') do
  @booking_seat = build(:booking_seat, price_paid: nil)
end

When('I build a booking seat with price_paid {float}') do |price|
  @booking_seat = build(:booking_seat, price_paid: price)
end

When('I build another booking seat with the same seat and booking') do
  @booking_seat = build(:booking_seat,
    booking: @existing_booking_seat.booking,
    seat:    @existing_booking_seat.seat
  )
end

# ── Existing record setup ─────────────────────────────────────────────────────

Given('a booking seat already exists') do
  @existing_booking_seat = create(:booking_seat)
end

Given('a booking seat exists with price_paid {float}') do |price|
  @booking_seat = create(:booking_seat, price_paid: price)
  @price_band   = @booking_seat.price_band
end

Given('two different bookings exist') do
  @booking_one = create(:booking)
  @booking_two = create(:booking)
end

Given('a booking seat exists') do
  @booking_seat = create(:booking_seat)
  @booking      = @booking_seat.booking
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I create a booking seat for that seat in each booking') do
  pb_one = create(:price_band, performance: @booking_one.performance)
  pb_two = create(:price_band, performance: @booking_two.performance)

  @bs_one = build(:booking_seat, booking: @booking_one, seat: @seat, price_band: pb_one)
  @bs_two = build(:booking_seat, booking: @booking_two, seat: @seat, price_band: pb_two)
end

When('the price band price changes to {float}') do |price|
  @price_band.update!(price: price)
end

# ── Validity assertions ───────────────────────────────────────────────────────

Then('the booking seat should be valid') do
  expect(@booking_seat).to be_valid
end

Then('the booking seat should be invalid') do
  @booking_seat.valid?
  expect(@booking_seat).not_to be_valid
end

Then('the booking seat errors should include {string}') do |message|
  @booking_seat.valid?
  expect(@booking_seat.errors.full_messages.join(' ')).to include(message)
end

Then('both booking seats should be valid') do
  expect(@bs_one).to be_valid
  expect(@bs_two).to be_valid
end

# ── Price snapshot assertion ──────────────────────────────────────────────────

Then('the booking seat price_paid should still be {float}') do |price|
  expect(@booking_seat.reload.price_paid.to_f).to eq(price)
end

# ── Database assertions ───────────────────────────────────────────────────────

Then('there should be {int} booking seats in the database') do |count|
  expect(BookingSeat.count).to eq(count)
end
