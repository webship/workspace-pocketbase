Feature: The back end answers, its accounts log in, and its records and API rules work
  As the owner of the back end
  I want the dashboard's login, the default accounts, a collection's records and the API rules to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the default ones (cmd-tools-pocketbase-cli.sh --add-users); a scenario logs in by a handle of the
  # users registry in cucumber.js, so no password is written here. It passes on an app built with --install
  # --add-users (the test data of the step pack).

  @critical
  Scenario: The dashboard answers with its login form
    Given I am not logged in
    When I go to the dashboard
    Then I should see the login form
    And I should not be logged in

  Scenario: The superuser logs in through the login form and out again
    Given I am not logged in
    When I log in with the "administrator" user
    Then I should be logged in as "administrator"
    When I log out
    Then I should not be logged in

  @js-off
  Scenario: An account of the app's users may not log in to the dashboard
    Given I am not logged in
    When I log in with the "member" user
    Then the login should be refused with "Invalid login credentials."

  Scenario: The posts and their search
    Given I am a logged in user with the "administrator" user
    When I open the collection "posts"
    Then the records list should show 6 records
    When I search the records for "status = 'draft'"
    Then the records list should show 2 records

  Scenario: A post made, then deleted
    Given I am a logged in user with the "administrator" user
    When I open the collection "posts"
    And I start a new record
    And I fill in the record field "title" with "Webship test site post"
    And I choose "draft" in the record field "status"
    And I save the record
    Then I should see the success message "Successfully created posts"
    When I open the record with "Webship test site post"
    And I delete the record
    And I confirm
    Then the records list should not show a record with "Webship test site post"

  Scenario: The API rules: a visitor reads the published posts, a member reads them all
    Then a visitor should see 4 records of "posts"
    And the "member" user should see 6 records of "posts"
