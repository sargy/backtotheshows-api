Given('a seat exists') do
  @venue   = create(:venue)
  @section = create(:section, venue: @venue)
  @seat    = create(:seat, section: @section)
end

Given('a performance exists for that seat\'s venue') do
  @show        = create(:show)
  @performance = create(:performance, show: @show, venue: @venue)
end

Given('a price band exists for that performance') do
  @price_band = create(:price_band, performance: @performance)
end

When('I assign the price band to the seat for that performance') do
  @spb = SeatPriceBand.new(
    seat:        @seat,
    performance: @performance,
    price_band:  @price_band
  )
end

Then('the seat price band should be valid') do
  expect(@spb).to be_valid
end

Then('the seat price band should be invalid') do
  expect(@spb).not_to be_valid
end

Then('the seat price band should be persisted') do
  @spb.save!
  expect(@spb).to be_persisted
end

Then('the seat price band errors should include {string}') do |message|
  @spb.valid?
  expect(@spb.errors.full_messages.join(' ')).to include(message)
end

Given('a seat price band already exists') do
  @venue      = create(:venue)
  @section    = create(:section, venue: @venue)
  @seat       = create(:seat, section: @section)
  @show       = create(:show)
  @performance = create(:performance, show: @show, venue: @venue)
  @price_band  = create(:price_band, performance: @performance)
  create(:seat_price_band, seat: @seat, performance: @performance, price_band: @price_band)
end

When('I try to create another seat price band for the same seat and performance') do
  @spb = SeatPriceBand.new(
    seat:        @seat,
    performance: @performance,
    price_band:  @price_band
  )
end

Given('two performances exist for that seat\'s venue') do
  @show = create(:show)
  @performance_one = create(:performance, show: @show, venue: @venue,
    performance_datetime: Time.new(2026, 6, 10, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 10, 18, 30))
  @performance_two = create(:performance, show: @show, venue: @venue,
    performance_datetime: Time.new(2026, 6, 11, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 11, 18, 30))
end

When('I assign a price band to the seat for each performance') do
  band_one = create(:price_band, performance: @performance_one)
  band_two = create(:price_band, performance: @performance_two)
  @spb_one = SeatPriceBand.new(seat: @seat, performance: @performance_one, price_band: band_one)
  @spb_two = SeatPriceBand.new(seat: @seat, performance: @performance_two, price_band: band_two)
end

Then('both seat price bands should be valid') do
  expect(@spb_one).to be_valid
  expect(@spb_two).to be_valid
end
