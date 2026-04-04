module Api
  module V1
    class PerformancesController < ApplicationController
      before_action :set_performance, only: [:show]

      # GET /api/v1/performances
      def index
        @performances = Performance
          .includes(:show, :venue)
          .order(:performance_datetime)

        render json: @performances.map { |p| performance_summary(p) }
      end

      # GET /api/v1/performances/:id
      def show
        render json: performance_detail(@performance)
      end

      private

      def set_performance
        @performance = Performance.includes(:show, :venue).find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: "Performance not found" }, status: :not_found
      end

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
    end
  end
end
