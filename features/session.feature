Feature: Session model
  As a developer
  I want sessions to be stored with a UUID jti as the primary key
  So that tokens can be tracked and invalidated

  Background:
    Given no sessions exist

  Scenario: Creating a valid session
    When I create a session with an expires_at 30 minutes from now
    Then the session should be valid
    And the session should be persisted
    And the session jti should be a valid UUID

  Scenario: Session auto-generates a jti
    When I create a session without providing a jti
    Then the session should be persisted
    And the session jti should be a valid UUID

  Scenario: Session data defaults to empty
    When I create a session without providing data
    Then the session data should be an empty hash

  Scenario: Session stores arbitrary json data
    When I create a session with data containing user_id 42
    Then the session data should contain user_id 42

  Scenario: Session requires an expires_at
    When I create a session with no expires_at
    Then the session should be invalid
    And the session errors should include "Expires at can't be blank"

  Scenario: Two sessions cannot share the same jti
    Given a session exists with jti "abc-123"
    When I create another session with jti "abc-123"
    Then the session should be invalid
    And the session errors should include "Jti has already been taken"

  Scenario: Detecting an expired session
    When I create a session that expired 1 hour ago
    Then the session should be expired

  Scenario: Detecting an active session
    When I create a session that expires 30 minutes from now
    Then the session should be active

  Scenario: Touching last seen updates the timestamp
    Given a session exists with last_seen_at 20 minutes ago
    When I touch the session last seen
    Then the session last_seen_at should be within the last 5 seconds

  Scenario: Active scope returns only non-expired sessions
    Given 2 active sessions exist
    And 1 expired session exists
    When I query the active sessions
    Then I should get 2 sessions back

  Scenario: Expired scope returns only expired sessions
    Given 2 active sessions exist
    And 1 expired session exists
    When I query the expired sessions
    Then I should get 1 session back