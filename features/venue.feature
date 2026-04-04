Feature: Venue model
  As a developer
  I want the Venue model to enforce its rules
  So that bad data cannot enter the system

  Scenario: Creating a valid venue
    When I create a venue with name "The Grand Theatre" address "1 Theatre St" and capacity 500
    Then the venue should be valid
    And the venue should be persisted

  Scenario: Venue requires a name
    When I create a venue with no name
    Then the venue should be invalid
    And the venue errors should include "Name can't be blank"

  Scenario: Venue requires a positive capacity
    When I create a venue with capacity -1
    Then the venue should be invalid

  Scenario: Venue has many sections
    Given a venue exists
    When I add 3 sections to the venue
    Then the venue should have 3 sections

  Scenario: Destroying a venue destroys its sections
    Given a venue exists with 2 sections
    When I destroy the venue
    Then there should be 0 sections in the database
