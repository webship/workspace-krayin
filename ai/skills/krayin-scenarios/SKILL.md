---
name: krayin-scenarios
description: Write webship-js scenarios for a sales CRM site of Krayin CRM in the Webship Workspace from phrases that exist — the CRM step pack's steps by area (the sign-in form and its refusal, roles and the main menu, lists and record forms with their errors and notices, leads on the pipeline board with their stages, won and lost, persons, organizations, products and quotes, activities, mail and the mail catcher, the settings with pipelines, roles, groups, attributes and web forms), the handles of the users registry, the traps found on a real site, and three features that pass on a site built with the test data and the default accounts. Use when writing or fixing a scenario for a CRM site, choosing a step for a screen or a lead's journey, or turning a manual check of a role or a stage into a feature.
---

# krayin-scenarios

Scenarios for a sales CRM site built with the Krayin CRM plugin (`bash cmd-krayin-project.sh <site> --install
--add-users`, the release with the test data of the step pack) in a container-based workspace (DDEV by default),
tested with webship-js and `@webship-js/krayin-steps` once `bash cmd-tools-testing.sh <site>` set the project up.
Every phrase below exists in the pack or in webship-js; a scenario names no platform.

## The accounts

Sign in by a handle of the users registry in `cucumber.js`: `administrator` (Administrator), `manager` (Sales
Manager) and `sales` (Sales). Never write a password; never create or delete an account in a suite.

## The session and access

```gherkin
Given I am a logged in user with the "manager" user
When I log in as "sales" with the sign-in form
When I sign in with the email "sales@example.com" and the password "Not-the-password-1"
Then the sign-in should be refused with "The credentials do not match our records."
Then I should be signed in as "sales"
Then I should not be signed in
Then I should see the sign-in form
When I sign out
When I open the "Roles" screen
Then I should be refused access to the page
Then the main menu should offer "Leads"
Then the main menu should not offer "Settings"
```

## Lists and forms

```gherkin
When I open the "Persons" screen
Then the list should show 3 rows
Then the row "Omar Vale" should show "Cedar Works"
When I search the list for "Lina"
Then the list should show the row "Lina Hart"
Then the list should not show the row "Omar Vale"
Given the "Persons" list has no row "Webship test person"
When I open the "New person" screen
And I fill in the record form with:
  | Name   | Webship test person            |
  | Emails | webship.person@example.com     |
And I save the form with "Save Person"
Then I should see the notice "Person created successfully."
Then the "Emails" field should show the error "The Emails field is required"
When I edit the row "Webship test person"
When I delete the row "Webship test person"
```

## Leads and the board

```gherkin
When I open the "Leads" screen
Then the board should show the pipeline "Default Pipeline"
Then the "Follow Up" stage should hold the lead "Cedar annual support"
Then the "Won" stage should hold 0 leads
When I search the board for "Cedar"
When I create the lead "Webship test lead" for the person "Lina Hart" with:
  | Estimated Lead Value | 1200      |
  | Sales Owner          | Sam Sales |
When I move the lead "Webship test lead" to the "Follow Up" stage
When I move the lead "Webship test lead" to the "Lost" stage with the reason "Went with another offer"
When I open the lead "Webship test lead"
Then the lead should be in the "Lost" stage
When I change the stage of the lead to "Prospect"
Then the lead should show "Sales Owner" as "Sam Sales"
```

## Activities, mail and quotes

```gherkin
When I add the note "Webship test note"
When I schedule the "Meeting" activity "Webship test meeting" from "2027-01-05 10:00" to "2027-01-05 10:30" with "Ada Admin"
Then the "Meetings" activities should list "Webship test meeting"
When I mark the activity "Webship test meeting" as done
Then the activity "Webship test meeting" should be done
When I delete the activity "Webship test meeting"
When I send the mail "Webship test mail" with the text "A made-up message."
Then a mail "Webship test mail" should reach "lina.hart@example.com"
When I remove the mails of this scenario from the mail catcher
When I create the quote "Webship test quote" for the person "Lina Hart" with 3 of the product "Starter Plan"
```

## Settings

```gherkin
When I open the "New pipeline" screen
When I add the stage "Qualified" with the probability "30" to the pipeline form
Then the pipeline form should list the stages "New, Qualified, Won, Lost"
When I open the "New role" screen
When I tick the permission "Leads > View" of the role form
Then the permission "Leads > Delete" of the role form should not be ticked
When I open the public page of the web form "Webship test form"
When I send the web form with "Submit"
Then the web form should answer "Thank you."
```

## Traps found on a real site

- The lists load their rows after the page, and a search asks the site again: the list steps wait for them.
- The board is dragged, not clicked. A card dropped on a column is kept by a request of its own; a won or lost stage
  asks for details in a dialog first. The value typed there is not kept: the lead keeps its estimated value.
- A meeting with no participant is refused once any other activity is scheduled ("Participants have another meeting
  at this time."): give it a participant.
- A delete is confirmed with "Agree"; the notice is a toast at the foot of the page.
- The sales role deletes nothing and has no quotes and no settings: remove what a scenario made as the administrator.
- Mail rows have no icons: select the row and apply "Moved To Trash", then delete it from the "Mail trash" screen.
- Name what a scenario makes "Webship test …" and start with `the "…" list has no row "…"`: a stopped run otherwise
  leaves a record that changes the counts (`cmd-tools-krayin-artisan.sh <site> --tidy` removes those).

## Examples

Three features that pass on a site built with `--install --add-users`: `examples/session.feature`,
`examples/leads.feature` and `examples/contacts.feature`.

Copy them into `tests/features/` of the project and run them:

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
- **For a CRM.** Start with `ch10-authentication-authorization.md` (sign-ins, refusals and what each role may do),
  `ch06-form-testing-recipes.md` (the fields, errors and buttons of a form) and `ch07-waiting-dynamic-content.md`
  (waiting on the site's own signals, never on the clock).
