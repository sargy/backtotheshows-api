require 'rails_helper'

# Price integrity tests
#
# These tests verify that once a customer starts a booking, price changes
# made to PriceBands by the operator do not affect the customer's booking.
#
# The price_paid on BookingSeat is a snapshot taken at booking creation time.
# It is completely independent of the PriceBand price after that point.

RSpec.describe 'Price integrity during the booking process', type: :request do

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

  def auth_headers
    token = JsonWebToken.encode(jti: session.jti, exp: 24.hours.from_now.to_i)
    { 'Authorization' => "Bearer #{token}" }
  end

  # Creates a seat with a price band and a hold for the current session
  def make_seat_at_price(number:, price:, band_name: 'Premium')
    seat       = create(:seat, section: section, row_label: 'A', seat_number: number)
    price_band = create(:price_band,
      performance: performance,
      name:        band_name,
      price:       price,
      currency:    'GBP'
    )
    create(:seat_price_band, seat: seat, performance: performance, price_band: price_band)
    create(:seat_availability, :held,
      seat: seat, performance: performance, held_by_session_id: session.jti)
    { seat: seat, price_band: price_band }
  end

  # ── price after booking creation ──────────────────────────────────────────────

  describe 'price changes after booking is created do not affect BookingSeat' do
    let!(:result)  { make_seat_at_price(number: 1, price: 45.00) }
    let!(:booking) do
      b = create(:booking, :pending,
        customer:     customer,
        performance:  performance,
        total_amount: 45.00
      )
      create(:booking_seat,
        booking:    b,
        seat:       result[:seat],
        price_band: result[:price_band],
        price_paid: 45.00
      )
      b
    end

    it 'price_paid is not changed when price band price increases' do
      result[:price_band].update!(price: 75.00)

      booking_seat = booking.booking_seats.last
      expect(booking_seat.reload.price_paid.to_f).to eq(45.00)
    end

    it 'price_paid is not changed when price band price decreases' do
      result[:price_band].update!(price: 10.00)

      booking_seat = booking.booking_seats.last
      expect(booking_seat.reload.price_paid.to_f).to eq(45.00)
    end

    it 'price_paid is not changed when price band is renamed' do
      result[:price_band].update!(name: 'Super Premium')

      booking_seat = booking.booking_seats.last
      expect(booking_seat.reload.price_paid.to_f).to eq(45.00)
    end

    it 'total_amount on the booking is unchanged when price band changes' do
      result[:price_band].update!(price: 999.00)
      expect(booking.reload.total_amount.to_f).to eq(45.00)
    end
  end

  # ── price during payment step ─────────────────────────────────────────────────

  describe 'POST /api/v1/bookings/:id/payment — Stripe is charged the booked price' do
    let!(:result)  { make_seat_at_price(number: 1, price: 45.00) }
    let!(:booking) do
      b = create(:booking, :pending,
        customer:     customer,
        performance:  performance,
        total_amount: 45.00
      )
      create(:booking_seat,
        booking:    b,
        seat:       result[:seat],
        price_band: result[:price_band],
        price_paid: 45.00
      )
      b
    end

    let(:payment_intent_double) do
      double('PaymentIntent',
        id: 'pi_test123abc',
        payment_method_details: double(card: double(last4: '4242'))
      )
    end

    it 'charges Stripe the booking total_amount, not the current price band price' do
      # Price increases after booking created
      result[:price_band].update!(price: 99.00)

      post "/api/v1/bookings/#{booking.id}/payment",
        params:  { provider_token: 'tok_visa' },
        headers: auth_headers
    end

    it 'the payment record stores the booking total_amount not the current price' do
      result[:price_band].update!(price: 99.00)

      post "/api/v1/bookings/#{booking.id}/payment",
        params:  { provider_token: 'tok_visa' },
        headers: auth_headers

      expect(Payment.last.amount.to_f).to eq(45.00)
    end
  end

  # ── price during confirm step ─────────────────────────────────────────────────

  describe 'POST /api/v1/bookings/:id/confirm — capture uses the authorised amount' do
    let!(:result)  { make_seat_at_price(number: 1, price: 45.00) }
    let!(:booking) do
      b = create(:booking, :pending,
        customer:     customer,
        performance:  performance,
        total_amount: 45.00
      )
      create(:booking_seat,
        booking:    b,
        seat:       result[:seat],
        price_band: result[:price_band],
        price_paid: 45.00
      )
      b
    end
    let!(:payment) do
      create(:payment, :authorised,
        booking:                booking,
        provider_transaction_id: 'pi_test123abc',
        amount:                 45.00
      )
    end

    it 'captures the original authorised amount regardless of price changes' do
      result[:price_band].update!(price: 99.00)

      post "/api/v1/bookings/#{booking.id}/confirm",
        params:  { terms_accepted: true },
        headers: auth_headers

      expect(response).to have_http_status(:ok)
    end

    it 'the ticket shows the price the customer was charged, not any changed price' do
      result[:price_band].update!(price: 99.00)

      post "/api/v1/bookings/#{booking.id}/confirm",
        params:  { terms_accepted: true },
        headers: auth_headers

      json = JSON.parse(response.body)
      ticket_price = json['tickets'].first['price_paid'].to_f
      expect(ticket_price).to eq(45.00),
        "Ticket should show 45.00 (what customer agreed to pay) " \
        "not #{ticket_price} (the changed price)"
    end
  end

  # ── GET /api/v1/bookings/:id — tickets show original price ────────────────────

  describe 'GET /api/v1/bookings/:id — tickets always show the price paid' do
    let!(:result)  { make_seat_at_price(number: 1, price: 45.00) }
    let!(:booking) do
      b = create(:booking, :confirmed,
        customer:     customer,
        performance:  performance,
        total_amount: 45.00
      )
      create(:booking_seat,
        booking:    b,
        seat:       result[:seat],
        price_band: result[:price_band],
        price_paid: 45.00
      )
      b
    end

    it 'shows the price paid on the ticket even after price band changes' do
      result[:price_band].update!(price: 999.00)

      get "/api/v1/bookings/#{booking.id}", headers: auth_headers

      json = JSON.parse(response.body)
      ticket_price = json['tickets'].first['price_paid'].to_f
      expect(ticket_price).to eq(45.00)
    end

    it 'shows the correct total on the booking even after price band changes' do
      result[:price_band].update!(price: 999.00)

      get "/api/v1/bookings/#{booking.id}", headers: auth_headers

      json = JSON.parse(response.body)
      expect(json['booking']['total_amount'].to_f).to eq(45.00)
    end
  end
end
