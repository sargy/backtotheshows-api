require 'json'

# ── Seat helpers ──────────────────────────────────────────────────────────────

def make_held_seat(number, price: 45.00, session_jti: nil)
  jti  = session_jti || @session.jti
  seat = create(:seat, section: @section, row_label: 'A', seat_number: number)
  pb   = create(:price_band, performance: @performance, name: 'Premium', price: price)
  create(:seat_price_band, seat: seat, performance: @performance, price_band: pb)
  create(:seat_availability, :held,
    seat: seat, performance: @performance, held_by_session_id: jti)
  seat
end

# ── Seat setup steps ──────────────────────────────────────────────────────────

Given('I have {int} seats held by my session') do |count|
  @seats = count.times.map { |i| make_held_seat(i + 1) }
end

Given('I have {int} seat held by my session') do |count|
  @seats = count.times.map { |i| make_held_seat(i + 1) }
end

Given('I have 2 seats held at {float} GBP each') do |price|
  @seats = 2.times.map { |i| make_held_seat(i + 1, price: price) }
end

Given('a seat is held by a different session') do
  @seats = [make_held_seat(1, session_jti: 'other-session-jti')]
end

# ── Booking setup steps ───────────────────────────────────────────────────────

Given('I have a pending booking') do
  @seats   = [make_held_seat(1)]
  @booking = create(:booking, :pending,
    customer:     @customer,
    performance:  @performance,
    total_amount: 45.00
  )
  pb = @seats.first.seat_price_bands.find_by(performance: @performance).price_band
  create(:booking_seat,
    booking: @booking, seat: @seats.first, price_band: pb, price_paid: 45.00)
end

Given('I have a pending booking with an authorised payment') do
  @seats   = [make_held_seat(1)]
  @booking = create(:booking, :pending,
    customer:     @customer,
    performance:  @performance,
    total_amount: 45.00
  )
  pb = @seats.first.seat_price_bands.find_by(performance: @performance).price_band
  create(:booking_seat,
    booking: @booking, seat: @seats.first, price_band: pb, price_paid: 45.00)
  @payment = create(:payment, :authorised,
    booking:                 @booking,
    provider_transaction_id: 'pi_test123abc',
    amount:                  45.00
  )
end

Given('I have a pending booking with no payment') do
  @seats   = [make_held_seat(1)]
  @booking = create(:booking, :pending,
    customer:     @customer,
    performance:  @performance,
    total_amount: 45.00
  )
  pb = @seats.first.seat_price_bands.find_by(performance: @performance).price_band
  create(:booking_seat,
    booking: @booking, seat: @seats.first, price_band: pb, price_paid: 45.00)
end

Given('I have a confirmed booking') do
  @seats   = [make_held_seat(1)]
  @booking = create(:booking, :confirmed,
    customer:     @customer,
    performance:  @performance,
    total_amount: 45.00
  )
  pb = @seats.first.seat_price_bands.find_by(performance: @performance).price_band
  create(:booking_seat,
    booking: @booking, seat: @seats.first, price_band: pb, price_paid: 45.00)
  SeatAvailability.find_by(seat: @seats.first, performance: @performance)&.mark_sold!
end

Given('I have a confirmed booking with seats') do
  @seats   = [make_held_seat(1)]
  @booking = create(:booking, :confirmed,
    customer:     @customer,
    performance:  @performance,
    total_amount: 45.00
  )
  pb = @seats.first.seat_price_bands.find_by(performance: @performance).price_band
  create(:booking_seat,
    booking: @booking, seat: @seats.first, price_band: pb, price_paid: 45.00)
end

Given('another customer has a confirmed booking') do
  other_customer = create(:customer)
  @other_booking = create(:booking, :confirmed,
    customer:     other_customer,
    performance:  @performance,
    total_amount: 45.00
  )
end

# ── Stripe stubs ──────────────────────────────────────────────────────────────

Given('Stripe will successfully authorise the payment') do
end

Given('Stripe will decline the card') do
end

Given('Stripe will successfully capture the payment') do
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I POST to create a booking with those seats') do
  post '/api/v1/bookings',
    'performance_id'  => @performance.id,
    'seat_ids[]'      => @seats.map(&:id),
    'delivery_method' => 'email'
  @json = JSON.parse(last_response.body)
end

When('I POST to create a booking without a token') do
  header 'Authorization', nil
  post '/api/v1/bookings',
    'performance_id' => @performance.id,
    'seat_ids[]'     => @seats.map(&:id)
  @json = JSON.parse(last_response.body)
end

When('I POST to create a booking with a session that has no customer') do
  no_customer_session = Session.create!(
    data: {}, last_seen_at: Time.current, expires_at: 30.minutes.from_now)
  token = JsonWebToken.encode(jti: no_customer_session.jti, exp: 24.hours.from_now.to_i)
  header 'Authorization', "Bearer #{token}"
  post '/api/v1/bookings',
    'performance_id' => @performance.id,
    'seat_ids[]'     => @seats.map(&:id)
  @json = JSON.parse(last_response.body)
