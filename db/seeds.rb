# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end
# db/seeds.rb
# Minimal seed for development testing

puts "Clearing existing data..."
SeatPriceBand.delete_all
Seat.delete_all
Section.delete_all
PriceBand.delete_all
Performance.delete_all
Show.delete_all
Venue.delete_all

puts "Resetting sequences..."

ActiveRecord::Base.connection.tables
  .reject { |t| t == 'schema_migrations' }
  .each do |table|
    ActiveRecord::Base.connection.reset_pk_sequence!(table)
  end

# ── Venue ─────────────────────────────────────────────────────────────────────

venue = Venue.create!(
  name:     "The Grand Theatre",
  address:  "1 Theatre Street, London, W1A 1AA",
  capacity: 80
)

# ── Show ──────────────────────────────────────────────────────────────────────

show = Show.create!(
  title:            "The Test Show",
  description:      "A show created for development testing.",
  duration_minutes: 120,
  age_guidance:     "PG"
)

# ── Sections & Seats ──────────────────────────────────────────────────────────

stalls = Section.create!(
  venue: venue, name: "Stalls", section_type: "Seated", display_order: 1
)

circle = Section.create!(
  venue: venue, name: "Circle", section_type: "Seated", display_order: 2
)

# Stalls: rows A–E, 10 seats per row = 50 seats
("A".."E").each do |row|
  10.times do |i|
    Seat.create!(
      section:             stalls,
      row_label:           row,
      seat_number:         i + 1,
      is_accessible:       (row == "A" && i == 0),
      has_restricted_view: false
    )
  end
end

# Circle: rows A–C, 10 seats per row = 30 seats
("A".."C").each do |row|
  10.times do |i|
    Seat.create!(
      section:             circle,
      row_label:           row,
      seat_number:         i + 1,
      is_accessible:       false,
      has_restricted_view: (i == 0 || i == 9)
    )
  end
end

puts "  Seats: #{Seat.count}"

# ── Performances ──────────────────────────────────────────────────────────────

perf_evening = Performance.create!(
  show:                 show,
  venue:                venue,
  performance_datetime: Time.new(2026, 6, 10, 19, 30, 0),
  doors_open_datetime:  Time.new(2026, 6, 10, 18, 30, 0),
  status:               "scheduled"
)

perf_matinee = Performance.create!(
  show:                 show,
  venue:                venue,
  performance_datetime: Time.new(2026, 6, 11, 14, 30, 0),
  doors_open_datetime:  Time.new(2026, 6, 11, 13, 30, 0),
  status:               "scheduled"
)

# ── Price Bands ───────────────────────────────────────────────────────────────

[perf_evening, perf_matinee].each do |perf|
  premium   = PriceBand.create!(performance: perf, name: "Premium",   price: 45.00, currency: "GBP")
  a_reserve = PriceBand.create!(performance: perf, name: "A Reserve", price: 30.00, currency: "GBP")
  b_reserve = PriceBand.create!(performance: perf, name: "B Reserve", price: 20.00, currency: "GBP")

  stalls.seats.each { |s| SeatPriceBand.create!(seat: s, performance: perf, price_band: premium) }
  circle.seats.each { |s| SeatPriceBand.create!(seat: s, performance: perf, price_band: a_reserve) }
end

# ── Summary ───────────────────────────────────────────────────────────────────

puts ""
puts "Seed complete!"
puts "  Venues:           #{Venue.count}"
puts "  Shows:            #{Show.count}"
puts "  Sections:         #{Section.count}"
puts "  Seats:            #{Seat.count}"
puts "  Performances:     #{Performance.count}"
puts "  Price Bands:      #{PriceBand.count}"
puts "  Seat/Price Bands: #{SeatPriceBand.count}"
puts ""
puts "Performance IDs:"
puts "  Evening  10 Jun 2026 19:30  id: #{perf_evening.id}"
puts "  Matinee  11 Jun 2026 14:30  id: #{perf_matinee.id}"
