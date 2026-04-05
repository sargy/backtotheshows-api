require 'rails_helper'

RSpec.describe 'Seat Holds API', type: :request do

  # ── shared setup ─────────────────────────────────────────────────────────────

  let(:venue)   { create(:venue) }
  let(:show)    { create(:show) }
  let(:section) { create(:section, venue: venue) }

  let(:performance) do
    create(:performance, show: show, venue: venue,
      performance_datetime: Time.new(2026, 6, 10, 19, 30),
      doors_open_datetime:  Time.new(2026, 6, 10, 18, 30))
  end

  let(:seat) do
    create(:seat, section: section, row_label: 'A', seat_number: 1)
  end

  let(:price_band) { create(:price_band, performance: performance) }

  let!(:seat_price_band) do
    create(:seat_price_band,
      seat: seat, performance: performance, price_band: price_band)
  end


  def make_session(jti, overrides = {})
    Session.create!({
      jti:          jti,
      data:         { is_guest: true },
      last_seen_at: Time.current,
      expires_at:   30.minutes.from_now
    }.merge(overrides))
  end

  def auth_header(session)
    token = JsonWebToken.encode(
      jti:     session.jti,
      exp:     24.hours.from_now.to_i
    )
    { 'Authorization' => "Bearer #{token}" }
  end

  let(:session)       { make_session(SecureRandom.uuid) }
  let(:other_session) { make_session(SecureRandom.uuid) }
  let(:headers)       { auth_header(session) }
  let(:other_headers) { auth_header(other_session) }

  let(:hold_url)   { "/api/v1/performances/#{performance.id}/seats/#{seat.id}/hold" }

  # ── POST /hold ───────────────────────────────────────────────────────────────

  describe 'POST /api/v1/performances/:performance_id/seats/:seat_id/hold' do

    context 'when unauthenticated' do
      it 'returns 401' do
        post hold_url
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns an error message' do
        post hold_url
        expect(JSON.parse(response.body)['error']).to eq('Unauthorized')
      end
    end

    context 'with an invalid performance id' do
      it 'returns 404' do
        post "/api/v1/performances/99999/seats/#{seat.id}/hold",
          headers: headers
        expect(response).to have_http_status(:not_found)
      end

      it 'returns a performance not found error' do
        post "/api/v1/performances/99999/seats/#{seat.id}/hold",
          headers: headers
        expect(JSON.parse(response.body)['error']).to eq('Performance not found')
      end
    end

    context 'with an invalid seat id' do
      it 'returns 404' do
        post "/api/v1/performances/#{performance.id}/seats/99999/hold",
          headers: headers
        expect(response).to have_http_status(:not_found)
      end

      it 'returns a seat not found error' do
        post "/api/v1/performances/#{performance.id}/seats/99999/hold",
          headers: headers
        expect(JSON.parse(response.body)['error']).to eq('Seat not found')
      end
    end

    context 'when the seat is available' do
      before { post hold_url, headers: headers }

      it 'returns 201 created' do
        expect(response).to have_http_status(:created)
      end

      it 'creates a seat availability record' do
        expect(SeatAvailability.count).to eq(1)
      end

      it 'sets the status to held' do
        expect(SeatAvailability.last.status).to eq('held')
      end

      it 'records the session jti against the hold' do
        expect(SeatAvailability.last.held_by_session_id).to eq(session.jti)
      end

      it 'sets held_until to 15 minutes from now' do
        expect(SeatAvailability.last.held_until)
          .to be_within(5.seconds).of(15.minutes.from_now)
      end

      it 'returns the seat_id in the response' do
        json = JSON.parse(response.body)
        expect(json['seat_id']).to eq(seat.id)
      end

      it 'returns the performance_id in the response' do
        json = JSON.parse(response.body)
        expect(json['performance_id']).to eq(performance.id)
      end

      it 'returns held status in the response' do
        json = JSON.parse(response.body)
        expect(json['status']).to eq('held')
      end

      it 'returns held_until in the response' do
        json = JSON.parse(response.body)
        expect(json['held_until']).to be_present
      end

      it 'returns the jti in held_by_session_id' do
        json = JSON.parse(response.body)
        expect(json['held_by_session_id']).to eq(session.jti)
      end

      it 'returns a message' do
        json = JSON.parse(response.body)
        expect(json['message']).to eq('Seat held for 15 minutes')
      end
    end

    context 'when the seat is already available (no record exists)' do
      it 'creates a new availability record' do
        expect {
          post hold_url, headers: headers
        }.to change(SeatAvailability, :count).by(1)
      end
    end

    context 'when the same session holds the seat again' do
      before do
        SeatAvailability.create!(
          seat:               seat,
          performance:        performance,
          status:             'held',
          held_until:         15.minutes.from_now,
          held_by_session_id: session.jti
        )
      end

      it 'returns 201 and refreshes the hold' do
        post hold_url, headers: headers
        expect(response).to have_http_status(:created)
      end

      it 'does not create a duplicate record' do
        expect {
          post hold_url, headers: headers
        }.not_to change(SeatAvailability, :count)
      end

      it 'updates held_until to a new 15 minute window' do
        freeze_time do
          post hold_url, headers: headers
          expect(SeatAvailability.last.held_until)
            .to be_within(1.second).of(15.minutes.from_now)
        end
      end
    end

    context 'when the seat is held by a different session' do
      before do
        SeatAvailability.create!(
          seat:               seat,
          performance:        performance,
          status:             'held',
          held_until:         15.minutes.from_now,
          held_by_session_id: other_session.jti
        )
      end

      it 'returns 409 conflict' do
        post hold_url, headers: headers
        expect(response).to have_http_status(:conflict)
      end

      it 'returns SEAT_HELD error code' do
        post hold_url, headers: headers
        expect(JSON.parse(response.body)['code']).to eq('SEAT_HELD')
      end

      it 'does not change the existing hold' do
        post hold_url, headers: headers
        expect(SeatAvailability.last.held_by_session_id).to eq(other_session.jti)
      end
    end

    context 'when the hold from another session has expired' do
      before do
        SeatAvailability.create!(
          seat:               seat,
          performance:        performance,
          status:             'held',
          held_until:         1.minute.ago,
          held_by_session_id: other_session.jti
        )
      end

      it 'returns 201 and takes over the expired hold' do
        post hold_url, headers: headers
        expect(response).to have_http_status(:created)
      end

      it 'records the new session jti' do
        post hold_url, headers: headers
        expect(SeatAvailability.last.held_by_session_id).to eq(session.jti)
      end
    end

    context 'when the seat is sold' do
      before do
        SeatAvailability.create!(
          seat:        seat,
          performance: performance,
          status:      'sold'
        )
        post hold_url, headers: headers
      end

      it 'returns 422' do
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'returns SEAT_SOLD error code' do
        expect(JSON.parse(response.body)['code']).to eq('SEAT_SOLD')
      end
    end
  end

  # ── DELETE /hold ─────────────────────────────────────────────────────────────

  describe 'DELETE /api/v1/performances/:performance_id/seats/:seat_id/hold' do

    context 'when unauthenticated' do
      it 'returns 401' do
        delete hold_url
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the seat has no availability record' do
      it 'returns 200 with already available message' do
        delete hold_url, headers: headers
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)['message']).to eq('Seat is already available')
      end
    end

    context 'when the seat is explicitly available' do
      before do
        SeatAvailability.create!(
          seat:        seat,
          performance: performance,
          status:      'available'
        )
      end

      it 'returns 200 with already available message' do
        delete hold_url, headers: headers
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)['message']).to eq('Seat is already available')
      end
    end

    context 'when the session holds the seat' do
      before do
        SeatAvailability.create!(
          seat:               seat,
          performance:        performance,
          status:             'held',
          held_until:         15.minutes.from_now,
          held_by_session_id: session.jti
        )
      end

      before { delete hold_url, headers: headers }

      it 'returns 200' do
        expect(response).to have_http_status(:ok)
      end

      it 'sets the status back to available' do
        expect(SeatAvailability.last.status).to eq('available')
      end

      it 'clears held_until' do
        expect(SeatAvailability.last.held_until).to be_nil
      end

      it 'clears held_by_session_id' do
        expect(SeatAvailability.last.held_by_session_id).to be_nil
      end

      it 'returns a success message' do
        json = JSON.parse(response.body)
        expect(json['message']).to eq('Hold released successfully')
      end

      it 'returns the seat_id' do
        json = JSON.parse(response.body)
        expect(json['seat_id']).to eq(seat.id)
      end

      it 'returns available status' do
        json = JSON.parse(response.body)
        expect(json['status']).to eq('available')
      end
    end

    context 'when a different session holds the seat' do
      before do
        SeatAvailability.create!(
          seat:               seat,
          performance:        performance,
          status:             'held',
          held_until:         15.minutes.from_now,
          held_by_session_id: other_session.jti
        )
      end

      it 'returns 403 forbidden' do
        delete hold_url, headers: headers
        expect(response).to have_http_status(:forbidden)
      end

      it 'returns NOT_YOUR_HOLD error code' do
        delete hold_url, headers: headers
        expect(JSON.parse(response.body)['code']).to eq('NOT_YOUR_HOLD')
      end

      it 'does not release the hold' do
        delete hold_url, headers: headers
        expect(SeatAvailability.last.status).to eq('held')
        expect(SeatAvailability.last.held_by_session_id).to eq(other_session.jti)
      end
    end

    context 'when the seat is sold' do
      before do
        SeatAvailability.create!(
          seat:        seat,
          performance: performance,
          status:      'sold'
        )
      end

      it 'returns 422' do
        delete hold_url, headers: headers
        expect(response).to have_http_status(:unprocessable_content)
      end

      it 'returns SEAT_SOLD error code' do
        delete hold_url, headers: headers
        expect(JSON.parse(response.body)['code']).to eq('SEAT_SOLD')
      end
    end

    context 'with an invalid performance id' do
      it 'returns 404' do
        delete "/api/v1/performances/99999/seats/#{seat.id}/hold",
          headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end

    context 'with an invalid seat id' do
      it 'returns 404' do
        delete "/api/v1/performances/#{performance.id}/seats/99999/hold",
          headers: headers
        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
