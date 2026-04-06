Feature: Bookings API
  As an authenticated customer
  I want to create and manage a booking
  So that I can purchase tickets for a performance

  Background:
    Given a venue exists
    And a show exists
    And a performance exists for that show and venue
    And a section exists for the venue
    And I have an active session with customer information

  # ── POST /api/v1/bookings ─────────────────────────────────────────────────────

  Scenario: Successfully creating a booking
    Given I have 2 seats held by my session
    When I POST to create a booking with those seats
    Then the response status should be 201
    And the response should include a booking_reference starting with "BTS-"
    And the booking_status should be "pending"
    And 2 booking_seat records should exist
    And the seats should still be held not sold

  Scenario: Creating a booking extends seat holds to 10 minutes
    Given I have 1 seat held by my session
    When I POST to create a booking with those seats
    Then the seat hold should be extended to at least 10 minutes from now

  Scenario: Total amount is calculated server side
    Given I have 2 seats held at 45.00 GBP each
    When I POST to create a booking with those seats
    Then the total_amount should be 90.0

  Scenario: Creating a booking requires a session
    Given I have 1 seat held by my session
    When I POST to create a booking without a token
    Then the response status should be 401

  Scenario: Creating a booking requires a customer in the session
    Given I have 1 seat held by my session
    When I POST to create a booking with a session that has no customer
    Then the response status should be 422

  Scenario: Cannot book a seat not held by this session
    Given a seat is held by a different session
    When I POST to create a booking with that seat
    Then the response status should be 409
    And the response error code should be "SEAT_NOT_HELD"
    And no booking should be created

  Scenario: Cannot create a booking with no seats
    When I POST to create a booking with no seats
    Then the response status should be 422

  # ── POST /api/v1/bookings/:id/payment ────────────────────────────────────────

  Scenario: Successfully recording payment details
    Given I have a pending booking
    And Stripe will successfully authorise the payment
    When I POST the payment details for the booking
    Then the response status should be 201
    And a payment record should exist with status "authorised"
    And the payment captured_at should be nil
    And the seats should still be held not sold
    And the response should include a message about T&Cs

  Scenario: Payment extends seat holds to 10 minutes
    Given I have a pending booking
    And Stripe will successfully authorise the payment
    When I POST the payment details for the booking
    Then the seat hold should be extended to at least 10 minutes from now

  Scenario: Payment requires a provider_token
    Given I have a pending booking
    When I POST payment details without a provider_token
    Then the response status should be 422

  Scenario: Cannot pay for an already confirmed booking
    Given I have a confirmed booking
    And Stripe will successfully authorise the payment
    When I POST the payment details for the booking
    Then the response status should be 422
    And the response error code should be "INVALID_BOOKING_STATUS"

  # ── POST /api/v1/bookings/:id/confirm ────────────────────────────────────────

  Scenario: Successfully confirming a booking
    Given I have a pending booking with an authorised payment
    And Stripe will successfully capture the payment
    When I POST to confirm the booking with terms accepted
    Then the response status should be 200
    And the booking_status should be "confirmed"
    And the payment status should be updated to "captured"
    And the seats should be marked as sold
    And the response should include tickets
    And the response message should be "Booking confirmed. Your tickets have been issued."

  Scenario: Confirm updates the session with the booking reference
    Given I have a pending booking with an authorised payment
    And Stripe will successfully capture the payment
    When I POST to confirm the booking with terms accepted
    Then the session should contain the booking_confirmed reference

  Scenario: Cannot confirm without accepting terms
    Given I have a pending booking with an authorised payment
    When I POST to confirm the booking without accepting terms
    Then the response status should be 422
    And the response error code should be "TERMS_NOT_ACCEPTED"
    And the booking should still be pending
    And the seats should still be held not sold

  Scenario: Cannot confirm a booking with no payment
    Given I have a pending booking with no payment
    When I POST to confirm the booking with terms accepted
    Then the response status should be 422
    And the response error code should be "NO_PAYMENT"

  Scenario: Cannot confirm an already confirmed booking
    Given I have a confirmed booking
    When I POST to confirm the booking with terms accepted
    Then the response status should be 422
    And the response error code should be "INVALID_BOOKING_STATUS"

  # ── GET /api/v1/bookings/:id ──────────────────────────────────────────────────

  Scenario: Getting a confirmed booking returns tickets
    Given I have a confirmed booking with seats
    When I GET the booking
    Then the response status should be 200
    And the response should include a booking_reference
    And the response should include tickets
    And each ticket should include seat details
    And the response should include performance details

  Scenario: Cannot get tickets for a pending booking
    Given I have a pending booking
    When I GET the booking
    Then the response status should be 422
    And the response error code should be "BOOKING_NOT_CONFIRMED"

  Scenario: Cannot get another customer's booking
    Given another customer has a confirmed booking
    When I GET that booking
    Then the response status should be 404

  Scenario: Getting a booking requires authentication
    Given I have a confirmed booking with seats
    When I GET the booking without a token
    Then the response status should be 401
