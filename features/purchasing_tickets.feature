Feature: Performance model
  As a customer
  I want to be able to purchase tickets for a show
  So that I have the tickets to attend the show

Background:
  Given tickets are on sale

Scenario: Purchasing tickets as a guest
  Given I am not a registered customer
  When I view the performances
  Then I should see all performances
  When I get details of a single performance
  Then I should see the details of the performance
  And I should see the details of the show
  And I should see the details of the venue
  When I view the the seats for the performance
  Then I should see the details of seats
  And I should see the type of the seats
  And I should see the purchase price of the seat
  When I select seats for the performance
  Then the service holds the seats for the customer
  When I entry my details to purchase the seats
  Then the service captures the customer details
  And the service creates a booking
  When I complete the payment entry
  Then the service captures the payment method
  And the service captures the provider's reference token
  When I agreed to the terms & conditions and confirm the booking
  Then the service takes payment
  And the service completes the booking
  And the service sends an email to confirm the 
  And I should see the details of the booking 

Scenario: Purchasing tickets as a registered customer
  Given I am a registered customer
  And I am logged in
  And I have selected my seats
  When I purchase my seats
  Then I do not entry my details to purchase the seats

Scenario: Purchasing tickets and registering the customer
  Given I am not a registered customer
  And I have selected my seats
  When I purchase my seats and register as a customer
  Then the service has registered the customer

Scenario: Purchasing tickets as a guest but using a registered email address
  Given I am not a registered customer
  And I have selected my seats
  When I attempt to use a registered email address
  Then I need to login to purchase the seats

Scenario: Price of tickets change while puchasing tickets 
  Given I am not a registered customer
  And I have selected my seats
  And the price of the seats selected have changed
  When I purchase my seats
  Then I paid the price of the seats when I selected my seats

Scenario: Payment fails during the purchase of the tickets 
  Given I am not a registered customer
  And I have selected my seats
  When I purchase my seats but the payment fails
  Then I paid the price of the seats when I selected my seats

Scenario Outline: Attempting to hold a ticket that is: <status>
  Given the seat has a <status> on it already
  When an attempt to hold the seat happens
  Then the attempt to hold the seat <result>

Examples:
 | status  | result         |
 | held    | fails          |
 | sold    | fails          |
 | blocked | fails          |
 | free    | is successful  |

Scenario: Handling the holding of the same ticket at the same time by 2 customers
  Given two customers are trying to hold the same seat
  When the customers attempt to hold the seat at the same time
  Then one customer gets the hold while the other customer doesn't

Scenario: Purchasing tickets when the holds have expired but no new holds on the tickets have happen
  Given I am not a registered customer
  And I have selected my seats
  And the holds on the seats have expired
  When I purchase my seats
  Then the seats have been successfully purchased

Scenario: Purchasing tickets when the holds have expired but new holds on the tickets have happen
  Given I am not a registered customer
  And I have selected my seats
  And the holds on the seats have expired
  And new holds on the seats have happen
  When I purchase my seats
  Then the seats have not been purchased
  And the service returns a list of seats with the status and price of each seat
