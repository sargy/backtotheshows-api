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

end
