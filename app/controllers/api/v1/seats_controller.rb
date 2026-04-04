module Api
  module V1
    class SeatsController < ApplicationController

      # GET /api/v1/performances/:performance_id/seats
      def index
        @performance = Performance.find(params[:performance_id])

        @seats = Seat
          .joins(:section, seat_price_bands: :price_band)
          .where(seat_price_bands: { performance_id: @performance.id })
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

        render json: @seats.map { |seat| seat_response(seat) }

      rescue ActiveRecord::RecordNotFound
        render json: { error: "Performance not found" }, status: :not_found
      end

      private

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
    end
  end
end
