Feature: SeatPriceBand model
  As a developer
  I want each seat to have exactly one price band per performance
  So that tickets are priced consistently

  Scenario: Assigning a price band to a seat for a performance
    Given a seat exists
    And a performance exists for that seat's venue
    And a price band exists for that performance
    When I assign the price band to the seat for that performance
    Then the seat price band should be valid
    And the seat price band should be persisted

  Scenario: Cannot assign two price bands to the same seat for the same performance
    Given a seat price band already exists
    When I try to create another seat price band for the same seat and performance
    Then the seat price band should be invalid
    And the seat price band errors should include "Already has a price band assigned for this performance"

  Scenario: Same seat can have different price bands for different performances
    Given a seat exists
    And two performances exist for that seat's venue
    When I assign a price band to the seat for each performance
    Then both seat price bands should be valid
