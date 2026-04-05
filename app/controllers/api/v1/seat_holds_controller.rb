module Api
  module V1
    class SeatHoldsController < ApplicationController
      HOLD_DURATION_MINUTES = 15

      before_action :set_performance
      before_action :set_seat
      before_action :require_session

      # POST /api/v1/performances/:performance_id/seats/:seat_id/hold
      def create
        SeatAvailability.transaction do
          @availability = SeatAvailability.find_or_initialize_by(
            seat:        @seat,
            performance: @performance
          )

          # Lock the row if it already exists to prevent race conditions
          @availability.lock! if @availability.persisted?

          if @availability.status == 'sold'
            return render json: {
              error: 'This seat has already been sold',
              code:  'SEAT_SOLD'
            }, status: :unprocessable_content
          end

          if @availability.status == 'held' &&
             !@availability.expired? &&
             @availability.held_by_session_id != current_jti
            return render json: {
              error: 'This seat is currently held by another session',
              code:  'SEAT_HELD'
            }, status: :conflict
          end

          @availability.assign_attributes(
            status:               'held',
            held_until:           HOLD_DURATION_MINUTES.minutes.from_now,
            held_by_session_id:   current_jti
          )

          @availability.save!
        end

        render json: hold_response(@availability), status: :created
      rescue ActiveRecord::RecordInvalid => e
        render json: { error: e.message }, status: :unprocessable_content
      end

      # DELETE /api/v1/performances/:performance_id/seats/:seat_id/hold
      def destroy
        @availability = SeatAvailability.find_by(
          seat:        @seat,
          performance: @performance
        )

        if @availability.nil? || @availability.status == 'available'
          return render json: {
            message: 'Seat is already available'
          }, status: :ok
        end

        if @availability.status == 'sold'
          return render json: {
            error: 'Sold seats cannot be released',
            code:  'SEAT_SOLD'
          }, status: :unprocessable_content
        end

        if @availability.held_by_session_id != current_jti
          return render json: {
            error: 'You do not have a hold on this seat',
            code:  'NOT_YOUR_HOLD'
          }, status: :forbidden
        end

        @availability.update!(
          status:             'available',
          held_until:         nil,
          held_by_session_id: nil
        )

        render json: {
          message:        'Hold released successfully',
          seat_id:        @seat.id,
          performance_id: @performance.id,
          status:         'available'
        }, status: :ok
      end

      private

      def set_performance
        @performance = Performance.find(params[:performance_id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'Performance not found' }, status: :not_found
      end

      def set_seat
        @seat = Seat.find(params[:seat_id])
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'Seat not found' }, status: :not_found
      end

      def require_session
        return if @session.present?
        render json: { error: 'Unauthorized' }, status: :unauthorized
      end

      def current_jti
        @session&.jti
      end

      def hold_response(availability)
        {
          seat_id:            @seat.id,
          performance_id:     @performance.id,
          status:             availability.status,
          held_until:         availability.held_until,
          held_by_session_id: availability.held_by_session_id,
          message:            "Seat held for #{HOLD_DURATION_MINUTES} minutes"
        }
      end
    end
  end
end
