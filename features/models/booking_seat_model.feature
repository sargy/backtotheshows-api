Feature: BookingSeat model
  As a developer
  I want the BookingSeat model to link bookings to seats
  So that the price paid per seat is recorded at the time of booking

  # ── factory ───────────────────────────────────────────────────────────────────

  Scenario: Default factory produces a valid booking seat
    When I build a booking seat from the factory
    Then the booking seat should be valid

  # ── price_paid ───────────────────────────────────────────────────────────────

  Scenario: BookingSeat requires a price_paid
    When I build a booking seat without a price_paid
    Then the booking seat should be invalid
    And the booking seat errors should include "Price paid can't be blank"

  Scenario: price_paid cannot be negative
    When I build a booking seat with price_paid -1
    Then the booking seat should be invalid

  Scenario: price_paid of zero is valid for free seats
    When I build a booking seat with price_paid 0
    Then the booking seat should be valid

  Scenario: price_paid of 45.00 is valid
    When I build a booking seat with price_paid 45.00
    Then the booking seat should be valid

  # ── uniqueness ────────────────────────────────────────────────────────────────

  Scenario: Cannot add the same seat to the same booking twice
    Given a booking seat already exists
    When I build another booking seat with the same seat and booking
    Then the booking seat should be invalid
    And the booking seat errors should include "Seat has already been added"

  Scenario: The same seat can appear in different bookings
    Given a seat exists
    And two different bookings exist
    When I create a booking seat for that seat in each booking
    Then both booking seats should be valid

  # ── price snapshot ────────────────────────────────────────────────────────────

  Scenario: price_paid is stored as a snapshot independent of price band
    Given a booking seat exists with price_paid 45.00
    When the price band price changes to 60.00
    Then the booking seat price_paid should still be 45.00

  # ── dependent destroy ─────────────────────────────────────────────────────────

  Scenario: BookingSeat is destroyed when its booking is destroyed
    Given a booking seat exists
    When I destroy the booking
    Then there should be 0 booking seats in the database