end

When('I POST to create a booking with that seat') do
  post '/api/v1/bookings',
    'performance_id' => @performance.id,
    'seat_ids[]'     => @seats.map(&:id)
  @json = JSON.parse(last_response.body)
end

When('I POST to create a booking with no seats') do
  post '/api/v1/bookings',
    'performance_id' => @performance.id
  @json = JSON.parse(last_response.body)
end

When('I POST the payment details for the booking') do
  post "/api/v1/bookings/#{@booking.id}/payment",
    'provider_token' => 'tok_visa'
  @json = JSON.parse(last_response.body)
end

When('I POST payment details without a provider_token') do
  post "/api/v1/bookings/#{@booking.id}/payment"
  @json = JSON.parse(last_response.body)
end

When('I POST to confirm the booking with terms accepted') do
  post "/api/v1/bookings/#{@booking.id}/confirm",
    'terms_accepted' => 'true'
  @json = JSON.parse(last_response.body)
end

When('I POST to confirm the booking without accepting terms') do
  post "/api/v1/bookings/#{@booking.id}/confirm",
    'terms_accepted' => 'false'
  @json = JSON.parse(last_response.body)
end

When('I GET the booking') do
  get "/api/v1/bookings/#{@booking.id}"
  @json = JSON.parse(last_response.body)
end

When('I GET the booking without a token') do
  header 'Authorization', nil
  get "/api/v1/bookings/#{@booking.id}"
  @json = JSON.parse(last_response.body)
end

When('I GET that booking') do
  get "/api/v1/bookings/#{@other_booking.id}"
  @json = JSON.parse(last_response.body)
end

# ── Response assertions ───────────────────────────────────────────────────────

Then('the response should include a booking_reference starting with {string}') do |prefix|
  expect(@json['booking']['booking_reference']).to start_with(prefix)
end

Then('the response should include a booking_reference') do
  expect(@json['booking']['booking_reference']).to be_present
end

Then('the booking_status should be {string}') do |status|
  expect(@json.dig('booking', 'booking_status')).to eq(status)
end

Then('the total_amount should be {float}') do |amount|
  expect(@json.dig('booking', 'total_amount').to_f).to eq(amount)
end

Then('the response should include a message about T&Cs') do
  expect(@json['message']).to include('terms and conditions')
end

Then('the response should include tickets') do
  expect(@json['tickets']).to be_present
  expect(@json['tickets']).not_to be_empty
end

Then('each ticket should include seat details') do
  @json['tickets'].each do |ticket|
    expect(ticket['seat']).to be_present
    expect(ticket['seat']['row_label']).to be_present
    expect(ticket['seat']['seat_number']).to be_present
  end
end

Then('the response should include performance details') do
  expect(@json.dig('booking', 'performance', 'show', 'title')).to be_present
  expect(@json.dig('booking', 'performance', 'venue', 'name')).to be_present
end

# ── Database assertions ───────────────────────────────────────────────────────

Then('{int} booking_seat records should exist') do |count|
  expect(BookingSeat.count).to eq(count)
end

Then('no booking should be created') do
  expect(Booking.count).to eq(0)
end

Then('a payment record should exist with status {string}') do |status|
  expect(Payment.last&.status).to eq(status)
end

Then('the payment captured_at should be nil') do
  expect(Payment.last&.captured_at).to be_nil
end

Then('no payment record should be created') do
  expect(Payment.count).to eq(0)
end

Then('the payment status should be updated to {string}') do |status|
  expect(@payment.reload.status).to eq(status)
end

Then('the booking should still be pending') do
  expect(@booking.reload.booking_status).to eq('pending')
end

Then('the session should contain the booking_confirmed reference') do
  expect(@session.reload.data['booking_confirmed']).to eq(@booking.reload.booking_reference)
end

# ── Seat availability assertions ──────────────────────────────────────────────

Then('the seats should still be held not sold') do
  @seats.each do |seat|
    avail = SeatAvailability.find_by(seat: seat, performance: @performance)
    expect(avail.status).to eq('held')
  end
end

Then('the seats should be marked as sold') do
  @seats.each do |seat|
    avail = SeatAvailability.find_by(seat: seat, performance: @performance)
    expect(avail.reload.status).to eq('sold')
  end
end

Then('the seat hold should be extended to at least {int} minutes from now') do |minutes|
  @seats.each do |seat|
    avail = SeatAvailability.find_by(seat: seat, performance: @performance)
    expect(avail.reload.held_until).to be_within(10.seconds).of(minutes.minutes.from_now)
  end
end
