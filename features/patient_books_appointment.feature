# language: en
Feature: Patient books an appointment
  As a patient
  I want to book an appointment with a doctor
  So that I can receive medical care

  Background:
    Given the following specialties exist:
      | name          | description                    |
      | Cardiology    | Heart and cardiovascular care  |
      | Dermatology   | Skin care and treatment        |
    And the following doctors exist:
      | full_name      | email                  | specialty    | room_number |
      | Dr. John Smith | dr.smith@hospital.com  | Cardiology   | 101         |
      | Dr. Jane Doe   | dr.doe@hospital.com    | Dermatology  | 202         |

  Scenario: Patient successfully registers and books an appointment
    When I register as a new patient with:
      | full_name   | John Patient             |
      | email       | john.patient@example.com |
      | password    | SecurePass123!           |
      | phone       | 555-0123                 |
      | date_of_birth | 1990-05-15             |
    Then I should receive a JWT token
    And I should be logged in as a patient

    When I request the list of specialties
    Then I should see 2 specialties
    And I should see "Cardiology" in the specialties list
    And I should see "Dermatology" in the specialties list

    When I request available doctors for "Cardiology"
    Then I should see "Dr. John Smith" in the doctors list

    When I book an appointment with "Dr. John Smith" for tomorrow at 10:00 AM with notes "Regular checkup"
    Then the appointment should be created successfully
    And the appointment status should be "PENDING"
    And the appointment should be scheduled for tomorrow at 10:00 AM
    And the appointment notes should be "Regular checkup"

  Scenario: Patient views their own appointments
    Given I am registered and logged in as a patient
    And I have the following appointments:
      | doctor_name    | scheduled_at              | status    | notes           |
      | Dr. John Smith | 2 days from now at 10:00  | PENDING   | Checkup         |
      | Dr. Jane Doe   | 3 days from now at 14:00  | CONFIRMED | Follow-up visit |
    When I request my appointments
    Then I should see 2 appointments
    And I should see an appointment with "Dr. John Smith" at "2 days from now at 10:00"
    And I should see an appointment with "Dr. Jane Doe" at "3 days from now at 14:00"

  Scenario: Patient cancels their own appointment
    Given I am registered and logged in as a patient
    And I have a pending appointment with "Dr. John Smith" for tomorrow at 10:00 AM
    When I cancel the appointment
    Then the appointment status should be "CANCELLED"

  Scenario: Patient cannot book conflicting appointment
    Given I am registered and logged in as a patient
    And "Dr. John Smith" has a confirmed appointment tomorrow at 10:00 AM with another patient
    When I try to book an appointment with "Dr. John Smith" for tomorrow at 10:10 AM
    Then the appointment creation should fail
    And I should see an error message "doctor has a conflicting appointment"

  Scenario: Patient cannot access another patient's appointment
    Given I am registered and logged in as a patient
    And another patient has an appointment with "Dr. Jane Doe"
    When I try to view that appointment
    Then I should receive a forbidden response

  Scenario: Doctor can view their assigned appointments
    Given I am registered and logged in as a doctor "Dr. John Smith"
    And there are 3 appointments scheduled with me
    When I request my appointments
    Then I should see 3 appointments
    And all appointments should be assigned to me

  Scenario: Doctor confirms a pending appointment
    Given I am registered and logged in as a doctor "Dr. John Smith"
    And there is a pending appointment with me for tomorrow at 10:00 AM
    When I confirm the appointment
    Then the appointment status should be "CONFIRMED"

  Scenario: Admin views all appointments
    Given I am registered and logged in as an admin
    And there are 10 total appointments in the system
    When I request all appointments
    Then I should see 10 appointments

  Scenario: Admin generates daily summary report
    Given I am registered and logged in as an admin
    And there are appointments scheduled for tomorrow:
      | doctor_name    | status    |
      | Dr. John Smith | CONFIRMED |
      | Dr. John Smith | CONFIRMED |
      | Dr. Jane Doe   | PENDING   |
      | Dr. Jane Doe   | CANCELLED |
    When I request the daily summary for tomorrow
    Then I should see 4 total appointments
    And I should see 2 confirmed appointments
    And I should see 1 pending appointment
    And I should see 1 cancelled appointment
    And I should see breakdown by specialty
    And I should see breakdown by doctor
