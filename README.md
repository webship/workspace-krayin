# @webship.co/workspace-krayin

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-krayin) · [GitHub](https://github.com/webship/workspace-krayin) · [Issues](https://github.com/webship/workspace-krayin/issues) · [Releases](https://github.com/webship/workspace-krayin/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

Krayin CRM for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
sales CRM site, in containers (the release from the package registry installed with the CRM's own installer, and the
test data of the step pack: made-up organizations, persons, products and leads, a role and a group), a tool that runs
Artisan in the site's container, the default accounts in their roles, the
[CRM step pack](https://github.com/webship/krayin-steps) wired into the workspace's testing setup, and its AI items (two
agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a CRM site is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its sites with a file of its own
(`.ddev/config.krayin.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its site the way the
workspace's other PHP plugins do: the system's code in the web container.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-krayin --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate krayin --with-needs                        # plugins.krayin in settings.yml
bash core/scripts/plugins.sh --install krayin                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure krayin                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require krayin --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove krayin` then takes the package out of the
dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-krayin-project.sh`, `cmd-tools-krayin-artisan.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `krayin-site-builder`, `krayin-tester` | `ai-agents/` |
| The skill `krayin-scenarios` | `ai-skills/` |
| The command `/krayin-test` | `ai-commands/` |
| The prompts `krayin-build-and-test`, `krayin-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate krayin --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install krayin
```

It does not need the Laravel plugin. When that plugin is installed too, its testing hook passes over a CRM site (the
CRM is tested with its own step pack) and still takes every plain Laravel app.

Everything the builder runs for a site runs in containers, through the container tool the workspace already needs:
Composer (which fetches the release), PHP, npm (which fetches the test data tool from the step pack's package) and the
database are the containers'. The plugin asks for no command of its own on the machine. Its sites run on DDEV, the
workspace's default runtime; the builder does not offer the other runtimes of the workspace yet.

A site is light: a web and a database container, each capped at 1 GB, about 700 MB of memory in use, on the images the
workspace's PHP projects share; the installed site is about 500 MB.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-krayin-project.sh` | The builder, in the Build list as **Krayin CRM (a sales CRM, with the test data)**, installed into every sites folder |
| `commands/cmd-tools-krayin-artisan.sh` | Artisan and the run of a site: what the site is, an Artisan command, its log, what it holds, a tidy-up, the default accounts |
| `scripts/functions/fun-krayin.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_krayin_users`, `add_krayin_users`, `cancel_krayin_users`, `testing_configure_krayin`) |
| `scripts/args/arg-krayin.sh`, `arg-krayin-artisan.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a site gets when testing is set up |
| `ai/agents/krayin-site-builder.md` | The agent that builds and maintains sites with these commands |
| `ai/agents/krayin-tester.md` | The agent that writes and runs scenarios with the CRM step pack |
| `ai/skills/krayin-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real site, three example features |
| `ai/commands/krayin-test.md` | The slash command `/krayin-test <site>`: set up, match every step, run, report |
| `ai/prompts/krayin-build-and-test.md`, `krayin-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about Krayin CRM here |
| `features/krayin.feature` | Scenarios for the dashboard's own browser suite |

The test data tool itself (`site/tools/webship-test-setup.php` of `@webship-js/krayin-steps`) is not copied here: the
builder takes it from the step pack's package at the release line it pins (`^2.0.0`), so the site the workspace builds
is the one the pack's CI proves. `KRAYIN_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there
instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

The CRM is a Laravel application. The plugin keeps the shape of the reference and changes only this:

| | WordPress (the reference) | Krayin CRM |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=laravel --docroot=public`, PHP 8.3, MariaDB, nginx |
| Recognised by | The DDEV project type | The file `.ddev/config.krayin.yaml` (the type laravel is not the system's own): the release, whether the test data is in, and the plugin's claim on the project |
| Getting the code | `wp core download` | `composer create-project krayin/laravel-crm:<release>` in the web container |
| Install | `wp core install` | `--install`: the name, address, time zone and mail in `.env`, the CRM's own installer (`php artisan krayin-crm:install`, without its default account), production mode, then the test data of the step pack (roles, group, accounts, organizations, persons, products, leads) |
| Accounts | WP-CLI | The step pack's test data tool (`php webship-test-setup.php users`) in the web container, the password in a file only its owner reads (never on a command line) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`krayin`) |

No public domain and no account anywhere: the site answers at `https://<name>.ddev.site` through the container tool's
router, and its mail goes to the project's mail catcher. Krayin CRM is under the MIT licence.

## Users and roles

The accounts the plugin makes, the ones a scenario signs in as.

| User | Role | What they can do |
| --- | --- | --- |
| `administrator` | Administrator | Everything, sees every record |
| `manager` | Sales Manager | Everything but the settings, sees the records of the group "Sales Team" |
| `sales` | Sales | Leads, contacts, activities and mail; no deletes, no quotes, no settings; sees their own records |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a site

```bash
cd ~/workspace/dev
bash cmd-krayin-project.sh krayinsite --install --add-users                              # the release 2.2.8
bash cmd-krayin-project.sh krayinsite --krayin-version 2.2.8 --install --add-users       # a release of the registry
bash cmd-krayin-project.sh krayinbare                                                    # the release as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The CRM's own installer, production mode, and the test data of the step pack: the roles Sales Manager and Sales, the group Sales Team, the organizations Bluefield Trading and Cedar Works, the persons Lina Hart, Omar Vale and Maya Stone, three products, three leads on the default pipeline and a call. Without it the release as it comes, its web installer waiting |
| `--add-users` | With `--install`: the accounts manager and sales enabled in their roles (without it only administrator signs in) |
| `--krayin-version <2.X.Y>` | The release from the package registry, `2.2.8` (the one the step pack is proven on) by default |
| `--launch` | Open the sign-in page when the site is ready |

The site answers at `https://krayinsite.ddev.site`, its admin at `/admin`. A project of the same name is deleted first,
with its database. A build takes about five minutes (Composer, then the installer).

### Work on a site

```bash
bash cmd-tools-krayin-artisan.sh krayinsite                                  # release, address, accounts
bash cmd-tools-krayin-artisan.sh krayinsite --run "about"                    # an Artisan command in the web container
bash cmd-tools-krayin-artisan.sh krayinsite --run "route:list --path=admin/leads"
bash cmd-tools-krayin-artisan.sh krayinsite --logs                           # the end of the site's own log
bash cmd-tools-krayin-artisan.sh krayinsite --counts                         # the accounts, persons, leads, activities … it holds
bash cmd-tools-krayin-artisan.sh krayinsite --tidy                           # remove what a stopped test run left ("Webship test …")
bash cmd-tools-krayin-artisan.sh krayinsite --add-users                      # the default accounts again
bash cmd-tools-krayin-artisan.sh krayinsite --cancel-users                   # disable manager and sales (administrator stays)
```

### The default accounts

| Account | Address | Role | Handle in the tests |
| --- | --- | --- | --- |
| `administrator` | `administrator@example.com` | Administrator | `administrator` |
| `manager` | `manager@example.com` | Sales Manager | `manager` |
| `sales` | `sales@example.com` | Sales | `sales` |

Each account has the password of the workspace's other default lists and signs in with its e-mail address. They are
written by the step pack's test data tool, run in the web container; the password goes in a file only its owner reads,
which is deleted right after (never on a command line). **Cancel** disables manager and sales (the site keeps their
records, and administrator, the site's first account, stays). They are for local sites and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for a site this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh krayinsite krayin       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh krayinsite krayin
```

A site built without `--install` has not the test data: the tools say so and change nothing.

### Test a site

```bash
bash cmd-tools-testing.sh krayinsite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh krayinsite --run            # run the suite in the container
bash cmd-tools-testing.sh krayinsite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a CRM site it also adds `@webship-js/krayin-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the browser messages the
site's error statuses cause (400, 401, 403, 404, 422), the users registry (the handles above, overridable with
`CMS_<HANDLE>_EMAIL` and `_PASSWORD`), the tags that keep the pack's assertions that must fail out of a normal run, and
the site's address in place of the starter's `http://localhost:8080`. It places `tests/features/site.feature` when the
project has none, and makes sure the default accounts are in a site with the test data. Run it again and it adds what
is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `krayin-scenarios` lists them by
area):

```gherkin
Feature: The pipeline board
  Scenario: The board shows the made-up leads in their stages
    Given I am a logged in user with the "administrator" user
    When I open the "Leads" screen
    Then the board should show the pipeline "Default Pipeline"
    And the "Follow Up" stage should hold the lead "Cedar annual support"
```

`tests/features/site.feature` and the features of the step pack pass on a site built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places it in
the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `krayin-site-builder` | Build, maintain or remove a site with the commands above, in containers only |
| Agent | `krayin-tester` | Set the testing stack up, look at the screens in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `krayin-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real site, and three features that pass on a site with the test data and the default accounts |
| Command | `/krayin-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `krayin-build-and-test` | Start a session that builds a site, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `krayin-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of a site |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command into
Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh krayin-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh krayin-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh krayin-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's **New
screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from the folder
it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout are
Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says in words
what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/krayin.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
