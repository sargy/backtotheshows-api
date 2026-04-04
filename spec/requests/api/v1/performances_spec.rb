require 'rails_helper'

RSpec.describe 'GET /api/v1/performances', type: :request do
  let(:venue) do
    create(:venue,
      name:     'The Grand Theatre',
      address:  '1 Theatre Street, London, W1A 1AA',
      capacity: 500
    )
  end

  let(:show) do
    create(:show,
      title:            'Back to the Shows',
      description:      'An evening of classic hits.',
      duration_minutes: 120,
      age_guidance:     'PG'
    )
  end

  describe 'GET /api/v1/performances (index)' do
    context 'with no performances' do
      it 'returns an empty array' do
        get '/api/v1/performances'
        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)).to eq([])
      end
    end

    context 'with multiple performances' do
      let!(:perf_one) do
        create(:performance,
          show:                 show,
          venue:                venue,
          performance_datetime: Time.new(2026, 6, 10, 19, 30),
          doors_open_datetime:  Time.new(2026, 6, 10, 18, 30),
          status:               'scheduled'
        )
      end

      let!(:perf_two) do
        create(:performance,
          show:                 show,
          venue:                venue,
          performance_datetime: Time.new(2026, 6, 11, 14, 30),
          doors_open_datetime:  Time.new(2026, 6, 11, 13, 30),
          status:               'scheduled'
        )
      end

      before { get '/api/v1/performances' }

      it 'returns 200 ok' do
        expect(response).to have_http_status(:ok)
      end

      it 'returns all performances' do
        expect(JSON.parse(response.body).length).to eq(2)
      end

      it 'returns performances ordered by performance_datetime' do
        ids = JSON.parse(response.body).map { |p| p['id'] }
        expect(ids).to eq([perf_one.id, perf_two.id])
      end

      it 'includes the performance id' do
        json = JSON.parse(response.body).first
        expect(json['id']).to eq(perf_one.id)
      end

      it 'includes the performance_datetime' do
        json = JSON.parse(response.body).first
        expect(json['performance_datetime']).to be_present
      end

      it 'includes the doors_open_datetime' do
        json = JSON.parse(response.body).first
        expect(json['doors_open_datetime']).to be_present
      end

      it 'includes the status' do
        json = JSON.parse(response.body).first
        expect(json['status']).to eq('scheduled')
      end

      it 'does not include created_at' do
        json = JSON.parse(response.body).first
        expect(json).not_to have_key('created_at')
      end

      it 'does not include updated_at' do
        json = JSON.parse(response.body).first
        expect(json).not_to have_key('updated_at')
      end

      describe 'show details' do
        it 'includes the show id' do
          json = JSON.parse(response.body).first
          expect(json['show']['id']).to eq(show.id)
        end

        it 'includes the show title' do
          json = JSON.parse(response.body).first
          expect(json['show']['title']).to eq('Back to the Shows')
        end

        it 'includes the show age_guidance' do
          json = JSON.parse(response.body).first
          expect(json['show']['age_guidance']).to eq('PG')
        end

        it 'includes the show duration_minutes' do
          json = JSON.parse(response.body).first
          expect(json['show']['duration_minutes']).to eq(120)
        end

        it 'does not include show description in the summary' do
          json = JSON.parse(response.body).first
          expect(json['show']).not_to have_key('description')
        end

        it 'does not include show created_at' do
          json = JSON.parse(response.body).first
          expect(json['show']).not_to have_key('created_at')
        end
      end

      describe 'venue details' do
        it 'includes the venue id' do
          json = JSON.parse(response.body).first
          expect(json['venue']['id']).to eq(venue.id)
        end

        it 'includes the venue name' do
          json = JSON.parse(response.body).first
          expect(json['venue']['name']).to eq('The Grand Theatre')
        end

        it 'includes the venue address' do
          json = JSON.parse(response.body).first
          expect(json['venue']['address']).to eq('1 Theatre Street, London, W1A 1AA')
        end

        it 'does not include venue capacity in the summary' do
          json = JSON.parse(response.body).first
          expect(json['venue']).not_to have_key('capacity')
        end

        it 'does not include venue created_at' do
          json = JSON.parse(response.body).first
          expect(json['venue']).not_to have_key('created_at')
        end
      end
    end
  end

  describe 'GET /api/v1/performances/:id (show)' do
    let!(:performance) do
      create(:performance,
        show:                 show,
        venue:                venue,
        performance_datetime: Time.new(2026, 6, 10, 19, 30),
        doors_open_datetime:  Time.new(2026, 6, 10, 18, 30),
        status:               'scheduled'
      )
    end

    context 'with a valid id' do
      before { get "/api/v1/performances/#{performance.id}" }

      it 'returns 200 ok' do
        expect(response).to have_http_status(:ok)
      end

      it 'returns the correct performance id' do
        json = JSON.parse(response.body)
        expect(json['id']).to eq(performance.id)
      end

      it 'returns the performance status' do
        json = JSON.parse(response.body)
        expect(json['status']).to eq('scheduled')
      end

      it 'does not include created_at' do
        json = JSON.parse(response.body)
        expect(json).not_to have_key('created_at')
      end

      it 'does not include updated_at' do
        json = JSON.parse(response.body)
        expect(json).not_to have_key('updated_at')
      end

      describe 'show details' do
        it 'includes the show id' do
          json = JSON.parse(response.body)
          expect(json['show']['id']).to eq(show.id)
        end

        it 'includes the show title' do
          json = JSON.parse(response.body)
          expect(json['show']['title']).to eq('Back to the Shows')
        end

        it 'includes the show description in the detail view' do
          json = JSON.parse(response.body)
          expect(json['show']['description']).to eq('An evening of classic hits.')
        end

        it 'includes the show duration_minutes' do
          json = JSON.parse(response.body)
          expect(json['show']['duration_minutes']).to eq(120)
        end

        it 'includes the show age_guidance' do
          json = JSON.parse(response.body)
          expect(json['show']['age_guidance']).to eq('PG')
        end

        it 'does not include show created_at' do
          json = JSON.parse(response.body)
          expect(json['show']).not_to have_key('created_at')
        end

        it 'does not include show updated_at' do
          json = JSON.parse(response.body)
          expect(json['show']).not_to have_key('updated_at')
        end
      end

      describe 'venue details' do
        it 'includes the venue id' do
          json = JSON.parse(response.body)
          expect(json['venue']['id']).to eq(venue.id)
        end

        it 'includes the venue name' do
          json = JSON.parse(response.body)
          expect(json['venue']['name']).to eq('The Grand Theatre')
        end

        it 'includes the venue address' do
          json = JSON.parse(response.body)
          expect(json['venue']['address']).to eq('1 Theatre Street, London, W1A 1AA')
        end

        it 'includes the venue capacity in the detail view' do
          json = JSON.parse(response.body)
          expect(json['venue']['capacity']).to eq(500)
        end

        it 'does not include venue created_at' do
          json = JSON.parse(response.body)
          expect(json['venue']).not_to have_key('created_at')
        end

        it 'does not include venue updated_at' do
          json = JSON.parse(response.body)
          expect(json['venue']).not_to have_key('updated_at')
        end
      end
    end

    context 'with an invalid id' do
      before { get '/api/v1/performances/99999' }

      it 'returns 404 not found' do
        expect(response).to have_http_status(:not_found)
      end

      it 'returns an error message' do
        json = JSON.parse(response.body)
        expect(json['error']).to eq('Performance not found')
      end
    end
  end
end
