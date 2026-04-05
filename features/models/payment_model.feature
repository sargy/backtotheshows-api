Feature: Payment model
  As a developer
  I want the Payment model to track Stripe payment state
  So that the system knows whether funds have been authorised, captured or refunded

  # ── factory ───────────────────────────────────────────────────────────────────

  Scenario: Default factory produces a valid payment
    When I build a payment from the factory
    Then the payment should be valid

  Scenario: Authorised trait produces a valid payment
    When I build an authorised payment
    Then the payment should be valid
    And the payment status should be "authorised"
    And the captured_at should be nil

  Scenario: Captured trait produces a valid payment
    When I build a captured payment
    Then the payment should be valid
    And the payment status should be "captured"
    And the captured_at should be present

  Scenario: Failed trait produces a valid payment
    When I build a failed payment
    Then the payment should be valid
    And the payment status should be "failed"

  Scenario: Refunded trait produces a valid payment
    When I build a refunded payment
    Then the payment should be valid
    And the payment status should be "refunded"

  # ── payment_provider ──────────────────────────────────────────────────────────

  Scenario: Payment requires a payment_provider
    When I build a payment without a payment_provider
    Then the payment should be invalid
    And the payment errors should include "Payment provider can't be blank"

  Scenario: Payment provider must be from the allowed list
    When I build a payment with provider "paypal"
    Then the payment should be invalid
    And the payment errors should include "Payment provider is not included in the list"

  Scenario: Stripe is a valid payment provider
    When I build a payment with provider "stripe"
    Then the payment should be valid

  # ── provider_transaction_id ───────────────────────────────────────────────────

  Scenario: Payment requires a provider_transaction_id
    When I build a payment without a provider_transaction_id
    Then the payment should be invalid
    And the payment errors should include "Provider transaction can't be blank"

  Scenario: provider_transaction_id must be unique
    Given a payment exists with provider_transaction_id "pi_unique123"
    When I build a payment with provider_transaction_id "pi_unique123"
    Then the payment should be invalid
    And the payment errors should include "Provider transaction has already been taken"

  Scenario: Different provider_transaction_ids are allowed
    Given a payment exists with provider_transaction_id "pi_first123"
    When I build a payment with provider_transaction_id "pi_second456"
    Then the payment should be valid

  # ── amount ────────────────────────────────────────────────────────────────────

  Scenario: Payment requires an amount
    When I build a payment without an amount
    Then the payment should be invalid
    And the payment errors should include "Amount can't be blank"

  Scenario: Amount must be greater than zero
    When I build a payment with amount 0
    Then the payment should be invalid

  Scenario: Negative amount is invalid
    When I build a payment with amount -10
    Then the payment should be invalid

  Scenario: Positive amount is valid
    When I build a payment with amount 45.00
    Then the payment should be valid

  # ── currency ──────────────────────────────────────────────────────────────────

  Scenario: Payment requires a currency
    When I build a payment without a currency
    Then the payment should be invalid
    And the payment errors should include "Currency can't be blank"

  Scenario: GBP is a valid currency
    When I build a payment with currency "GBP"
    Then the payment should be valid

  Scenario: EUR is a valid currency
    When I build a payment with currency "EUR"
    Then the payment should be valid

  Scenario: USD is a valid currency
    When I build a payment with currency "USD"
    Then the payment should be valid

  Scenario: Unsupported currency is invalid
    When I build a payment with currency "JPY"
    Then the payment should be invalid
    And the payment errors should include "Currency is not included in the list"

  # ── status ────────────────────────────────────────────────────────────────────

  Scenario: Payment requires a status
    When I build a payment without a status
    Then the payment should be invalid
    And the payment errors should include "Status can't be blank"

  Scenario: Status must be from the allowed list
    When I build a payment with status "pending"
    Then the payment should be invalid
    And the payment errors should include "Status is not included in the list"

  Scenario: Authorised is a valid status
    When I build a payment with status "authorised"
    Then the payment should be valid

  Scenario: Captured is a valid status
    When I build a payment with status "captured"
    Then the payment should be valid

  Scenario: Failed is a valid status
    When I build a payment with status "failed"
    Then the payment should be valid

  Scenario: Refunded is a valid status
    When I build a payment with status "refunded"
    Then the payment should be valid

  # ── authorised_at ─────────────────────────────────────────────────────────────

  Scenario: Payment requires authorised_at
    When I build a payment without an authorised_at
    Then the payment should be invalid
    And the payment errors should include "Authorised at can't be blank"

  # ── captured_at ───────────────────────────────────────────────────────────────

  Scenario: captured_at is required when status is captured
    When I build a captured payment without a captured_at
    Then the payment should be invalid
    And the payment errors should include "Captured at can't be blank"

  Scenario: captured_at is not required when status is authorised
    When I build an authorised payment without a captured_at
    Then the payment should be valid

  Scenario: captured_at is not required when status is failed
    When I build a failed payment without a captured_at
    Then the payment should be valid

  # ── card_last_four ────────────────────────────────────────────────────────────

  Scenario: card_last_four can be nil
    When I build a payment with no card_last_four
    Then the payment should be valid

  Scenario: card_last_four must be exactly 4 digits
    When I build a payment with card_last_four "4242"
    Then the payment should be valid

  Scenario: card_last_four with letters is invalid
    When I build a payment with card_last_four "abcd"
    Then the payment should be invalid
    And the payment errors should include "Card last four must be exactly 4 digits"

  Scenario: card_last_four with 3 digits is invalid
    When I build a payment with card_last_four "123"
    Then the payment should be invalid

  Scenario: card_last_four with 5 digits is invalid
    When I build a payment with card_last_four "12345"
    Then the payment should be invalid

  # ── predicate methods ─────────────────────────────────────────────────────────

  Scenario: authorised? returns true for an authorised payment
    When I build an authorised payment
    Then the payment should be authorised

  Scenario: captured? returns true for a captured payment
    When I build a captured payment
    Then the payment should be captured

  Scenario: failed? returns true for a failed payment
    When I build a failed payment
    Then the payment should be failed

  Scenario: refunded? returns true for a refunded payment
    When I build a refunded payment
    Then the payment should be refunded

  # ── capture! ─────────────────────────────────────────────────────────────────

  Scenario: capture! transitions an authorised payment to captured
    Given an authorised payment exists
    When I call capture! on the payment
    Then the payment status should be "captured"
    And the captured_at should be present
    And the change should be persisted

  # ── fail! ────────────────────────────────────────────────────────────────────

  Scenario: fail! transitions an authorised payment to failed
    Given an authorised payment exists
    When I call fail! on the payment
    Then the payment status should be "failed"
    And the change should be persisted

  # ── refund! ──────────────────────────────────────────────────────────────────

  Scenario: refund! transitions a captured payment to refunded
    Given a captured payment exists
    When I call refund! on the payment
    Then the payment status should be "refunded"
    And the change should be persisted

  # ── scopes ───────────────────────────────────────────────────────────────────

  Scenario: authorised scope returns only authorised payments
    Given 2 authorised payments exist
    And 1 captured payment exists
    And 1 failed payment exists
    When I query the authorised scope
    Then I should get 2 payments back

  Scenario: captured scope returns only captured payments
    Given 1 captured payment exists
    And 2 authorised payments exist
    When I query the captured scope
    Then I should get 1 payment back

  Scenario: failed scope returns only failed payments
    Given 1 failed payment exists
    And an authorised payment exists
    When I query the failed scope
    Then I should get 1 payment back

  Scenario: refunded scope returns only refunded payments
    Given 1 refunded payment exists
    And 1 captured payment exists
    When I query the refunded scope
    Then I should get 1 payment back
