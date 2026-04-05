Feature: Customer model
  As a developer
  I want the Customer model to enforce its rules
  So that invalid data cannot enter the system

  # ── factory ───────────────────────────────────────────────────────────────────

  Scenario: Default factory produces a valid customer
    When I build a customer from the factory
    Then the customer should be valid

  Scenario: Guest factory trait produces a valid customer
    When I build a guest customer from the factory
    Then the customer should be valid
    And the customer is_guest should be true - model

  Scenario: Registered factory trait produces a valid customer
    When I build a registered customer from the factory
    Then the customer should be valid
    And the customer is_guest should be false - model

  # ── email_address ─────────────────────────────────────────────────────────────

  Scenario: Customer requires an email_address
    When I build a customer without an email_address
    Then the customer should be invalid
    And the customer errors should include "Email address can't be blank"

  Scenario: Email address must be in a valid format
    When I build a customer with email_address "notanemail"
    Then the customer should be invalid
    And the customer errors should include "Email address is invalid"

  Scenario: Email address must be unique
    Given a registered customer exists with email "existing@example.com" - model
    When I build a customer with email_address "existing@example.com"
    Then the customer should be invalid
    And the customer errors should include "Email address has already been taken"

  Scenario: Email address uniqueness is case insensitive
    Given a registered customer exists with email "existing@example.com" - model
    When I build a customer with email_address "EXISTING@EXAMPLE.COM"
    Then the customer should be invalid
    And the customer errors should include "Email address has already been taken"

  Scenario: Email address with valid format is accepted
    When I build a customer with email_address "valid.user+tag@example.co.uk"
    Then the customer should be valid

  # ── first_name ────────────────────────────────────────────────────────────────

  Scenario: Customer requires a first_name
    When I build a customer without a first_name
    Then the customer should be invalid
    And the customer errors should include "First name can't be blank"

  # ── last_name ─────────────────────────────────────────────────────────────────

  Scenario: Customer requires a last_name
    When I build a customer without a last_name
    Then the customer should be invalid
    And the customer errors should include "Last name can't be blank"

  # ── phone ─────────────────────────────────────────────────────────────────────

  Scenario: Customer requires a phone number
    When I build a customer without a phone
    Then the customer should be invalid
    And the customer errors should include "Phone can't be blank"

  Scenario: Phone accepts a UK mobile number
    When I build a customer with phone "07700900123"
    Then the customer should be valid

  Scenario: Phone accepts a number with spaces
    When I build a customer with phone "077 0090 0123"
    Then the customer should be valid

  Scenario: Phone accepts a number with a plus prefix
    When I build a customer with phone "+447700900123"
    Then the customer should be valid

  Scenario: Phone accepts a number with parentheses
    When I build a customer with phone "(0770) 090 0123"
    Then the customer should be valid

  Scenario: Phone rejects letters
    When I build a customer with phone "notaphone"
    Then the customer should be invalid
    And the customer errors should include "Phone must be a valid phone number"

  Scenario: Phone rejects a number that is too short
    When I build a customer with phone "123"
    Then the customer should be invalid
    And the customer errors should include "Phone must be a valid phone number"

  # ── password — registered customers ──────────────────────────────────────────

  Scenario: Registered customer requires a password
    When I build a registered customer without a password
    Then the customer should be invalid
    And the customer errors should include "Password can't be blank"

  Scenario: Registered customer requires password_confirmation
    When I build a registered customer without a password_confirmation
    Then the customer should be invalid
    And the customer errors should include "Password confirmation can't be blank"

  Scenario: Password must be at least 8 characters
    When I build a registered customer with a password of "short"
    Then the customer should be invalid
    And the customer errors should include "Password is too short"

  Scenario: Passwords must match
    When I build a registered customer with mismatched passwords
    Then the customer should be invalid
    And the customer errors should include "Password confirmation doesn't match Password"

  Scenario: Valid password of 8 characters is accepted
    When I build a registered customer with a password of "exactly8"
    Then the customer should be valid

  # ── password — guest customers ────────────────────────────────────────────────

  Scenario: Guest customer does not require a password
    When I build a guest customer without a password
    Then the customer should be valid

  Scenario: Guest customer does not require password_confirmation
    When I build a guest customer without a password_confirmation
    Then the customer should be valid

  # ── password security ─────────────────────────────────────────────────────────

  Scenario: Password is stored as a digest not plain text
    When I create a registered customer with password "mypassword123"
    Then the password_digest should not equal "mypassword123"
    And the password_digest should be present

  Scenario: Customer authenticates with the correct password
    When I create a registered customer with password "mypassword123"
    Then the customer should authenticate with "mypassword123"

  Scenario: Customer does not authenticate with the wrong password
    When I create a registered customer with password "mypassword123"
    Then the customer should not authenticate with "wrongpassword"

  # ── #full_name ────────────────────────────────────────────────────────────────

  Scenario: full_name combines first and last name
    When I build a customer with first_name "John" and last_name "Smith"
    Then the full_name should be "John Smith"

  Scenario: full_name works with single word names
    When I build a customer with first_name "Cher" and last_name "."
    Then the full_name should be "Cher ."

  # ── persistence ───────────────────────────────────────────────────────────────

  Scenario: Valid registered customer can be saved to the database
    When I create a valid registered customer
    Then the customer should be persisted
    And the customer count should be 1

  Scenario: Valid guest customer can be saved to the database
    When I create a valid guest customer
    Then the customer should be persisted
    And the customer is_guest should be true - model

  Scenario: Invalid customer cannot be saved to the database
    When I try to create a customer without an email_address
    Then the customer should not be persisted
    And the customer count should be 0
