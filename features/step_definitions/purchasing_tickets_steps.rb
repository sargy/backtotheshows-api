
      def performance_summary(performance)
        {
          id:                   performance.id,
          performance_datetime: performance.performance_datetime,
          doors_open_datetime:  performance.doors_open_datetime,
          status:               performance.status,
          show: {
            id:               performance.show.id,
            title:            performance.show.title,
            age_guidance:     performance.show.age_guidance,
            duration_minutes: performance.show.duration_minutes
          },
          venue: {
            id:      performance.venue.id,
            name:    performance.venue.name,
            address: performance.venue.address
          }
        }
      end

      def performance_detail(performance)
        {
          id:                   performance.id,
          performance_datetime: performance.performance_datetime,
          doors_open_datetime:  performance.doors_open_datetime,
          status:               performance.status,
          show: {
            id:               performance.show.id,
            title:            performance.show.title,
            description:      performance.show.description,
            age_guidance:     performance.show.age_guidance,
            duration_minutes: performance.show.duration_minutes
          },
          venue: {
            id:       performance.venue.id,
            name:     performance.venue.name,
            address:  performance.venue.address,
            capacity: performance.venue.capacity
          }
        }
      end

Given('tickets are on sale') do
  load Rails.root.join('db/seeds.rb')
end

Given('I am not a registered customer') do
  @customer_type = :unregistered
  @customer_email = Faker::Internet.email

  post '/api/v1/auth/guest'
  expect(last_response.status).to eq(200)

  @token   = JSON.parse(last_response.body)['token']
  decoded = JsonWebToken.decode(@token)
  jti = decoded[:jti]
  expect(jti).to be_present

  session = Session.find_by(jti: jti)
  
  expect(session).to be_present
  expect(session.jti).to eq(jti)
end

When('I view the performances') do
  get '/api/v1/performances'
  @performances = JSON.parse(last_response.body)
end

Then('I should see all performances') do
  expect(@performances.size).to eq(Performance.all.count)

  performances = Performance.includes(:show, :venue).order(:performance_datetime)
  expect(JSON.parse(performances.all.map { |p| performance_summary(p) }.to_json)).to eq(@performances)
end

When('I get details of a single performance') do
  @performance_id = @performances.first['id']
  get "/api/v1/performances/#{@performance_id}"
  @performance = JSON.parse(last_response.body)
end

Then('I should see the details of the performance including show and venue') do
  expect(JSON.parse(performance_detail(Performance.find(@performance_id)).to_json)).to eq(@performance)
end

When('I view the the seats for the performance') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('I should see the details of seats') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('I should see the type of the seats') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('I should see the purchase price of the seat') do
  pending # Write code here that turns the phrase above into concrete actions
end

When('I select seats for the performance') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service holds the seats for the customer') do
  pending # Write code here that turns the phrase above into concrete actions
end

When('I entry my details to purchase the seats') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service captures the customer details') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service creates a booking') do
  pending # Write code here that turns the phrase above into concrete actions
end

When('I complete the payment entry') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service captures the payment method') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service captures the provider\'s reference token') do
  pending # Write code here that turns the phrase above into concrete actions
end

When('I agreed to the terms & conditions and confirm the booking') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service takes payment') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service completes the booking') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('the service sends an email to confirm the') do
  pending # Write code here that turns the phrase above into concrete actions
end

Then('I should see the details of the booking') do
  pending # Write code here that turns the phrase above into concrete actions
end
