require 'rails_helper'

RSpec.describe 'Bookings API', type: :request do

  # ── shared setup ─────────────────────────────────────────────────────────────

  let(:venue)   { create(:venue) }
  let(:show)    { create(:show) }
  let(:section) { create(:section, venue: venue, display_order: 1) }

  let(:performance) do
    create(:performance, show: show, venue: venue,
      performance_datetime: Time.new(2026, 6, 10, 19, 30),
      doors_open_datetime:  Time.new(2026, 6, 10, 18, 30))
  end

  let(:customer) { create(:customer) }

  let(:session) do
    Session.create!(
      data:         { 'customer_id' => customer.id, 'is_guest' => false },
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    )
  end

  def auth_headers(s = session)
    token = JsonWebToken.encode(jti: s.jti, exp: 24.hours.from_now.to_i)
    { 'Authorization' => "Bearer #{token}" }
  end

  let(:headers) { auth_headers }

  def make_seat(number)
    seat       = create(:seat, section: section, row_label: 'A', seat_number: number)
    price_band = create(:price_band, performance: performance, name: 'Premium', price: 45.00)
    create(:seat_price_band, seat: seat, performance: performance, price_band: price_band)
    create(:seat_availability, :held,
      seat: seat, performance: performance, held_by_session_id: session.jti)
    seat
  end

  # ── POST /api/v1/bookings ─────────────────────────────────────────────────────

  describe 'POST /api/v1/bookings' do
    context 'when unauthenticated' do
      it 'returns 401' do
        post '/api/v1/bookings'
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when session has no customer' do
      it 'returns 422' do
        session_no_customer = Session.create!(
          data: {}, last_seen_at: Time.current, expires_at: 30.minutes.from_now)
        post '/api/v1/bookings', headers: auth_headers(session_no_customer)
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'with no seat_ids' do
      it 'returns 422' do
        post '/api/v1/bookings',
          params:  { performance_id: performance.id },
          headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'with valid held seats' do
      let!(:seat_one) { make_seat(1) }
      let!(:seat_two) { make_seat(2) }

      let(:valid_params) do
        {
          performance_id:  performance.id,
          seat_ids:        [seat_one.id, seat_two.id],
          delivery_method: 'email'
        }
      end

      before { post '/api/v1/bookings', params: valid_params, headers: headers }

      it 'returns 201 created' do
        expect(response).to have_http_status(:created)
      end

      it 'creates a booking record' do
        expect(Booking.count).to eq(1)
      end

      it 'creates booking_seat records' do
        expect(BookingSeat.count).to eq(2)
      end

      it 'returns the booking reference' do
        json = JSON.parse(response.body)
        expect(json['booking']['booking_reference']).to start_with('BTS-')
      end

      it 'returns pending status' do
        json = JSON.parse(response.body)
        expect(json['booking']['booking_status']).to eq('pending')
      end

      it 'calculates total_amount server side' do
        json = JSON.parse(response.body)
        expect(json['booking']['total_amount'].to_f).to eq(90.00)
      end

      it 'returns seat details' do
        json = JSON.parse(response.body)
        expect(json['booking']['seats'].length).to eq(2)
      end

      it 'returns performance details' do
        json = JSON.parse(response.body)
        expect(json['booking']['performance']['show']['title']).to eq(show.title)
      end

      it 'extends seat holds to 10 minutes' do
        avail = SeatAvailability.find_by(seat: seat_one, performance: performance)
        expect(avail.held_until).to be_within(5.seconds).of(10.minutes.from_now)
      end

      it 'keeps seats as held not sold' do
        avail = SeatAvailability.find_by(seat: seat_one, performance: performance)
        expect(avail.status).to eq('held')
      end
    end

    context 'when seat is not held by this session' do
      let!(:seat) do
        s = create(:seat, section: section, row_label: 'A', seat_number: 1)
        pb = create(:price_band, performance: performance)
        create(:seat_price_band, seat: s, performance: performance, price_band: pb)
        create(:seat_availability, :held,
          seat: s, performance: performance, held_by_session_id: 'other-session-jti')
        s
      end

      it 'returns 409 conflict' do
        post '/api/v1/bookings',
          params:  { performance_id: performance.id, seat_ids: [seat.id] },
          headers: headers
        expect(response).to have_http_status(:conflict)
      end

      it 'does not create a booking' do
        post '/api/v1/bookings',
          params:  { performance_id: performance.id, seat_ids: [seat.id] },
          headers: headers
        expect(Booking.count).to eq(0)
      end
    end
  end

  # ── POST /api/v1/bookings/:id/payment ────────────────────────────────────────

  describe 'POST /api/v1/bookings/:id/payment' do
    let!(:seat)    { make_seat(1) }
    let!(:booking) { create(:booking, customer: customer, performance: performance, total_amount: 45.00) }
    let!(:booking_seat) do
      pb = seat.seat_price_bands.find_by(performance: performance).price_band
      create(:booking_seat, booking: booking, seat: seat, price_band: pb, price_paid: 45.00)
    end

    let(:payment_intent_double) do
      double('PaymentIntent',
        id: 'pi_test123abc',
        payment_method_details: double(card: double(last4: '4242'))
      )
    end

    context 'with a valid provider_token' do
      before do
        post "/api/v1/bookings/#{booking.id}/payment",
          params:  { provider_token: 'tok_visa' },
          headers: headers
      end

      it 'returns 201 created' do
        expect(response).to have_http_status(:created)
      end

      it 'creates a payment record' do
        expect(Payment.count).to eq(1)
      end

      it 'sets payment status to authorised' do
        expect(Payment.last.status).to eq('authorised')
      end

      it 'stores the provider_transaction_id' do
        expect(Payment.last.provider_transaction_id).to eq('3ec2f4c7-e27f-46b3-8f9d-f5924ab0ee14')
      end

      it 'stores card_last_four' do
        expect(Payment.last.card_last_four).to eq('1701')
      end

      it 'does not capture the payment yet' do
        expect(Payment.last.captured_at).to be_nil
      end

      it 'extends seat holds to 10 minutes' do
        avail = SeatAvailability.find_by(seat: seat, performance: performance)
        expect(avail.held_until).to be_within(5.seconds).of(10.minutes.from_now)
      end

      it 'keeps seats as held not sold' do
        avail = SeatAvailability.find_by(seat: seat, performance: performance)
        expect(avail.status).to eq('held')
      end

      it 'returns a message to accept T&Cs' do
        json = JSON.parse(response.body)
        expect(json['message']).to include('terms and conditions')
      end
    end

    context 'when provider_token is missing' do
      it 'returns 422' do
        post "/api/v1/bookings/#{booking.id}/payment",
          params:  {},
          headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'when booking is already confirmed' do
      before { booking.confirm! }

      it 'returns 422' do
        post "/api/v1/bookings/#{booking.id}/payment",
          params:  { provider_token: 'tok_visa' },
          headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end

    context 'when booking belongs to a different customer' do
      let(:other_customer) { create(:customer) }
      let(:other_booking)  { create(:booking, customer: other_customer, performance: performance) }

      it 'returns 404' do
        post "/api/v1/bookings/#{other_booking.id}/payment",
          params:  { provider_token: 'tok_visa' },
          headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end

  # ── POST /api/v1/bookings/:id/confirm ────────────────────────────────────────

  describe 'POST /api/v1/bookings/:id/confirm' do
    let!(:seat)    { make_seat(1) }
    let!(:booking) { create(:booking, customer: customer, performance: performance, total_amount: 45.00) }
    let!(:booking_seat) do
      pb = seat.seat_price_bands.find_by(performance: performance).price_band
      create(:booking_seat, booking: booking, seat: seat, price_band: pb, price_paid: 45.00)
    end
    let!(:payment) do
      create(:payment, :authorised,
        booking:                booking,
        provider_transaction_id: 'pi_test123abc',
        amount:                 45.00
      )
    end

    context 'with terms accepted' do
      before do
        post "/api/v1/bookings/#{booking.id}/confirm",
          params:  { terms_accepted: true },
          headers: headers
      end

      it 'returns 200 ok' do
        expect(response).to have_http_status(:ok)
      end

      it 'confirms the booking' do
        expect(booking.reload.booking_status).to eq('confirmed')
      end

      it 'captures the payment' do
        expect(payment.reload.status).to eq('captured')
      end

      it 'sets captured_at on the payment' do
        expect(payment.reload.captured_at).to be_present
      end

      it 'marks seats as sold' do
        avail = SeatAvailability.find_by(seat: seat, performance: performance)
        expect(avail.reload.status).to eq('sold')
      end

      it 'returns the booking reference' do
        json = JSON.parse(response.body)
        expect(json['booking']['booking_reference']).to be_present
      end

      it 'returns tickets in the response' do
        json = JSON.parse(response.body)
        expect(json['tickets']).to be_present
        expect(json['tickets'].length).to eq(1)
      end

      it 'returns a ticket reference' do
        json = JSON.parse(response.body)
        expect(json['tickets'].first['ticket_reference']).to be_present
      end

      it 'returns a confirmation message' do
        json = JSON.parse(response.body)
        expect(json['message']).to eq('Booking confirmed. Your tickets have been issued.')
      end

      it 'updates session data with booking reference' do
        expect(session.reload.data['booking_confirmed']).to eq(booking.booking_reference)
      end
    end

    context 'when terms are not accepted' do
      before do
        post "/api/v1/bookings/#{booking.id}/confirm",
          params:  { terms_accepted: false },
          headers: headers
      end

      it 'returns 422' do
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'returns TERMS_NOT_ACCEPTED error code' do
        expect(JSON.parse(response.body)['code']).to eq('TERMS_NOT_ACCEPTED')
      end

      it 'does not confirm the booking' do
        expect(booking.reload.booking_status).to eq('pending')
      end

      it 'does not mark seats as sold' do
        avail = SeatAvailability.find_by(seat: seat, performance: performance)
        expect(avail.status).to eq('held')
      end
    end

    context 'when booking has no payment' do
      before { payment.destroy }

      it 'returns 422' do
        post "/api/v1/bookings/#{booking.id}/confirm",
          params:  { terms_accepted: true },
          headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'returns NO_PAYMENT error code' do
        post "/api/v1/bookings/#{booking.id}/confirm",
          params:  { terms_accepted: true },
          headers: headers
        expect(JSON.parse(response.body)['code']).to eq('NO_PAYMENT')
      end
    end

    context 'when booking is already confirmed' do
      before { booking.confirm! }

      it 'returns 422' do
        post "/api/v1/bookings/#{booking.id}/confirm",
          params:  { terms_accepted: true },
          headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end

  # ── GET /api/v1/bookings/:id ──────────────────────────────────────────────────

  describe 'GET /api/v1/bookings/:id' do
    let!(:seat)    { make_seat(1) }
    let!(:booking) { create(:booking, :confirmed, customer: customer, performance: performance, total_amount: 45.00) }
    let!(:booking_seat) do
      pb = seat.seat_price_bands.find_by(performance: performance).price_band
      create(:booking_seat, booking: booking, seat: seat, price_band: pb, price_paid: 45.00)
    end

    context 'with a confirmed booking' do
      before { get "/api/v1/bookings/#{booking.id}", headers: headers }

      it 'returns 200 ok' do
        expect(response).to have_http_status(:ok)
      end

      it 'returns the booking reference' do
        json = JSON.parse(response.body)
        expect(json['booking']['booking_reference']).to eq(booking.booking_reference)
      end

      it 'returns tickets' do
        json = JSON.parse(response.body)
        expect(json['tickets'].length).to eq(1)
      end

      it 'returns seat details in each ticket' do
        json = JSON.parse(response.body)
        ticket = json['tickets'].first
        expect(ticket['seat']['row_label']).to eq('A')
        expect(ticket['seat']['seat_number']).to eq(1)
      end

      it 'returns the performance details' do
        json = JSON.parse(response.body)
        expect(json['booking']['performance']['show']['title']).to eq(show.title)
        expect(json['booking']['performance']['venue']['name']).to eq(venue.name)
      end

      it 'does not return created_at or updated_at' do
        json = JSON.parse(response.body)
        expect(json['booking']).not_to have_key('created_at')
        expect(json['booking']).not_to have_key('updated_at')
      end
    end

    context 'with a pending (unconfirmed) booking' do
      let!(:pending_booking) { create(:booking, :pending, customer: customer, performance: performance) }

      it 'returns 422' do
        get "/api/v1/bookings/#{pending_booking.id}", headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'returns BOOKING_NOT_CONFIRMED error code' do
        get "/api/v1/bookings/#{pending_booking.id}", headers: headers
        expect(JSON.parse(response.body)['code']).to eq('BOOKING_NOT_CONFIRMED')
      end
    end

    context 'when booking belongs to a different customer' do
      let(:other_customer) { create(:customer) }
      let(:other_booking)  { create(:booking, :confirmed, customer: other_customer, performance: performance) }

      it 'returns 404' do
        get "/api/v1/bookings/#{other_booking.id}", headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when booking does not exist' do
      it 'returns 404' do
        get '/api/v1/bookings/99999', headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'when unauthenticated' do
      it 'returns 401' do
        get "/api/v1/bookings/#{booking.id}"
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
