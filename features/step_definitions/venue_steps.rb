When('I create a venue with name {string} address {string} and capacity {int}') do |name, address, capacity|
  @venue = Venue.new(name: name, address: address, capacity: capacity)
end

When('I create a venue with no name') do
  @venue = Venue.new(address: "1 Test St", capacity: 100)
end

When('I create a venue with capacity {int}') do |capacity|
  @venue = Venue.new(name: "Test Venue", address: "1 Test St", capacity: capacity)
end

Then('the venue should be valid') do
  expect(@venue).to be_valid
end

Then('the venue should be invalid') do
  expect(@venue).not_to be_valid
end

Then('the venue should be persisted') do
  @venue.save!
  expect(@venue).to be_persisted
end

Then('the venue errors should include {string}') do |message|
  @venue.valid?
  expect(@venue.errors.full_messages).to include(message)
end

Given('a venue exists') do
  @venue = create(:venue)
end

When('I add {int} sections to the venue') do |count|
  count.times { |i| create(:section, venue: @venue, name: "Section #{i+1}", display_order: i) }
end

Then('the venue should have {int} sections') do |count|
  expect(@venue.sections.count).to eq(count)
end

Given('a venue exists with {int} sections') do |count|
  @venue = create(:venue)
  count.times { |i| create(:section, venue: @venue, name: "Section #{i+1}", display_order: i) }
end

When('I destroy the venue') do
  @venue.destroy
end

Then('there should be {int} sections in the database') do |count|
  expect(Section.count).to eq(count)
end
