Given('a seat exists') do
  @venue   = create(:venue)
  @section = create(:section, venue: @venue)
  @seat    = create(:seat, section: @section)
end

When('I destroy the booking') do
  @booking.destroy
end