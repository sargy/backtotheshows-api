UUID_REGEX = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/i

Given('no sessions exist') do
  Session.delete_all
end

When('I create a session with an expires_at 30 minutes from now') do
  @session = Session.new(expires_at: 30.minutes.from_now, data: {})
end

When('I create a session without providing a jti') do
  @session = create(:session, jti: nil)
end

When('I create a session without providing data') do
  @session = create(:session, data: {})
end

When('I create a session with data containing user_id {int}') do |user_id|
  @session = create(:session, data: { user_id: user_id })
  @session.reload
end

When('I create a session with no expires_at') do
  @session = Session.new(data: {}, expires_at: nil)
  @session.valid?
end

When('I create a session that expired {int} hour ago') do |hours|
  @session = create(:session, expires_at: hours.hours.ago)
end

When('I create a session that expires {int} minutes from now') do |minutes|
  @session = create(:session, expires_at: minutes.minutes.from_now)
end

Given('a session exists with jti {string}') do |jti|
  create(:session, jti: jti)
end

When('I create another session with jti {string}') do |jti|
  @session = Session.new(jti: jti, expires_at: 24.hours.from_now, data: {})
  @session.valid?
end

Given('a session exists with last_seen_at {int} minutes ago') do |minutes|
  @session = create(:session, last_seen_at: minutes.minutes.ago)
end

When('I touch the session last seen') do
  @session.touch_last_seen!
end

Given('{int} active sessions exist') do |count|
  count.times { create(:session, expires_at: 24.hours.from_now) }
end

Given('{int} expired session exists') do |count|
  count.times { create(:session, :expired) }
end

When('I query the active sessions') do
  @results = Session.active
end

When('I query the expired sessions') do
  @results = Session.expired
end

Then('the session should be valid') do
  expect(@session).to be_valid
end

Then('the session should be invalid') do
  expect(@session).not_to be_valid
end

Then('the session should be persisted') do
  @session.save! unless @session.persisted?
  expect(@session).to be_persisted
end

Then('the session jti should be a valid UUID') do
  expect(@session.jti).to match(UUID_REGEX)
end

Then('the session data should be an empty hash') do
  expect(@session.data).to eq({})
end

Then('the session data should contain user_id {int}') do |user_id|
  expect(@session.data['user_id']).to eq(user_id)
end

Then('the session errors should include {string}') do |message|
  expect(@session.errors.full_messages).to include(message)
end

Then('the session should be expired') do
  expect(@session.expired?).to be true
end

Then('the session should be active') do
  expect(@session.active?).to be true
end

Then('the session last_seen_at should be within the last {int} seconds') do |seconds|
  expect(@session.reload.last_seen_at).to be_within(seconds.seconds).of(Time.current)
end

Then('I should get {int} session(s) back') do |count|
  expect(@results.count).to eq(count)
end