# Back To The Shows API

Welcome, this is an API ticketing application.

# The Brief

The follwing brief was provided

## The Situation

We're building the backend for a small event ticketing platform — think a local version of Eventbrite. Your job is to build the API that powers it.

Here's what our product manager sent over in Slack:

Hey! So we need the basics for the ticketing flow. People should be able to browse what events are coming up, see what ticket options are available (like GA vs VIP — each event can have several), and buy tickets. We need to track who bought what so they can look up their order later.

Couple things that bit us on the last project: we had a nightmare where two people bought the "last ticket" at the same time and we had to deal with angry emails. Please make sure that can't happen. Also, last time a promoter raised prices mid-sale and customers who were mid-checkout got charged the new price — that was a mess too. Let's avoid that.

Oh, and no need to worry about logins or payments — we'll bolt those on later. Just use customer email to identify people for now.

Don't overthink the event creation side — just seed some sample data so we can test the buying flow. The buying experience is what matters here.

## What to Build

A JSON API in Rails (7+) backed by PostgreSQL. Beyond that, the design is up to you — how you model the data, structure your code, and name your endpoints are all part of what we're evaluating.

We expect:

A working ticket purchasing flow as the core deliverable

Tests that give us confidence the tricky parts actually work (you decide what "tricky" means)

A seed file so we can boot it up and start poking around immediately

A README that covers setup and, more importantly, explains the interesting decisions you made — especially around the concurrency problem. What's your strategy? What are the trade-offs? What breaks if you remove it?

# The Implementation

## Assumptions

The following assumptions were assume during the development of the API:

* The API would serve as a REST API for a React based webpage
* When purchasing the tickets, no extra charges will be added. Like service fees
* Capturing payment information is done on the client side and token referencing this is passed to the API
* The API calls for returning all shows, venues & performances will return all of them, no filtering is implement
* The purchase journey flow is the main core deliverable
* No background jobs are implement
* A JWT token is used to track the customer during the purchasing journey
* The JWT token will expiry after 30 minutes
* Seats are held for 15 minutes but the hold time is extend during the booking process to ensure the holds don't expiry
* The purchase flow allows for guests or registered customer, only the guest purchase flow is fully tested

## Hightlighted Test Files

`features/step_definitions/purchasing_tickets_steps.rb` - This tests the purchasing flow of the API

`spec/requests/api/v1/seat_holds_concurrent_spec.rb` - This tests the handling of two customers attempting to hold the same seat at the same time

`spec/requests/api/v1/price_integrity_spec.rb` - This tests that if a ticket price changes during the purchasing of a ticket, the customer pays the amount at the start of the booking process

## Setup

### Prerequisites

* Ruby 3.4.9 (Managed under `rbenv`)
* Postgres running locally on localhost:5432

### Environment Variables

Set the following to allow rails access to the local database. The user needs the ability to manage databases

```
BACKTOTHESHOWS_API_DATABASE_USERNAME=postgres
export BACKTOTHESHOWS_API_DATABASE_USERNAME
BACKTOTHESHOWS_API_DATABASE_PASSWORD=password
export BACKTOTHESHOWS_API_DATABASE_PASSWORD
```

### Installation

```
git clone https://github.com/sargy/backtotheshows-api.git
cd back_to_the_shows

rbenv shell 3.4.9

bundle install

# Development
rails db:create
rails db:migrate
rails db:seed

# Test
rails db:create RAILS_ENV=test
rails db:migrate RAILS_ENV=test
rails db:seed RAILS_ENV=test
```

### Running the Test Suite

```bash
# RSpec
bundle exec rspec

# Cucumber
bundle exec cucumber

# Both with coverage
bundle exec rspec && bundle exec cucumber
```

Coverage reports are written separately to `coverage/rspec/` and `coverage/cucumber/` to avoid one suite overwriting the other.

## API Overview

```
POST   /api/v1/auth/guest                              Register as a guest customer, returns the JWT token
POST   /api/v1/customers                               Captures the cutomer information as a guest and also for the customer to register

GET    /api/v1/performances                            List all performances
GET    /api/v1/performances/:id                        Get a single performance with full detail
GET    /api/v1/performances/:id/seats                  Browse seat availability (public, no auth)

POST   /api/v1/performances/:id/seats/:id/hold         Place a 15-minute hold on a seat
DELETE /api/v1/performances/:id/seats/:id/hold         Release a hold

POST   /api/v1/bookings                                Create a booking from held seats
POST   /api/v1/bookings/:id/payment                    Submit card details to Stripe
POST   /api/v1/bookings/:id/confirm                    Accept T&Cs, capture payment, issue tickets
GET    /api/v1/bookings/:id                            Retrieve confirmed booking and tickets
```


## Data Model Summary

```
venues ──< sections ──< seats ──< seat_price_bands >── price_bands
                                         │
                                  seat_availabilities
                                         │
shows ──< performances ──────────────────┘
              │
              └──< bookings >── customers
                      │
                      ├──< booking_seats
                      └──< payments

sessions >── customers
```

# Design Decisions

## Concurrency Issue

This is addressed when the customer creates a hold on the seat. At this point the code uses an ActiveRecord Transaction to carry out the logic and places a lock on the seat, using `SELECT FOR UPDATE` on the database to lock the row from being changed by another customer. Using the ActiveRecord implementation means it is a well know way of protecting against this happening. Using know ways means more people know how to use it and makes the maintainance of the code easier.

Also during the booking process the expiry time for the hold is increase to protect against the hold expiring during this process and causing problems, this is a simply way of avoiding problems.

If the locking wasn't being used different customers may up thinking they have held seats when they have not. Or during the hold process the database throws up constraint exceptions

## Ticket Price Changes

To protect against price changes during the booking process, the Booking Seat model has the attribute price_paid, where this is set when the booking is initially created. This is then used during the rest of the booking process. Any changes to price to the seat is ignored.

# Future Work

* Adding extra security to the API
* Ensuring that the API can run as a container
* Setting up a CI/CD pipeline
* Implementing and Testing:
  * Handling expired seat hold, before, during the purchasing the journey
  * Adding filtering when getting collections of Venues, Shows and Performances
  * Adding selfcare for Promoters, Venue Owners and Customers 
