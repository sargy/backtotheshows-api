FactoryBot.define do

  factory :venue do
    name     { "The Grand Theatre" }
    address  { "1 Theatre Street, London, W1A 1AA" }
    capacity { 500 }
  end

  factory :show do
    title            { "The Test Show" }
    description      { "A show created for testing." }
    duration_minutes { 120 }
    age_guidance     { "PG" }
  end

  factory :performance do
    association :show
    association :venue
    performance_datetime { Time.new(2026, 6, 10, 19, 30, 0) }
    doors_open_datetime  { Time.new(2026, 6, 10, 18, 30, 0) }
    status               { "scheduled" }

    trait :cancelled do
      status { "cancelled" }
    end

    trait :sold_out do
      status { "sold_out" }
    end
  end

  factory :section do
    association :venue
    name          { "Stalls" }
    section_type  { "Seated" }
    display_order { 1 }

    trait :circle do
      name          { "Circle" }
      display_order { 2 }
    end

    trait :gallery do
      name          { "Gallery" }
      display_order { 3 }
    end
  end

  factory :seat do
    association :section
    row_label            { "A" }
    seat_number          { 1 }
    is_accessible        { false }
    has_restricted_view  { false }
    notes                { nil }

    trait :accessible do
      is_accessible { true }
    end

    trait :restricted_view do
      has_restricted_view { true }
      notes               { "Restricted view — pillar obstruction" }
    end
  end

  factory :price_band do
    association :performance
    name     { "A Reserve" }
    price    { 30.00 }
    currency { "GBP" }

    trait :premium do
      name  { "Premium" }
      price { 45.00 }
    end

    trait :budget do
      name  { "B Reserve" }
      price { 20.00 }
    end
  end

  factory :seat_price_band do
    association :seat
    association :performance
    association :price_band
  end

  factory :session do
    jti        { SecureRandom.uuid }
    data       { {} }
    last_seen_at { Time.current }
    expires_at { 30.minutes.from_now }

    trait :expired do
      expires_at { 1.hour.ago }
    end

    trait :with_data do
      data { { user_id: 1, is_guest: false, role: 'customer' } }
    end
  end

  factory :seat_availability do
    association :seat
    association :performance
    status              { 'available' }
    held_until          { nil }
    held_by_session_id  { nil }

    trait :available do
      status             { 'available' }
      held_until         { nil }
      held_by_session_id { nil }
    end

    trait :held do
      status             { 'held' }
      held_until         { 15.minutes.from_now }
      held_by_session_id { SecureRandom.uuid }
    end

    trait :held_expired do
      status             { 'held' }
      held_until         { 10.minutes.ago }
      held_by_session_id { SecureRandom.uuid }
    end

    trait :sold do
      status             { 'sold' }
      held_until         { nil }
      held_by_session_id { nil }
    end

    trait :unavailable do
      status             { 'unavailable' }
      held_until         { nil }
      held_by_session_id { nil }
    end
  end

  factory :customer do
    email_address         { Faker::Internet.unique.email }
    first_name            { Faker::Name.first_name }
    last_name             { Faker::Name.last_name }
    phone                 { '07700900123' }
    is_guest              { false }
    password              { 'password123' }
    password_confirmation { 'password123' }

    trait :guest do
      is_guest              { true }
      password              { nil }
      password_confirmation { nil }
    end

    trait :registered do
      is_guest              { false }
      password              { 'securepassword123' }
      password_confirmation { 'securepassword123' }
    end
  end

  factory :booking do
    association :customer
    association :performance
    booking_reference { "BTS-#{SecureRandom.alphanumeric(8).upcase}" }
    booking_status    { 'pending' }
    delivery_method   { 'email' }
    total_amount      { 45.00 }
    booked_at         { Time.current }

    trait :pending do
      booking_status { 'pending' }
    end

    trait :confirmed do
      booking_status { 'confirmed' }
    end

    trait :cancelled do
      booking_status { 'cancelled' }
    end

    trait :print do
      delivery_method { 'print' }
    end

    trait :collect do
      delivery_method { 'collect' }
    end
  end

  factory :booking_seat do
    association :booking
    association :seat
    association :price_band
    price_paid { 45.00 }
  end

  factory :payment do
    association :booking
    payment_provider        { 'stripe' }
    provider_transaction_id { "pi_#{SecureRandom.alphanumeric(24)}" }
    amount                  { 45.00 }
    currency                { 'GBP' }
    status                  { 'authorised' }
    card_last_four          { '4242' }
    authorised_at           { Time.current }
    captured_at             { nil }

    trait :authorised do
      status        { 'authorised' }
      captured_at   { nil }
    end

    trait :captured do
      status        { 'captured' }
      captured_at   { Time.current }
    end

    trait :failed do
      status        { 'failed' }
      captured_at   { nil }
    end

    trait :refunded do
      status        { 'refunded' }
      captured_at   { Time.current }
    end

    trait :no_card do
      card_last_four { nil }
    end

    trait :eur do
      currency { 'EUR' }
    end

    trait :usd do
      currency { 'USD' }
    end
  end
end
