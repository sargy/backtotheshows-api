require 'rails_helper'

RSpec.describe 'GET /api/v1/performances/:performance_id/seats', type: :request do

  # ── shared setup ────────────────────────────────────────────────────────────

  let(:venue)   { create(:venue, name: 'The Grand Theatre', capacity: 500) }
  let(:show)    { create(:show,  title: 'Back to the Shows') }

  let(:performance) do
    create(:performance,
      show:                 show,
      venue:                venue,
      performance_datetime: Time.new(2026, 6, 10, 19, 30),
      doors_open_datetime:  Time.new(2026, 6, 10, 18, 30),
      status:               'scheduled'
    )
  end

  let(:stalls) do
    create(:section,
      venue:         venue,
      name:          'Stalls',
      section_type:  'Seated',
      display_order: 1
    )
  end

  let(:circle) do
    create(:section,
      venue:         venue,
      name:          'Circle',
      section_type:  'Seated',
      display_order: 2
    )
  end

  let(:premium_band) do
    create(:price_band,
      performance: performance,
      name:        'Premium',
      price:       45.00,
      currency:    'GBP'
    )
  end

  let(:a_reserve_band) do
    create(:price_band,
      performance: performance,
      name:        'A Reserve',
      price:       30.00,
      currency:    'GBP'
    )
  end

  # Creates stalls seats A1–A5 on Premium, circle seats A1–A3 on A Reserve
  def seed_seats
    stalls_seats = (1..5).map do |n|
      seat = create(:seat,
        section:             stalls,
        row_label:           'A',
        seat_number:         n,
        is_accessible:       n == 1,
        has_restricted_view: false
      )
      create(:seat_price_band,
        seat:        seat,
        performance: performance,
        price_band:  premium_band
      )
      seat
    end

    circle_seats = (1..3).map do |n|
      seat = create(:seat,
        section:             circle,
        row_label:           'A',
        seat_number:         n,
        is_accessible:       false,
        has_restricted_view: n == 1
      )
      create(:seat_price_band,
        seat:        seat,
        performance: performance,
        price_band:  a_reserve_band
      )
      seat
    end

    [stalls_seats, circle_seats]
  end

  # ── 404 ─────────────────────────────────────────────────────────────────────

  describe 'performance not found' do
    before { get '/api/v1/performances/99999/seats' }

    it 'returns 404' do
      expect(response).to have_http_status(:not_found)
    end

    it 'returns an error message' do
      json = JSON.parse(response.body)
      expect(json['error']).to eq('Performance not found')
    end
  end

  # ── empty performance ────────────────────────────────────────────────────────

  describe 'performance with no seats' do
    before { get "/api/v1/performances/#{performance.id}/seats" }

    it 'returns 200' do
      expect(response).to have_http_status(:ok)
    end

    it 'returns an empty array' do
      expect(JSON.parse(response.body)).to eq([])
    end
  end

  # ── response structure ───────────────────────────────────────────────────────

  describe 'response structure' do
    before do
      seed_seats
      get "/api/v1/performances/#{performance.id}/seats"
    end

    let(:first_seat) { JSON.parse(response.body).first }

    it 'returns 200' do
      expect(response).to have_http_status(:ok)
    end

    it 'returns all seats for the performance' do
      expect(JSON.parse(response.body).length).to eq(8)
    end

    it 'includes the seat id' do
      expect(first_seat['id']).to be_present
    end

    it 'includes the row_label' do
      expect(first_seat['row_label']).to eq('A')
    end

    it 'includes the seat_number' do
      expect(first_seat['seat_number']).to be_present
    end

    it 'includes is_accessible' do
      expect(first_seat).to have_key('is_accessible')
    end

    it 'includes has_restricted_view' do
      expect(first_seat).to have_key('has_restricted_view')
    end

    it 'includes notes' do
      expect(first_seat).to have_key('notes')
    end

    it 'does not include created_at' do
      expect(first_seat).not_to have_key('created_at')
    end

    it 'does not include updated_at' do
      expect(first_seat).not_to have_key('updated_at')
    end

    describe 'section block' do
      it 'includes the section name' do
        expect(first_seat['section']['name']).to eq('Stalls')
      end

      it 'includes the section_type' do
        expect(first_seat['section']['section_type']).to eq('Seated')
      end
    end

    describe 'pricing block' do
      it 'includes the price_band name' do
        expect(first_seat['pricing']['price_band']).to eq('Premium')
      end

      it 'includes the price as a float' do
        expect(first_seat['pricing']['price']).to eq(45.0)
      end

      it 'includes the currency' do
        expect(first_seat['pricing']['currency']).to eq('GBP')
      end
    end
  end

  # ── ordering ─────────────────────────────────────────────────────────────────

  describe 'seat ordering' do
    before do
      seed_seats
      get "/api/v1/performances/#{performance.id}/seats"
    end

    it 'returns stalls before circle' do
      sections = JSON.parse(response.body).map { |s| s['section']['name'] }
      stalls_index = sections.index('Stalls')
      circle_index = sections.rindex('Circle')
      expect(stalls_index).to be < circle_index
    end

    it 'returns seats ordered by seat number within a section' do
      stalls_seats = JSON.parse(response.body)
        .select { |s| s['section']['name'] == 'Stalls' }
      numbers = stalls_seats.map { |s| s['seat_number'] }
      expect(numbers).to eq(numbers.sort)
    end
  end

  # ── accessibility ────────────────────────────────────────────────────────────

  describe 'accessible seats' do
    before do
      seed_seats
      get "/api/v1/performances/#{performance.id}/seats"
    end

    it 'marks accessible seats correctly' do
      accessible = JSON.parse(response.body).select { |s| s['is_accessible'] }
      expect(accessible.length).to eq(1)
      expect(accessible.first['seat_number']).to eq(1)
    end

    it 'marks non-accessible seats correctly' do
      non_accessible = JSON.parse(response.body).reject { |s| s['is_accessible'] }
      expect(non_accessible.length).to eq(7)
    end
  end

  # ── restricted view ──────────────────────────────────────────────────────────

  describe 'restricted view seats' do
    before do
      seed_seats
      get "/api/v1/performances/#{performance.id}/seats"
    end

    it 'marks restricted view seats correctly' do
      restricted = JSON.parse(response.body).select { |s| s['has_restricted_view'] }
      expect(restricted.length).to eq(1)
      expect(restricted.first['section']['name']).to eq('Circle')
    end
  end

  # ── multiple price bands ─────────────────────────────────────────────────────

  describe 'seats with different price bands' do
    before do
      seed_seats
      get "/api/v1/performances/#{performance.id}/seats"
    end

    it 'returns Premium price for stalls seats' do
      stalls_seats = JSON.parse(response.body)
        .select { |s| s['section']['name'] == 'Stalls' }
      expect(stalls_seats.map { |s| s['pricing']['price_band'] }.uniq).to eq(['Premium'])
    end

    it 'returns A Reserve price for circle seats' do
      circle_seats = JSON.parse(response.body)
        .select { |s| s['section']['name'] == 'Circle' }
      expect(circle_seats.map { |s| s['pricing']['price_band'] }.uniq).to eq(['A Reserve'])
    end

    it 'returns correct price for stalls seats' do
      stalls_seats = JSON.parse(response.body)
        .select { |s| s['section']['name'] == 'Stalls' }
      expect(stalls_seats.first['pricing']['price']).to eq(45.0)
    end

    it 'returns correct price for circle seats' do
      circle_seats = JSON.parse(response.body)
        .select { |s| s['section']['name'] == 'Circle' }
      expect(circle_seats.first['pricing']['price']).to eq(30.0)
    end
  end
end
