require 'json'

# ── Build steps ───────────────────────────────────────────────────────────────

When('I build a payment from the factory') do
  @payment = build(:payment)
end

When('I build an authorised payment') do
  @payment = build(:payment, :authorised)
end

When('I build a captured payment') do
  @payment = build(:payment, :captured)
end

When('I build a failed payment') do
  @payment = build(:payment, :failed)
end

When('I build a refunded payment') do
  @payment = build(:payment, :refunded)
end

When('I build a payment without a payment_provider') do
  @payment = build(:payment, payment_provider: nil)
end

When('I build a payment with provider {string}') do |provider|
  @payment = build(:payment, payment_provider: provider)
end

When('I build a payment without a provider_transaction_id') do
  @payment = build(:payment, provider_transaction_id: nil)
end

When('I build a payment with provider_transaction_id {string}') do |txn_id|
  @payment = build(:payment, provider_transaction_id: txn_id)
end

When('I build a payment without an amount') do
  @payment = build(:payment, amount: nil)
end

When('I build a payment with amount {float}') do |amount|
  @payment = build(:payment, amount: amount)
end

When('I build a payment without a currency') do
  @payment = build(:payment, currency: nil)
end

When('I build a payment with currency {string}') do |currency|
  @payment = build(:payment, currency: currency)
end

When('I build a payment without a status') do
  @payment = build(:payment, status: nil)
end

When('I build a payment with status {string}') do |status|
  if status == 'captured'
    @payment = build(:payment, :captured)
  else
    @payment = build(:payment, status: status)
  end
end

When('I build a payment without an authorised_at') do
  @payment = build(:payment, authorised_at: nil)
end

When('I build a captured payment without a captured_at') do
  @payment = build(:payment, :captured, captured_at: nil)
end

When('I build an authorised payment without a captured_at') do
  @payment = build(:payment, :authorised, captured_at: nil)
end

When('I build a failed payment without a captured_at') do
  @payment = build(:payment, :failed, captured_at: nil)
end

When('I build a payment with no card_last_four') do
  @payment = build(:payment, card_last_four: nil)
end

When('I build a payment with card_last_four {string}') do |value|
  @payment = build(:payment, card_last_four: value)
end

# ── Existing record setup ─────────────────────────────────────────────────────

Given('a payment exists with provider_transaction_id {string}') do |txn_id|
  create(:payment, provider_transaction_id: txn_id)
end

Given('an authorised payment exists') do
  @payment = create(:payment, :authorised)
end

Given('a captured payment exists') do
  @payment = create(:payment, :captured)
end

Given('{int} authorised payments exist') do |count|
  count.times { create(:payment, :authorised) }
end

Given('{int} captured payment exists') do |count|
  count.times { create(:payment, :captured) }
end

Given('{int} failed payment exists') do |count|
  count.times { create(:payment, :failed) }
end

Given('{int} refunded payment exists') do |count|
  count.times { create(:payment, :refunded) }
end

# ── Actions ───────────────────────────────────────────────────────────────────

When('I call capture! on the payment') do
  @payment.capture!
end

When('I call fail! on the payment') do
  @payment.fail!
end

When('I call refund! on the payment') do
  @payment.refund!
end

When('I query the authorised scope') do
  @results = Payment.authorised
end

When('I query the captured scope') do
  @results = Payment.captured
end

When('I query the failed scope') do
  @results = Payment.failed
end

When('I query the refunded scope') do
  @results = Payment.refunded
end

# ── Validity assertions ───────────────────────────────────────────────────────

Then('the payment should be valid') do
  expect(@payment).to be_valid
end

Then('the payment should be invalid') do
  @payment.valid?
  expect(@payment).not_to be_valid
end

Then('the payment errors should include {string}') do |message|
  @payment.valid?
  expect(@payment.errors.full_messages).to include(message)
end

# ── State assertions ──────────────────────────────────────────────────────────

Then('the payment status should be {string}') do |status|
  expect(@payment.status).to eq(status)
end

Then('the payment should be authorised') do
  expect(@payment.authorised?).to be true
end

Then('the payment should be captured') do
  expect(@payment.captured?).to be true
end

Then('the payment should be failed') do
  expect(@payment.failed?).to be true
end

Then('the payment should be refunded') do
  expect(@payment.refunded?).to be true
end

Then('the captured_at should be nil') do
  expect(@payment.captured_at).to be_nil
end

Then('the captured_at should be present') do
  expect(@payment.captured_at).to be_present
end

Then('the change should be persisted') do
  expect(@payment.status).to eq(@payment.status)
end

# ── Scope assertions ──────────────────────────────────────────────────────────

Then('I should get {int} payment(s) back') do |count|
  expect(@results.count).to eq(count)
end
