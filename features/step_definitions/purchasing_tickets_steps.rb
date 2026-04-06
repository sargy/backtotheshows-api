
      def performance_summary(performance)
        {
          id:                   performance.id,
          performance_datetime: performance.performance_datetime,
          doors_open_datetime:  performance.doors_open_datetime,
          status:               performance.status,
          show: {
            id:               performance.show.id,
            title:            performance.show.title,
            age_guidance:     performance.show.age_guidance,
            duration_minutes: performance.show.duration_minutes
          },
          venue: {
            id:      performance.venue.id,
            name:    performance.venue.name,
            address: performance.venue.address
          }
        }
      end

      def performance_detail(performance)
        {
          id:                   performance.id,
          performance_datetime: performance.performance_datetime,
          doors_open_datetime:  performance.doors_open_datetime,
          status:               performance.status,
          show: {
            id:               performance.show.id,
            title:            performance.show.title,
            description:      performance.show.description,
            age_guidance:     performance.show.age_guidance,
            duration_minutes: performance.show.duration_minutes
          },
          venue: {
            id:       performance.venue.id,
            name:     performance.venue.name,
            address:  performance.venue.address,
            capacity: performance.venue.capacity
          }
        }
      end

      def seat_response(seat)
        {
          id:                  seat.id,
          row_label:           seat.row_label,
          seat_number:         seat.seat_number,
          is_accessible:       seat.is_accessible,
          has_restricted_view: seat.has_restricted_view,
          notes:               seat.notes,
          section: {
            name:         seat.section_name,
            section_type: seat.section_type
          },
          pricing: {
            price_band: seat.price_band_name,
            price:      seat.price.to_f,
            currency:   seat.currency
          }
        }
      end


Given('tickets are on sale') do
  load Rails.root.join('db/seeds.rb')
end

Given('I am not a registered customer') do
  @customer_email = Faker::Internet.email

  post '/api/v1/auth/guest'
  expect(last_response.status).to eq(201)

  token = JSON.parse(last_response.body)['token']
  header 'Authorization', "Bearer #{token}"

  decoded = JsonWebToken.decode(token)
  @jti = decoded[:jti]
  expect(@jti).to be_present

  session = Session.find_by(jti: @jti)
  
  expect(session).to be_present
  expect(session.jti).to eq(@jti)
end

When('I view the performances') do
  get '/api/v1/performances'
  expect(last_response.status).to eq(200)
  @performances = JSON.parse(last_response.body)
end

Then('I should see all performances') do
  expect(@performances.size).to eq(Performance.all.count)

  performances = Performance.includes(:show, :venue).order(:performance_datetime)
  expect(JSON.parse(performances.all.map { |p| performance_summary(p) }.to_json)).to eq(@performances)
end

When('I get details of a single performance') do
  @performance_id = @performances.first['id']
  get "/api/v1/performances/#{@performance_id}"
  expect(last_response.status).to eq(200)
  @performance = JSON.parse(last_response.body)
end

Then('I should see the details of the performance including show and venue') do
  expect(JSON.parse(performance_detail(Performance.find(@performance_id)).to_json)).to eq(@performance)
end

When('I view the the seats for the performance') do
  get "/api/v1/performances/#{@performance_id}/seats"
  expect(last_response.status).to eq(200)
  @seats = JSON.parse(last_response.body)
  expect(@seats.size).to eq(Performance.find(@performance_id).seats.count)
end

Then('I should see the details of seats including the type and price of the seat') do
  seats = Seat
    .joins(:section, seat_price_bands: :price_band)
    .where(seat_price_bands: { performance_id: @performance_id })
    .select(
      "seats.id",
      "seats.row_label",
      "seats.seat_number",
      "seats.is_accessible",
      "seats.has_restricted_view",
      "seats.notes",
      "sections.name       AS section_name",
      "sections.section_type",
      "price_bands.name    AS price_band_name",
      "price_bands.price",
      "price_bands.currency"
    )
    .order("sections.display_order, seats.row_label, seats.seat_number")
  expect(JSON.parse(seats.all.map { |s| seat_response(s) }.to_json)).to eq(@seats)
end

When('I select seats for the performance') do
  post "/api/v1/performances/#{@performance_id}/seats/#{@seats.first['id']}/hold"
  expect(last_response.status).to eq(201)
end

Then('the service holds the seats for the customer') do
  expect(SeatAvailability.count).to eq(1)
  expect(SeatAvailability.first.seat.id).to eq(@seats.first['id'])
  expect(SeatAvailability.all.first.held_by_session_id).to eq(@jti)
end

When('I entry my details to purchase the seats') do
  post '/api/v1/customers', base_params(email_address: @customer_email)
  expect(last_response.status).to eq(201)
end

Then('the service captures the customer details') do
  expect(Customer.count).to eq(1)
  expect(Customer.first.email_address).to eq(@customer_email)
  expect(Customer.first.first_name).to eq('John')
  expect(Customer.first.last_name).to eq('Smith')
  expect(Customer.first.phone).to eq('07700900123')
  expect(Customer.first.is_guest).to eq(true)
  
  expect(Session.first.data['customer_id']).to eq(Customer.first.id)
  expect(Session.first.data['email_address']).to eq(@customer_email)
  expect(Session.first.data['first_name']).to eq('John')
  expect(Session.first.data['last_name']).to eq('Smith')
  expect(Session.first.data['is_guest']).to eq(true)
end

Then('the service creates a booking') do
  post '/api/v1/bookings',
    'performance_id'  => @performance_id,
    'seat_ids[]'      => ["#{@seats.first['id']}"],
    'delivery_method' => 'email'
  expect(last_response.status).to eq(201)
  @booking_id = JSON.parse(last_response.body)['booking']['id']
end

When('I complete the payment entry') do
  post "/api/v1/bookings/#{@booking_id}/payment",
    'provider_token' => 'tok_visa'
  expect(last_response.status).to eq(201)
end

Then('the service captures the provider\'s reference token') do
  expect(Payment.first.provider_transaction_id).to eq(JSON.parse(last_response.body)['payment']['provider_transaction_id'])
end

When('I agreed to the terms & conditions and confirm the booking') do
  post "/api/v1/bookings/#{@booking_id}/confirm",
    'terms_accepted' => 'true'
  expect(last_response.status).to eq(200)
end

Then('the service completes the booking') do
  expect(JSON.parse(last_response.body)['message']).to eq('Booking confirmed. Your tickets have been issued.')
end

Then('I should see the details of the booking') do
  get "/api/v1/bookings/#{@booking_id}"
  expect(last_response.status).to eq(200)
  expect(JSON.parse(last_response.body)['booking']['booking_status']).to eq('confirmed')
end
