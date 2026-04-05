module Api
  module V1
    class CustomersController < ApplicationController
      before_action :require_session

      # POST /api/v1/customers
      def create
        existing = Customer.find_by(
          'LOWER(email_address) = ?', customer_params[:email_address]&.downcase
        )

        if existing
          return handle_existing_customer(existing)
        end

        @customer = Customer.new(customer_params)
        @customer.is_guest = !password_supplied?

        if @customer.save
          attach_customer_to_session(@customer)
          render json: customer_response(@customer), status: :created
        else
          render json: { errors: @customer.errors.full_messages },
            status: :unprocessable_entity
        end
      end

      private

      # ── Session guard ───────────────────────────────────────────────────────

      def require_session
        return if @session.present?
        render json: { error: 'Unauthorized' }, status: :unauthorized
      end

      # ── Existing customer handling ──────────────────────────────────────────

      def handle_existing_customer(existing)
        unless existing.is_guest
          return render json: {
            error: 'An account with this email address already exists',
            code:  'CUSTOMER_EXISTS'
          }, status: :conflict
        end

        # Guest customer — update details and only convert to registered
        # if password parameters have been supplied
        existing.assign_attributes(upgradeable_params)
        existing.is_guest = !password_supplied?

        if existing.save
          attach_customer_to_session(existing)
          render json: customer_response(existing), status: :ok
        else
          render json: { errors: existing.errors.full_messages },
            status: :unprocessable_entity
        end
      end

      # ── Session data ────────────────────────────────────────────────────────

      def attach_customer_to_session(customer)
        return unless @session

        updated_data = @session.data.merge(customer_session_data(customer))
        @session.update!(data: updated_data)
      end

      def customer_session_data(customer)
        {
          'customer_id'   => customer.id,
          'email_address' => customer.email_address,
          'first_name'    => customer.first_name,
          'last_name'     => customer.last_name,
          'is_guest'      => customer.is_guest
        }
      end

      # ── Password check ──────────────────────────────────────────────────────

      def password_supplied?
        customer_params[:password].present? &&
          customer_params[:password_confirmation].present?
      end

      # ── Params ──────────────────────────────────────────────────────────────

      def customer_params
        params.require(:customer).permit(
          :email_address,
          :first_name,
          :last_name,
          :phone,
          :password,
          :password_confirmation
        )
      end

      def upgradeable_params
        customer_params
      end

      # ── Response ────────────────────────────────────────────────────────────

      def customer_response(customer)
        {
          customer: {
            id:            customer.id,
            email_address: customer.email_address,
            first_name:    customer.first_name,
            last_name:     customer.last_name,
            phone:         customer.phone,
            is_guest:      customer.is_guest
          }
        }
      end
    end
  end
end
