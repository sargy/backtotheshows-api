Feature: Get seats for a performance
  As a visitor
  I want to browse available seats for a performance
  So that I can choose where to sit before logging in

  Background:
    Given a venue called "The Grand Theatre" exists
    And a show called "Back to the Shows" exists
    And a scheduled performance exists for that show and venue

  Scenario: Getting seats for a performance with no seats
    When I request the seats for the performance
    Then the response status should be 200
    And the response should be an empty list

  Scenario: Getting all seats returns the correct count
    Given the performance has 5 stalls seats and 3 circle seats
    When I request the seats for the performance
    Then the response status should be 200
    And the response should contain 8 seats

  Scenario: Seat response includes section information
    Given the performance has seats in the "Stalls" section of type "Seated"
    When I request the seats for the performance
    Then each seat should include a section name of "Stalls"
    And each seat should include a section type of "Seated"

  Scenario: Seat response includes pricing information
    Given the performance has seats priced at 45.00 GBP in the "Premium" band
    When I request the seats for the performance
    Then each seat should include a price band of "Premium"
    And each seat should include a price of 45.0
    And each seat should include a currency of "GBP"

  Scenario: Seats are ordered by section then row then seat number
    Given the performance has seats in stalls and circle sections
    When I request the seats for the performance
    Then stalls seats should appear before circle seats

  Scenario: Accessible seats are flagged correctly
    Given the performance has an accessible seat in row "A" seat 1
    When I request the seats for the performance
    Then the seat with seat number 1 should be marked as accessible

  Scenario: Restricted view seats are flagged correctly
    Given the performance has a restricted view seat
    When I request the seats for the performance
    Then one seat should be marked as having a restricted view

  Scenario: Response does not include timestamps
    Given the performance has seats
    When I request the seats for the performance
    Then the response should not include "created_at"
    And the response should not include "updated_at"

  Scenario: Requesting seats for a non-existent performance
    When I request the seats for performance id 99999
    Then the response status should be 404
    And the response error should be "Performance not found"
