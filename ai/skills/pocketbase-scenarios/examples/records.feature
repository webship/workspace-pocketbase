@records
Feature: The records of a collection
  As a superuser of the back end
  I want to find, add, change and remove the records of a collection
  So that the app's data is what it must be

  Background:
    Given I am a logged in user with the "administrator" user

  Scenario: Search and sort the records
    When I open the collection "posts"
    And I search the records for "status = 'draft'"
    Then the records list should show 2 records
    When I sort the records by "title" in ascending order
    Then the column "title" should read "An unfinished guide, Plans for the next release"
    When I sort the records by "title" in descending order
    Then the column "title" should read "Plans for the next release, An unfinished guide"
    When I clear the search
    And I search the records for "views > 50"
    And I sort the records by "views" in ascending order
    Then the column "views" should read "85, 120, 300"

  Scenario: A new record with every kind of field
    When I open the collection "posts"
    And I start a new record
    Then the panel "Create posts record" should be open
    When I fill in the record field "title" with "Webship test every field"
    And I choose "published" in the record field "status"
    And I choose "News" in the record field "category"
    And I fill in the record field "body" with "A body of the test."
    And I fill in the record field "views" with "12"
    And I switch on the record field "featured"
    And I attach the file "webship-test-note.txt" to the record field "cover"
    And I save the record
    Then I should see the success message "Successfully created posts"
    And no panel should be open
    And the records list should show 7 records
    And the record with "Webship test every field" should show "News" in the column "category"
    And the record with "Webship test every field" should show "12" in the column "views"
    And the record with "Webship test every field" should show "True" in the column "featured"

  Scenario: A record is changed and deleted from its panel
    When I open the collection "posts"
    And I start a new record
    And I fill in the record field "title" with "Webship test to change"
    And I choose "draft" in the record field "status"
    And I save the record
    And I open the record with "Webship test to change"
    And I fill in the record field "title" with "Webship test changed"
    And I choose "Releases" in the record field "category"
    And I save the record
    Then I should see the success message "Successfully updated posts"
    And the record with "Webship test changed" should show "Releases" in the column "category"
    When I open the record with "Webship test changed"
    And I delete the record
    Then the dashboard should ask "Do you really want to delete the selected record?"
    When I confirm
    Then I should see the success message "Successfully deleted"
    And the records list should not show a record with "Webship test changed"
    And the records list should show 6 records
