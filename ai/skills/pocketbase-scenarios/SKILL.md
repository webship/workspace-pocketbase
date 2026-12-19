---
name: pocketbase-scenarios
description: Write webship-js scenarios for a PocketBase app (the back end's dashboard and its API rules) in the Webship Workspace from phrases that exist — the PocketBase step pack's steps by area (the dashboard's login and who is logged in, the password reset mail, the menus, the collections and their records list with its search, sort and selection, the record panel with its fields, errors and deletion, the confirmations and messages, a collection's fields and API rules, the test mail, the logs, and what the API rules let a visitor or an account read and write), the handles of the users registry, the traps found on a real app, and three features that pass on an app built with the test data and the default accounts. Use when writing or fixing a scenario for a PocketBase app, choosing a step for a list, a panel or an API rule, or turning a manual check of the rules into a feature.
---

# pocketbase-scenarios

Scenarios for an app built with the PocketBase plugin (`bash cmd-pocketbase-project.sh <site> --install
--add-users`, the release binary with the test data of the step pack) in a container-based workspace (DDEV by
default), tested with webship-js and `@webship-js/pocketbase-steps` once `bash cmd-tools-testing.sh <site>` set the
project up. Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## The accounts

Log in by a handle of the users registry in `cucumber.js`: `administrator` (a superuser: the dashboard and
everything) and `member` (an account of the app's "users" collection: the API under the rules; the dashboard refuses
it). Never write a password; never create or delete an account in a suite.

## The session and the menus

```gherkin
Given I am a logged in user with the "administrator" user
Given I am not logged in
When I go to the dashboard
When I log in with the "administrator" user
When I log in as "administrator@example.com" with the password "not-the-password"
Then the login should be refused with "Invalid login credentials."
Then I should be logged in as "administrator"
Then I should not be logged in
Then I should see the login form
When I log out
When I ask for a password reset link for "administrator@example.com"
Then a mail "Reset your" should reach "administrator@example.com"
When I open "Logs" in the main menu
When I open "Mail settings" in the settings menu
Then the dashboard should show the "Logs" page
```

## The records list

```gherkin
When I open the collection "posts"
Then the sidebar should list the collection "categories"
Then the records list should show 6 records
Then the records list should show a record with "Getting started"
Then the record with "Getting started" should show "Guides" in the column "category"
Then the column "views" should read "85, 120, 300"
When I search the records for "status = 'draft'"
When I clear the search
When I sort the records by "title" in ascending order
When I select the record with "Webship test first"
When I delete the selected records
```

## The record panel

```gherkin
When I start a new record
When I open the record with "Getting started"
When I fill in the record field "title" with "Webship test draft"
When I choose "published" in the record field "status"
When I choose "News" in the record field "category"
When I switch on the record field "featured"
When I attach the file "webship-test-note.txt" to the record field "cover"
When I save the record
Then the record field "title" should show the error "Must be at least 3 character(s)."
Then the record field "status" should hold "published"
When I delete the record
Then the dashboard should ask "Do you really want to delete the selected record?"
When I confirm
When I cancel
Then I should see the success message "Successfully created posts"
Then the panel "Edit posts record" should be open
Then no panel should be open
When I close the panel
```

## The settings, the mail and the logs (read only)

```gherkin
When I open the settings of the collection "posts"
Then the collection should have the field "category" of the kind "relation"
Then the "Update" rule should be "superusers only"
When I send the test email "Password reset" to "tester@example.com"
Then the logs should list a request "GET /api/collections/posts/records"
```

## The API rules

```gherkin
Then a visitor should see 4 records of "posts"
Then the "member" user should see 6 records of "posts"
Then a visitor should not be able to read the record with "An unfinished guide" in "posts"
When the "member" user creates a record in "posts" through the API with:
  | title  | Webship test from the API |
  | status | draft                     |
Then the API should accept it
Then the API should refuse it with 403 "Only superusers can perform this action."
```

## Traps found on a real app

- The dashboard is for superusers only: an account of the app's users is refused with the same "Invalid login
  credentials." as a wrong password. Test such an account through the API steps.
- A field of the record panel is named as in the collection ("title", "status"), not by a label of its own.
- A select opens a list of its options, a relation opens a records picker: `I choose … in the record field …` does
  both. The rich text is an editor in a frame: `I fill in the record field "body" with …` types into it.
- "Save changes" is off until a field changes.
- A message shows for three seconds; the pack notes each one, so a later step still reads it.
- The site sends one password reset link per account every two minutes and answers the same in between.
- Every login from a new browser sends a "Login from a new location" mail.
- The list keeps its search and sort in the address.
- A scenario about a refusal of the login (400) carries `@js-off`: the browser logs it.

## Examples

- [`examples/session.feature`](examples/session.feature): a wrong password, an account of the app's users refused, logging in and out, the reset mail.
- [`examples/records.feature`](examples/records.feature): a search, the sort, a record made with every kind of field, changed, and deleted.
- [`examples/api-rules.feature`](examples/api-rules.feature): what a visitor and a member see and may send.

Copy them into `tests/features/` of a project of an app built with `--install --add-users` and run them:

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/session.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For PocketBase.** Start with `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never on the clock),
  `ch10-authentication-authorization.md` (logins, refusals and what each role may do) and
  `ch06-form-testing-recipes.md` (the fields, messages and buttons of a form).
