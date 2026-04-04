Feature: Performance model
  As a developer
  I want the Performance model to link shows and venues
  So that a show can be scheduled at a venue on a specific date

  Scenario: Creating a valid performance
    Given a show exists
    And a venue exists
    When I create a performance for that show at that venue
    Then the performance should be valid
    And the performance should be persisted

  Scenario: Performance requires a status from the allowed list
    Given a show exists
    And a venue exists
    When I create a performance with status "unknown"
    Then the performance should be invalid
    And the performance errors should include "Status is not included in the list"

  Scenario: Doors open must be before the performance
    Given a show exists
    And a venue exists
    When I create a performance where doors open after it starts
    Then the performance should be invalid
    And the performance errors should include "Doors open datetime must be before the performance start time"

  Scenario: Performance links to price bands
    Given a persisted performance exists
    When I add 2 price bands to the performance
    Then the performance should have 2 price bands

  Scenario: Performance links to seats through seat price bands
    Given a persisted performance exists
    And a section with 3 seats exists for that performance's venue
    When I assign all seats to the performance via a price band
    Then the performance should have 3 seats
