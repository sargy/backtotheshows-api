Given('a show exists') do
  @show = create(:show)
end

#Given('a venue exists') do
#  @venue ||= create(:venue)
#end

Given('a persisted performance exists') do
  @show  ||= create(:show)
  @venue ||= create(:venue)
  @performance = create(:performance, show: @show, venue: @venue)
end

When('I create a performance for that show at that venue') do
  @performance = Performance.new(
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(2026, 6, 10, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 10, 18, 30),
    status:               'scheduled'
  )
end

When('I create a performance with status {string}') do |status|
  @performance = Performance.new(
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(2026, 6, 10, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 10, 18, 30),
    status:               status
  )
end

When('I create a performance where doors open after it starts') do
  @performance = Performance.new(
    show:                 @show,
    venue:                @venue,
    performance_datetime: Time.new(2026, 6, 10, 19, 30),
    doors_open_datetime:  Time.new(2026, 6, 10, 20, 00),
    status:               'scheduled'
  )
end

Then('the performance should be valid') do
  expect(@performance).to be_valid
end

Then('the performance should be invalid') do
  expect(@performance).not_to be_valid
end

Then('the performance should be persisted') do
  @performance.save!
  expect(@performance).to be_persisted
end

Then('the performance errors should include {string}') do |message|
  @performance.valid?
  expect(@performance.errors.full_messages).to include(message)
end

When('I add {int} price bands to the performance') do |count|
  count.times { |i| create(:price_band, performance: @performance, name: "Band #{i+1}") }
end

Then('the performance should have {int} price bands') do |count|
  expect(@performance.price_bands.count).to eq(count)
end

Given('a section with {int} seats exists for that performance\'s venue') do |count|
  @section = create(:section, venue: @performance.venue)
  @seats = count.times.map { |i| create(:seat, section: @section, seat_number: i + 1) }
end

When('I assign all seats to the performance via a price band') do
  @price_band = create(:price_band, performance: @performance)
  @seats.each do |seat|
    create(:seat_price_band, seat: seat, performance: @performance, price_band: @price_band)
  end
end

Then('the performance should have {int} seats') do |count|
  expect(@performance.seats.count).to eq(count)
end
