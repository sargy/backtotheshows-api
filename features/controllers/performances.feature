Feature: Performances API
  I want to browse performances
  So that I can find shows to book

  Background:
    Given a venue called "The Grand Theatre" exists
    And a show called "Back to the Shows" exists

  Scenario: Getting all performances when none exist
    When I request all performances
    Then the response status should be 200
    And the response should be an empty list

  Scenario: Getting all performances returns summary data
    Given a scheduled performance exists for that show and venue
    When I request all performances
    Then the response status should be 200
    And the response should contain 1 performance
    And the performance should include the show title "Back to the Shows"
    And the performance should include the venue name "The Grand Theatre"
    And the performance should include the status "scheduled"

  Scenario: Index response does not include timestamps
    Given a scheduled performance exists for that show and venue
    When I request all performances
    Then the performance should not include "created_at"
    And the performance should not include "updated_at"

  Scenario: Index response does not include show description
    Given a scheduled performance exists for that show and venue
    When I request all performances
    Then the show in the response should not include "description"

  Scenario: Index response does not include venue capacity
    Given a scheduled performance exists for that show and venue
    When I request all performances
    Then the venue in the response should not include "capacity"

  Scenario: Performances are returned ordered by date
    Given a performance on "2026-06-11" exists for that show and venue
    And a performance on "2026-06-10" exists for that show and venue
    When I request all performances
    Then the performances should be ordered by date ascending

  Scenario: Getting a single performance returns full detail
    Given a scheduled performance exists for that show and venue
    When I request that performance by id
    Then the response status should be 200
    And the response should include the show title "Back to the Shows"
    And the response should include the show description
    And the response should include the venue capacity

  Scenario: Single performance response does not include timestamps
    Given a scheduled performance exists for that show and venue
    When I request that performance by id
    Then the response should not include "created_at"
    And the response should not include "updated_at"

  Scenario: Requesting a performance that does not exist
    When I request performance with id 99999
    Then the response status should be 404
    And the response error should be "Performance not found"