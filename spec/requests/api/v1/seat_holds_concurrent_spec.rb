# spec/requests/seat_holds_concurrent_spec.rb

require 'rails_helper'

RSpec.describe 'Concurrent seat holds', type: :request do

  # ── setup ─────────────────────────────────────────────────────────────────────

  let(:venue)       { create(:venue) }
  let(:show)        { create(:show) }
  let(:section)     { create(:section, venue: venue) }
  let(:performance) do
    create(:performance, show: show, venue: venue,
      performance_datetime: Time.new(2026, 6, 10, 19, 30),
      doors_open_datetime:  Time.new(2026, 6, 10, 18, 30))
  end

  let(:seat) { create(:seat, section: section, row_label: 'A', seat_number: 1) }

  let(:price_band) { create(:price_band, performance: performance) }
  let!(:spb)       { create(:seat_price_band, seat: seat, performance: performance, price_band: price_band) }

  let(:customer_a) { create(:customer) }
  let(:customer_b) { create(:customer) }

  let(:session_a) do
    Session.create!(
      data:         { 'customer_id' => customer_a.id },
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    )
  end

  let(:session_b) do
    Session.create!(
      data:         { 'customer_id' => customer_b.id },
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    )
  end

  def auth_headers(session)
    token = JsonWebToken.encode(jti: session.jti, exp: 24.hours.from_now.to_i)
    { 'HTTP_AUTHORIZATION' => "Bearer #{token}" }
  end

  let(:hold_url) { "/api/v1/performances/#{performance.id}/seats/#{seat.id}/hold" }

  # ── concurrent hold test ──────────────────────────────────────────────────────

  it 'allows only one customer to hold the seat when requests arrive simultaneously',
    :concurrent do

    results = []
    errors  = []
    mutex   = Mutex.new

    # A barrier ensures both threads fire at exactly the same moment
    barrier = Concurrent::CyclicBarrier.new(2)

    thread_a = Thread.new do
      ActiveRecord::Base.connection_pool.with_connection do
        barrier.wait  # hold here until both threads are ready
        post hold_url, env: auth_headers(session_a)
        mutex.synchronize { results << response.status }
      end
    rescue => e
      mutex.synchronize { errors << e.message }
    end

    thread_b = Thread.new do
      ActiveRecord::Base.connection_pool.with_connection do
        barrier.wait  # hold here until both threads are ready
        post hold_url, env: auth_headers(session_b)
        mutex.synchronize { results << response.status }
      end
    rescue => e
      mutex.synchronize { errors << e.message }
    end

    thread_a.join
    thread_b.join

    expect(errors).to be_empty

    # Exactly one request should succeed and one should be rejected
    expect(results).to contain_exactly(201, 409)

    # Only one availability record should exist
    expect(SeatAvailability.count).to eq(1)

    # The seat should be held by exactly one session
    availability = SeatAvailability.first
    expect(availability.status).to eq('held')
    expect([session_a.jti, session_b.jti]).to include(availability.held_by_session_id)
  end

  # ── sequential sanity checks ──────────────────────────────────────────────────
  # These don't need concurrency — they verify the basic hold logic

  it 'allows a customer to hold an available seat' do
    post hold_url, env: auth_headers(session_a)
    expect(response).to have_http_status(:created)
    expect(SeatAvailability.last.held_by_session_id).to eq(session_a.jti)
  end

  it 'rejects a second customer trying to hold an already held seat' do
    # Session A holds first
    post hold_url, env: auth_headers(session_a)
    expect(response).to have_http_status(:created)

    # Session B tries to hold the same seat
    post hold_url, env: auth_headers(session_b)
    expect(response).to have_http_status(:conflict)
    expect(JSON.parse(response.body)['code']).to eq('SEAT_HELD')

    # Hold still belongs to session A
    expect(SeatAvailability.last.held_by_session_id).to eq(session_a.jti)
  end

  it 'allows a customer to take over an expired hold from another customer' do
    # Session A holds but the hold has already expired
    SeatAvailability.create!(
      seat:               seat,
      performance:        performance,
      status:             'held',
      held_until:         1.minute.ago,
      held_by_session_id: session_a.jti
    )

    # Session B can take over the expired hold
    post hold_url, env: auth_headers(session_b)
    expect(response).to have_http_status(:created)
    expect(SeatAvailability.last.held_by_session_id).to eq(session_b.jti)
  end
end