Feature: SeatAvailability model
  As a developer
  I want the SeatAvailability model to track seat status per performance
  So that seats can be held, sold, and released correctly

  Background:
    Given a venue exists
    And a show exists
    And a performance exists for that show and venue
    And a section exists for the venue
    And a seat exists in that section

  # ── valid states ──────────────────────────────────────────────────────────────

  Scenario: Creating an available seat availability record
    When I create a seat availability with status "available"
    Then the seat availability should be valid
    And the seat availability should be persisted

  Scenario: Creating a sold seat availability record
    When I create a seat availability with status "sold"
    Then the seat availability should be valid

  Scenario: Creating an unavailable seat availability record
    When I create a seat availability with status "unavailable"
    Then the seat availability should be valid

  # ── invalid states ────────────────────────────────────────────────────────────

  Scenario: Status must be from the allowed list
    When I create a seat availability with status "unknown"
    Then the seat availability should be invalid
    And the seat availability errors should include "Status"

  Scenario: Held status requires held_until
    When I create a held seat availability without a held_until
    Then the seat availability should be invalid
    And the seat availability errors should include "Held until can't be blank"

  Scenario: Held status requires held_by_session_id
    When I create a held seat availability without a held_by_session_id
    Then the seat availability should be invalid
    And the seat availability errors should include "Held by session can't be blank"

  Scenario: Cannot have two availability records for the same seat and performance
    Given a seat availability record already exists for this seat and performance
    When I create another seat availability for the same seat and performance
    Then the seat availability should be invalid
    And the seat availability errors should include "Seat already has"

  Scenario: Same seat can have records for different performances
    Given a seat availability record already exists for this seat and performance
    And a second performance exists
    When I create a seat availability for the same seat on the second performance
    Then the seat availability should be valid

  # ── predicate methods ─────────────────────────────────────────────────────────

  Scenario: available? returns true for an available seat
    Given an available seat availability exists
    Then the seat availability should be available

  Scenario: held? returns true for a held seat
    Given a held seat availability exists
    Then the seat availability should be held

  Scenario: sold? returns true for a sold seat
    Given a sold seat availability exists
    Then the seat availability should be sold

  Scenario: expired? returns true for an expired hold
    Given an expired held seat availability exists
    Then the seat availability should be expired

  Scenario: expired? returns false for an active hold
    Given a held seat availability exists
    Then the seat availability should not be expired

  Scenario: active_hold? returns true for a non-expired hold
    Given a held seat availability exists
    Then the seat availability should have an active hold

  Scenario: held_by? returns true when session jti matches
    Given a held seat availability exists with session jti "my-session-jti"
    Then the seat availability should be held by "my-session-jti"
    And the seat availability should not be held by "other-session-jti"

  # ── place_hold! ───────────────────────────────────────────────────────────────

  Scenario: Placing a hold on an available seat
    Given an available seat availability exists
    When I place a hold with session jti "session-abc"
    Then the seat availability status should be "held" - model
    And the held_by_session_id should be "session-abc"
    And the held_until should be approximately 15 minutes from now - model

  Scenario: Placing a hold with a custom duration
    Given an available seat availability exists
    When I place a hold with session jti "session-abc" for 30 minutes
    Then the held_until should be approximately 30 minutes from now - model

  # ── release_hold! ─────────────────────────────────────────────────────────────

  Scenario: Releasing a hold sets status back to available
    Given a held seat availability exists
    When I release the hold
    Then the seat availability status should be "available" - model
    And the held_until should be nil
    And the held_by_session_id should be nil

  # ── mark_sold! ───────────────────────────────────────────────────────────────

  Scenario: Marking a held seat as sold
    Given a held seat availability exists
    When I mark the seat as sold
    Then the seat availability status should be "sold" - model
    And the held_until should be nil
    And the held_by_session_id should be nil

  # ── scopes ────────────────────────────────────────────────────────────────────

  Scenario: available scope returns only available records
    Given an available seat availability exists
    And a held seat availability exists for a different seat
    And a sold seat availability exists for a different seat
    When I query the available scope
    Then I should get 1 seat availability back

  Scenario: expired_holds scope returns only expired held records
    Given an expired held seat availability exists
    And a held seat availability exists for a different seat
    When I query the expired_holds scope
    Then I should get 1 seat availability back

  Scenario: active_holds scope returns only non-expired held records
    Given a held seat availability exists
    And an expired held seat availability exists for a different seat
    When I query the active_holds scope
    Then I should get 1 seat availability back
