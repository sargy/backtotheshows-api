Feature: Booking model
  As a developer
  I want the Booking model to enforce its rules
  So that bookings are always in a consistent state

  # ── factory ───────────────────────────────────────────────────────────────────

  Scenario: Default factory produces a valid booking
    When I build a booking from the factory
    Then the booking should be valid

  Scenario: Confirmed trait produces a valid booking
    When I build a confirmed booking from the factory
    Then the booking should be valid
    And the booking status should be "confirmed"

  Scenario: Cancelled trait produces a valid booking
    When I build a cancelled booking from the factory
    Then the booking should be valid
    And the booking status should be "cancelled"

  # ── booking_status ────────────────────────────────────────────────────────────

  Scenario: Booking requires a booking_status
    When I build a booking without a booking_status
    Then the booking should be invalid
    And the booking errors should include "Booking status can't be blank"

  Scenario: Booking status must be from the allowed list
    When I build a booking with status "unknown"
    Then the booking should be invalid
    And the booking errors should include "Booking status is not included in the list"

  Scenario: Pending is a valid booking status
    When I build a booking with status "pending"
    Then the booking should be valid

  Scenario: Confirmed is a valid booking status
    When I build a booking with status "confirmed"
    Then the booking should be valid

  Scenario: Cancelled is a valid booking status
    When I build a booking with status "cancelled"
    Then the booking should be valid

  # ── delivery_method ───────────────────────────────────────────────────────────

  Scenario: Booking requires a delivery_method
    When I build a booking without a delivery_method
    Then the booking should be invalid
    And the booking errors should include "Delivery method can't be blank"

  Scenario: Delivery method must be from the allowed list
    When I build a booking with delivery_method "carrier_pigeon"
    Then the booking should be invalid
    And the booking errors should include "Delivery method is not included in the list"

  Scenario: Email is a valid delivery method
    When I build a booking with delivery_method "email"
    Then the booking should be valid

  Scenario: Print is a valid delivery method
    When I build a booking with delivery_method "print"
    Then the booking should be valid

  Scenario: Collect is a valid delivery method
    When I build a booking with delivery_method "collect"
    Then the booking should be valid

  # ── total_amount ──────────────────────────────────────────────────────────────

  Scenario: Booking requires a total_amount
    When I build a booking without a total_amount
    Then the booking should be invalid
    And the booking errors should include "Total amount can't be blank"

  Scenario: Total amount cannot be negative
    When I build a booking with total_amount -1
    Then the booking should be invalid

  Scenario: Total amount of zero is valid for free bookings
    When I build a booking with total_amount 0
    Then the booking should be valid

  Scenario: Total amount of 45.00 is valid
    When I build a booking with total_amount 45.00
    Then the booking should be valid

  # ── booking_reference ─────────────────────────────────────────────────────────

  Scenario: Booking reference is auto generated on create
    When I create a booking without providing a reference
    Then the booking_reference should be present
    And the booking_reference should start with "BTS-"
    And the booking_reference should be 12 characters long

  Scenario: Booking reference must be unique
    Given a booking exists with reference "BTS-MYREF123"
    When I build a booking with reference "BTS-MYREF123"
    Then the booking should be invalid
    And the booking errors should include "Booking reference has already been taken"

  Scenario: Auto generated references are unique
    When I create 5 bookings without providing references
    Then all booking references should be unique

  # ── booked_at ─────────────────────────────────────────────────────────────────

  Scenario: booked_at is set automatically on create
    When I create a booking without providing a booked_at
    Then the booked_at should be present
    And the booked_at should be within 5 seconds of now

  # ── predicate methods ─────────────────────────────────────────────────────────

  Scenario: pending? returns true for a pending booking
    When I build a booking with status "pending"
    Then the booking should be pending

  Scenario: confirmed? returns true for a confirmed booking
    When I build a booking with status "confirmed"
    Then the booking should be confirmed

  Scenario: cancelled? returns true for a cancelled booking
    When I build a booking with status "cancelled"
    Then the booking should be cancelled

  # ── confirm! ─────────────────────────────────────────────────────────────────

  Scenario: confirm! transitions a pending booking to confirmed
    Given a pending booking exists
    When I call confirm! on the booking
    Then the booking status should be "confirmed"
    And the change should be persisted to the database

  # ── cancel! ──────────────────────────────────────────────────────────────────

  Scenario: cancel! transitions a pending booking to cancelled
    Given a pending booking exists
    When I call cancel! on the booking
    Then the booking status should be "cancelled"
    And the change should be persisted to the database

  # ── scopes ───────────────────────────────────────────────────────────────────

  Scenario: pending scope returns only pending bookings
    Given 2 pending bookings exist
    And 1 confirmed booking exists
    And 1 cancelled booking exists
    When I query the pending scope
    Then I should get 2 bookings back

  Scenario: confirmed scope returns only confirmed bookings
    Given 2 pending bookings exist
    And 1 confirmed booking exists
    When I query the confirmed scope
    Then I should get 1 booking back

  Scenario: cancelled scope returns only cancelled bookings
    Given 1 cancelled booking exists
    And 2 pending bookings exist
    When I query the cancelled scope
    Then I should get 1 booking back

  # ── associations ─────────────────────────────────────────────────────────────

  Scenario: Destroying a booking destroys its booking_seats
    Given a booking exists with 2 booking seats
    When I destroy the booking
    Then there should be 0 booking_seats in the database
