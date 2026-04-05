Feature: POST /api/v1/customers
  As a user with an active session
  I want to register as a customer
  So that I can complete a booking

  Background:
    Given I have an active session

  # ── authentication ────────────────────────────────────────────────────────────

  Scenario: Request requires a valid session token
    When I POST to /api/v1/customers without a token
    Then the response status should be 401

  # ── is_guest determined by password params ────────────────────────────────────

  Scenario: Customer is registered when password params are supplied
    When I POST to /api/v1/customers with valid details and a password
    Then the response status should be 201
    And the customer is_guest should be false
    And the database customer is_guest should be false

  Scenario: Customer is a guest when no password params are supplied
    When I POST to /api/v1/customers with details but no password
    Then the response status should be 201
    And the customer is_guest should be true
    And the database customer is_guest should be true

  Scenario: Customer is a guest when only password is supplied without confirmation
    When I POST to /api/v1/customers with only a password and no confirmation
    Then the response status should be 201
    And the customer is_guest should be true

  Scenario: Customer is a guest when only password_confirmation is supplied
    When I POST to /api/v1/customers with only a confirmation and no password
    Then the response status should be 201
    And the customer is_guest should be true

  # ── new customer ──────────────────────────────────────────────────────────────

  Scenario: Successfully creating a new registered customer
    When I POST to /api/v1/customers with valid details and a password
    Then the response status should be 201
    And the response should include the customer email_address
    And the response should include the customer first_name
    And the response should include the customer last_name
    And the response should include the customer phone

  Scenario: Response does not include sensitive fields
    When I POST to /api/v1/customers with valid details and a password
    Then the response should not include "password_digest"
    And the response should not include "password"
    And the response should not include "created_at"

  Scenario: Creating a customer requires email_address
    When I POST to /api/v1/customers without an email_address
    Then the response status should be 422
    And the response should contain errors

  Scenario: Creating a customer requires first_name
    When I POST to /api/v1/customers without a first_name
    Then the response status should be 422

  Scenario: Creating a customer requires last_name
    When I POST to /api/v1/customers without a last_name
    Then the response status should be 422

  Scenario: Creating a customer requires phone
    When I POST to /api/v1/customers without a phone
    Then the response status should be 422

  Scenario: Phone must be a valid number
    When I POST to /api/v1/customers with phone "notaphone"
    Then the response status should be 422

  Scenario: Password must be at least 8 characters when supplied
    When I POST to /api/v1/customers with a password that is too short
    Then the response status should be 422

  Scenario: Passwords must match when supplied
    When I POST to /api/v1/customers with mismatched passwords
    Then the response status should be 422

  # ── session data ──────────────────────────────────────────────────────────────

  Scenario: Customer details are added to the session on success
    When I POST to /api/v1/customers with valid details and a password
    Then the session data should contain the customer id
    And the session data should contain the email_address
    And the session data should contain first_name "John"
    And the session data should contain is_guest false

  Scenario: Guest customer details are added to session with is_guest true
    When I POST to /api/v1/customers with details but no password
    Then the session data should contain the customer id
    And the session data should contain is_guest true

  Scenario: Existing non-customer session data is preserved
    Given my session has existing data with key "seat_hold" and value "some-hold"
    When I POST to /api/v1/customers with valid details and a password
    Then the session data should still contain "seat_hold" with value "some-hold"

  # ── existing registered customer ──────────────────────────────────────────────

  Scenario: Fails when a registered customer already has that email
    Given a registered customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and a password
    Then the response status should be 409
    And the response error code should be "CUSTOMER_EXISTS"
    And the response error should be "An account with this email address already exists"

  Scenario: Email lookup is case insensitive
    Given a registered customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "JOHN.SMITH@EXAMPLE.COM" and a password
    Then the response status should be 409

  # ── existing guest customer — with password ───────────────────────────────────

  Scenario: Upgrades a guest to registered when password is supplied
    Given a guest customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and a password
    Then the response status should be 200
    And the customer is_guest should be false
    And the database customer is_guest should be false
    And only one customer record should exist

  Scenario: Updates guest details on upgrade
    Given a guest customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and a password
    Then the customer first_name should be updated to "John"
    And the customer last_name should be updated to "Smith"

  Scenario: Adds converted customer to session with is_guest false
    Given a guest customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and a password
    Then the session data should contain the customer id
    And the session data should contain is_guest false

  # ── existing guest customer — without password ────────────────────────────────

  Scenario: Keeps guest as guest when no password is supplied
    Given a guest customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and no password
    Then the response status should be 200
    And the customer is_guest should be true
    And the database customer is_guest should be true

  Scenario: Still updates guest details even without password
    Given a guest customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and no password
    Then the customer first_name should be updated to "John"

  Scenario: Session is_guest remains true when guest not upgraded
    Given a guest customer exists with email "john.smith@example.com"
    When I POST to /api/v1/customers with email "john.smith@example.com" and no password
    Then the session data should contain is_guest true
