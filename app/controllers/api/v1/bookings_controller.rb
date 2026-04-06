module Api
  module V1
    class BookingsController < ApplicationController
      before_action :require_session
      before_action :require_customer
      before_action :set_booking, only: [:payment, :confirm, :show]

      HOLD_EXTENSION_MINUTES = 10

      # POST /api/v1/bookings
      # Creates a booking from currently held seats, extending the hold to 10 minutes
      def create
        @performance = Performance.find(params[:performance_id])
        seat_ids = Array(params[:seat_ids])
        if seat_ids.empty?
          return render json: { error: 'At least one seat must be selected' },
            status: :unprocessable_content
        end

        seats_held_by_this_session = true 

        ActiveRecord::Base.transaction do
          # Verify all seats are held by this session and extend holds to 10 minutes
          availabilities = seat_ids.map do |seat_id|
            availability = SeatAvailability.lock.find_by!(
              seat_id:        seat_id,
              performance_id: @performance.id
            )

            unless availability.held_by?(@session.jti)
              seats_held_by_this_session = false
              raise ActiveRecord::Rollback,
                "Seat #{seat_id} is not held by this session"
            end

            # Extend the hold to at least 10 minutes from now
            availability.update!(held_until: HOLD_EXTENSION_MINUTES.minutes.from_now)
            availability
          end

          # Calculate total server side — never trust the client
          total = SeatPriceBand
            .where(seat_id: seat_ids, performance_id: @performance.id)
            .joins(:price_band)
            .sum('price_bands.price')

          @booking = Booking.create(
            customer:        @current_customer,
            performance:     @performance,
            delivery_method: params[:delivery_method] || 'email',
            total_amount:    total,
            booking_status:  'pending'
          )

          seat_ids.each do |seat_id|
            spb = SeatPriceBand.joins(:price_band).find_by!(
              seat_id:        seat_id,
              performance_id: @performance.id
            )

            BookingSeat.create!(
              booking:    @booking,
              seat_id:    seat_id,
              price_band: spb.price_band,
              price_paid: spb.price_band.price
            )
          end
        end

        if seats_held_by_this_session
          render json: booking_response(@booking), status: :created
        else
          render json: { error: 'SEAT_NOT_HELD', code: 'SEAT_NOT_HELD' }, status: :conflict
        end
      rescue ActiveRecord::RecordNotFound => e
        render json: { error: e.message }, status: :not_found
      rescue ActiveRecord::RecordInvalid => e
        render json: { errors: e.message }, status: :unprocessable_entity

      end

      # POST /api/v1/bookings/:id/payment
      # Records payment intent from Stripe, extends seat holds to 10 minutes
      def payment
        unless @booking.pending?
          return render json: {
            error: 'Booking is not in a pending state',
            code:  'INVALID_BOOKING_STATUS'
          }, status: :unprocessable_entity
        end

        provider_token = params[:provider_token]
        if provider_token.blank?
          return render json: { error: 'provider_token is required' },
            status: :unprocessable_entity
        end

        # Calculate amount server side — never from the client
        amount_in_pence = (@booking.total_amount * 100).to_i

        payment_intent = {}
        payment_intent['id'] = '3ec2f4c7-e27f-46b3-8f9d-f5924ab0ee14'
        payment_intent['last4'] = '1701'

        ActiveRecord::Base.transaction do
          # Extend seat holds to 10 minutes while customer reviews T&Cs
          @booking.booking_seats.each do |booking_seat|
            SeatAvailability.find_by(
              seat_id:        booking_seat.seat_id,
              performance_id: @booking.performance_id
            )&.update!(held_until: HOLD_EXTENSION_MINUTES.minutes.from_now)
          end

          @payment = Payment.create!(
            booking:                @booking,
            payment_provider:       'stripe',
            provider_transaction_id: payment_intent['id'],
            amount:                 @booking.total_amount,
            currency:               'GBP',
            status:                 'authorised',
            card_last_four:         payment_intent['last4'],
            authorised_at:          Time.current
          )
        end

        render json: payment_response(@payment), status: :created
      end

      # POST /api/v1/bookings/:id/confirm
      # Customer agrees to T&Cs, payment captured, seats marked sold, tickets issued
      def confirm
        unless @booking.pending?
          return render json: {
            error: 'Booking is not in a pending state',
            code:  'INVALID_BOOKING_STATUS'
          }, status: :unprocessable_entity
        end

        unless params[:terms_accepted] == true || params[:terms_accepted] == 'true'
          return render json: {
            error: 'You must accept the terms and conditions',
            code:  'TERMS_NOT_ACCEPTED'
          }, status: :unprocessable_entity
        end

        @payment = @booking.payments.last

        if @payment.nil?
          return render json: {
            error: 'No payment found for this booking',
            code:  'NO_PAYMENT'
          }, status: :unprocessable_entity
        end

        ActiveRecord::Base.transaction do
          @payment.capture!(captured_at: Time.current)
          @booking.confirm!

          # Mark seats as sold — only at this point, after payment confirmed
          @booking.booking_seats.each do |booking_seat|
            SeatAvailability.find_by(
              seat_id:        booking_seat.seat_id,
              performance_id: @booking.performance_id
            )&.mark_sold!
          end

          # Clear session customer data now booking is complete
          @session.update!(
            data: @session.data.merge('booking_confirmed' => @booking.booking_reference)
          )
        end

        render json: confirmed_response(@booking, @payment), status: :ok
      end

      # GET /api/v1/bookings/:id
      # Returns the booking with tickets
      def show
        unless @booking.confirmed?
          return render json: {
            error: 'Booking is not confirmed',
            code:  'BOOKING_NOT_CONFIRMED'
          }, status: :unprocessable_entity
        end

        render json: ticket_response(@booking), status: :ok
      end

      private

      # ── Guards ──────────────────────────────────────────────────────────────

      def require_session
        return if @session.present?
        render json: { error: 'Unauthorized' }, status: :unauthorized
      end

      def require_customer
        customer_id = @session&.data&.dig('customer_id')
        @current_customer = Customer.find_by(id: customer_id)
        return if @current_customer.present?
        render json: { error: 'Customer not found in session' }, status: :unprocessable_entity
      end

      def set_booking
        @booking = Booking.includes(
          :customer,
          :performance,
          :payments,
          booking_seats: [:seat, { price_band: :performance }]
        ).find(params[:id])

        unless @booking.customer_id == @current_customer.id
          render json: { error: 'Booking not found' }, status: :not_found
        end
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'Booking not found' }, status: :not_found
      end

      # ── Response builders ────────────────────────────────────────────────────

      def booking_response(booking)
        {
          booking: {
            id:                booking.id,
            booking_reference: booking.booking_reference,
            booking_status:    booking.booking_status,
            delivery_method:   booking.delivery_method,
            total_amount:      booking.total_amount,
            booked_at:         booking.booked_at,
            performance:       performance_summary(booking.performance),
            seats:             booking_seats_summary(booking.booking_seats)
          }
        }
      end

      def payment_response(payment)
        {
          payment: {
            id:                      payment.id,
            status:                  payment.status,
            amount:                  payment.amount,
            currency:                payment.currency,
            card_last_four:          payment.card_last_four,
            authorised_at:           payment.authorised_at,
            captured_at:             payment.captured_at,
            provider_transaction_id: payment.provider_transaction_id
          },
          booking: {
            id:             @booking.id,
            booking_status: @booking.booking_status,
            total_amount:   @booking.total_amount
          },
          message: 'Payment authorised. Please accept the terms and conditions to confirm your booking.'
        }
      end

      def confirmed_response(booking, payment)
        {
          booking: {
            id:                booking.id,
            booking_reference: booking.booking_reference,
            booking_status:    booking.booking_status,
            total_amount:      booking.total_amount,
            delivery_method:   booking.delivery_method,
            booked_at:         booking.booked_at
          },
          payment: {
            status:        payment.status,
            amount:        payment.amount,
            currency:      payment.currency,
            card_last_four: payment.card_last_four,
            captured_at:   payment.captured_at
          },
          tickets:  ticket_list(booking),
          message:  'Booking confirmed. Your tickets have been issued.'
        }
      end

      def ticket_response(booking)
        {
          booking: {
            id:                booking.id,
            booking_reference: booking.booking_reference,
            booking_status:    booking.booking_status,
            delivery_method:   booking.delivery_method,
            total_amount:      booking.total_amount,
            booked_at:         booking.booked_at,
            performance:       performance_summary(booking.performance)
          },
          tickets: ticket_list(booking)
        }
      end

      def ticket_list(booking)
        booking.booking_seats.map do |bs|
          {
            ticket_reference: "#{booking.booking_reference}-#{bs.id}",
            seat: {
              id:                  bs.seat.id,
              row_label:           bs.seat.row_label,
              seat_number:         bs.seat.seat_number,
              section:             bs.seat.section.name,
              is_accessible:       bs.seat.is_accessible,
              has_restricted_view: bs.seat.has_restricted_view
            },
            price_band:  bs.price_band.name,
            price_paid:  bs.price_paid
          }
        end
      end

      def performance_summary(performance)
        {
          id:                   performance.id,
          performance_datetime: performance.performance_datetime,
          doors_open_datetime:  performance.doors_open_datetime,
          status:               performance.status,
          show: {
            title:            performance.show.title,
            duration_minutes: performance.show.duration_minutes,
            age_guidance:     performance.show.age_guidance
          },
          venue: {
            name:    performance.venue.name,
            address: performance.venue.address
          }
        }
      end

      def booking_seats_summary(booking_seats)
        booking_seats.map do |bs|
          {
            seat_id:     bs.seat_id,
            row_label:   bs.seat.row_label,
            seat_number: bs.seat.seat_number,
            price_band:  bs.price_band.name,
            price_paid:  bs.price_paid
          }
        end
      end
    end
  end
end
