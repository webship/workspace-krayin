Feature: The CRM answers, its accounts sign in, and each role reaches its screens
  As the owner of the CRM site
  I want the sign-in, the pipeline board and each default account in its role to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-krayin-artisan.sh --add-users); a scenario signs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on a site built with --install
  # --add-users (the test data of the step pack: the made-up persons, organizations, products and leads).

  @critical
  Scenario: A visitor is sent to the sign-in form
    Given I am an anonymous user
    When I open the "Leads" screen
    Then I should see the sign-in form

  Scenario: An account signs in through the form and out again
    When I log in as "sales" with the sign-in form
    Then I should be signed in as "sales"
    When I sign out
    Then I should not be signed in

  @js-off
  Scenario: A wrong password is refused
    When I sign in with the email "sales@example.com" and the password "Not-the-password-1"
    Then the sign-in should be refused with "The credentials do not match our records."

  Scenario: The board shows the made-up leads in their stages
    Given I am a logged in user with the "administrator" user
    When I open the "Leads" screen
    Then the board should show the pipeline "Default Pipeline"
    And the "New" stage should hold the lead "Bluefield website refresh"
    And the "Follow Up" stage should hold the lead "Cedar annual support"

  Scenario Outline: Each default account signs in and reaches the leads
    Given I am a logged in user with the "<account>" user
    Then I should be signed in as "<account>"
    And the main menu should offer "Leads"

    Examples:
      | account       |
      | administrator |
      | manager       |
      | sales         |

  Scenario: Only the administrator gets the settings
    Given I am a logged in user with the "administrator" user
    When I open the "Dashboard" screen
    Then the main menu should offer "Settings"
    Given I am a logged in user with the "manager" user
    When I open the "Dashboard" screen
    Then the main menu should not offer "Settings"

  @js-off
  Scenario: The sales role may not open the settings
    Given I am a logged in user with the "sales" user
    When I open the "Roles" screen
    Then I should be refused access to the page
