Feature: Seat holds
  I want to place a hold on a seat
  So that I have time to complete my booking without someone else taking it

  Background:
    Given a venue exists
    And a show exists
    And a performance exists for that show and venue
    And a section exists for the venue
    And a seat exists in that section
    And a price band exists for the performance
    And the seat is assigned to the performance via the price band
    And I have an active session

  # ── POST hold ────────────────────────────────────────────────────────────────

  Scenario: Successfully holding an available seat
    When I POST to hold the seat
    Then the response status should be 201
    And the response status field should be "held"
    And the seat availability status should be "held"
    And the held_by_session_id should match my session jti

  Scenario: Hold records the session jti against the seat
    When I POST to hold the seat
    Then the held_by_session_id in the database should be my session jti

  Scenario: Hold sets an expiry 15 minutes from now
    When I POST to hold the seat
    Then the held_until should be approximately 15 minutes from now

  Scenario: Hold response includes the seat and performance ids
    When I POST to hold the seat
    Then the response should include the seat id
    And the response should include the performance id

  Scenario: Hold response includes a message
    When I POST to hold the seat
    Then the response message should be "Seat held for 15 minutes"

  Scenario: Holding a seat requires authentication
    When I POST to hold the seat without a token
    Then the response status should be 401

  Scenario: The same session can refresh its own hold
    Given the seat is already held by my session
    When I POST to hold the seat
    Then the response status should be 201
    And the seat availability status should be "held"
    And only one availability record should exist

  Scenario: Cannot hold a seat held by another session
    Given the seat is held by a different session
    When I POST to hold the seat
    Then the response status should be 409
    And the response error code should be "SEAT_HELD"
    And the hold should still belong to the other session

  Scenario: Can take over a hold that has expired
    Given the seat has an expired hold from another session
    When I POST to hold the seat
    Then the response status should be 201
    And the held_by_session_id should match my session jti

  Scenario: Cannot hold a sold seat
    Given the seat is sold
    When I POST to hold the seat
    Then the response status should be 422
    And the response error code should be "SEAT_SOLD"

  Scenario: Returns 404 for a non-existent performance
    When I POST to hold the seat for performance id 99999
    Then the response status should be 404
    And the response error should be "Performance not found"

  Scenario: Returns 404 for a non-existent seat
    When I POST to hold seat id 99999
    Then the response status should be 404
    And the response error should be "Seat not found"

  # ── DELETE hold ──────────────────────────────────────────────────────────────

  Scenario: Successfully releasing a hold
    Given the seat is already held by my session
    When I DELETE the hold on the seat
    Then the response status should be 200
    And the response message should be "Hold released successfully"
    And the seat availability status should be "available"
    And the held_by_session_id in the database should be nil
    And the held_until in the database should be nil

  Scenario: Releasing a hold requires authentication
    When I DELETE the hold on the seat without a token
    Then the response status should be 401

  Scenario: Releasing a seat that is already available
    When I DELETE the hold on the seat
    Then the response status should be 200
    And the response message should be "Seat is already available"

  Scenario: Cannot release a hold placed by a different session
    Given the seat is held by a different session
    When I DELETE the hold on the seat
    Then the response status should be 403
    And the response error code should be "NOT_YOUR_HOLD"
    And the hold should still belong to the other session

  Scenario: Cannot release a sold seat
    Given the seat is sold
    When I DELETE the hold on the seat
    Then the response status should be 422
    And the response error code should be "SEAT_SOLD"
