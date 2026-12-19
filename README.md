# @webship.co/workspace-pocketbase

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-pocketbase) · [GitHub](https://github.com/webship/workspace-pocketbase) · [Issues](https://github.com/webship/workspace-pocketbase/issues) · [Releases](https://github.com/webship/workspace-pocketbase/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

PocketBase for the [Webship Workspace](https://github.com/webship/workspace) dashboard: a builder that makes a real
app of PocketBase, the open-source back end in one file (its REST API, its auth and its dashboard), in containers (the
official release binary, checked against the release's checksums, and the test data of the step pack: the collections
posts and categories with their API rules and records, the project's mail catcher as its mail server), a tool that runs
the binary's commands, a restart, the log, the counts, the tidy-up and the accounts on an app, the default accounts, the [PocketBase step pack](https://github.com/webship/pocketbase-steps)
wired into the workspace's testing setup, and its AI items (two agents, a skill, a command and two prompts), each
listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a PocketBase app is a row like any other, so the row menus the
core draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its apps with a file of
its own (`.ddev/config.pocketbase.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The default accounts](#the-default-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its app the way the
workspace's other back-end plugins do: a generic project whose web container serves the app as a daemon.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-pocketbase --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate pocketbase --with-needs                        # plugins.pocketbase in settings.yml
bash core/scripts/plugins.sh --install pocketbase                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure pocketbase                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require pocketbase --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove pocketbase` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-pocketbase-project.sh`, `cmd-tools-pocketbase-cli.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `pocketbase-site-builder`, `pocketbase-tester` | `ai-agents/` |
| The skill `pocketbase-scenarios` | `ai-skills/` |
| The command `/pocketbase-test` | `ai-commands/` |
| The prompts `pocketbase-build-and-test`, `pocketbase-scenarios-for-an-area` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate pocketbase --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install pocketbase
```

Everything the builder runs for an app runs in containers, through the container tool the workspace already needs:
the download of the release binary and its checksum, npm (which fetches the test data from the step pack's package),
the app and its site script run in the web container. The plugin asks for no command of its own on the machine. Its
apps run on DDEV, the workspace's default runtime; the builder does not offer the other runtimes of the workspace yet.

An app is one web container with Node.js 24 (for the site script), capped at 1 GB (the app takes about 100 MB), and no
database container: the app keeps its data in SQLite files of its own (`pb_data/`).

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-pocketbase-project.sh` | The builder, in the Build list as **PocketBase (the back end and its dashboard, with the test data)**, installed into every sites folder |
| `commands/cmd-tools-pocketbase-cli.sh` | The run of an app: what the app is, a command of its binary, a restart, its log, what it holds, the tidy-up after a stopped test run, the default accounts |
| `scripts/functions/fun-pocketbase.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_pocketbase_users`, `add_pocketbase_users`, `cancel_pocketbase_users`, `testing_configure_pocketbase`) |
| `scripts/args/arg-pocketbase.sh`, `arg-pocketbase-cli.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature an app gets when testing is set up |
| `ai/agents/pocketbase-site-builder.md` | The agent that builds and maintains apps with these commands |
| `ai/agents/pocketbase-tester.md` | The agent that writes and runs scenarios with the PocketBase step pack |
| `ai/skills/pocketbase-scenarios/` | The skill: the step pack's phrases by area, the traps found on a real app, three example features |
| `ai/commands/pocketbase-test.md` | The slash command `/pocketbase-test <site>`: set up, match every step, run, report |
| `ai/prompts/pocketbase-build-and-test.md`, `pocketbase-scenarios-for-an-area.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about PocketBase here |
| `features/pocketbase.feature` | Scenarios for the dashboard's own browser suite |

The test data itself (`site/` of `@webship-js/pocketbase-steps`: its migration and its site script) is not copied here:
the builder takes it from the step pack's package at the release line it pins (`^2.0.0`), so the app the workspace
builds is the one the pack's CI proves.
`POCKETBASE_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from a CMS

A back end in one file ships its own dashboard, and DDEV has no project type for it. The plugin keeps the shape of the
reference and changes only this:

| | WordPress (the reference) | PocketBase |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database container |
| Recognised by | The DDEV project type | The file `.ddev/config.pocketbase.yaml`: the app as a daemon of the web container, the router's port, the release, and the plugin's claim on the project |
| Getting the code | `wp core download` | The release binary of the back end (`--pb-version`, 0.40.6 by default) for the container's architecture, checked against the release's `checksums.txt` |
| Install | `wp core install` | `--install` adds the test data of the step pack (a migration the app applies when it starts) and its site script |
| Database | MariaDB | None: the app keeps its data in SQLite files of its own (`pb_data/`) |
| Accounts | WP-CLI | A file only its owner reads, which the site script reads and deletes: the superuser through the binary's own `superuser upsert`, the member through the app's API (never on a command line of the host) |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`pocketbase`) |

No public domain and no account anywhere: the app answers at `https://<name>.ddev.site` through the container tool's
router, its dashboard at `/_/`. PocketBase is under the MIT licence.

## Users and roles

The dashboard has no roles of its own: every superuser may do everything. The app's accounts are records of an auth
collection, and what they may do is what the API rules of each collection say.

| User | Where it lives | What they can do |
| --- | --- | --- |
| `administrator` | a superuser | The dashboard and everything in it |
| `member` | a verified record of the users collection | The app's API under the rules of the test data: read every post, add one, never change or delete one; the dashboard refuses it |

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build an app

```bash
cd ~/workspace/dev
bash cmd-pocketbase-project.sh pocketbasesite --install --add-users                         # the current release, 0.40.6
bash cmd-pocketbase-project.sh pocketbasesite --pb-version 0.40.6 --install --add-users     # a release of the back end
bash cmd-pocketbase-project.sh pocketbasebare                                               # the app as it comes
```

| Flag | What it does |
| --- | --- |
| `--install` | The test data of the step pack: the app's name and mail settings (the project's mail catcher), the collections categories (3 records) and posts (6 records, 4 published) with their API rules, and its site script. Without it the app as it comes, with no superuser yet (its log shows the link to make the first one) |
| `--add-users` | With `--install`: the accounts administrator and member |
| `--pb-version <X.Y.Z>` | The release of the back end, `0.40.6` (the current one) by default |
| `--launch` | Open the dashboard when it is ready |

The app answers at `https://pocketbasesite.ddev.site` (the dashboard at `/_/`, the mail catcher at port 8026). A
project of the same name is deleted first. A build takes about a minute.

### Work on an app

```bash
bash cmd-tools-pocketbase-cli.sh pocketbasesite                                       # release, address, what it holds
bash cmd-tools-pocketbase-cli.sh pocketbasesite --pocketbase "migrate collections"    # a command of the binary, in the web container
bash cmd-tools-pocketbase-cli.sh pocketbasesite --restart                             # the app started again
bash cmd-tools-pocketbase-cli.sh pocketbasesite --logs                                # the end of the web container's log
bash cmd-tools-pocketbase-cli.sh pocketbasesite --counts                              # the accounts and the records of the test data
bash cmd-tools-pocketbase-cli.sh pocketbasesite --tidy                                # the records a stopped test run left ("Webship test …")
bash cmd-tools-pocketbase-cli.sh pocketbasesite --add-users                           # the default accounts again
bash cmd-tools-pocketbase-cli.sh pocketbasesite --cancel-users                        # remove them
```

A value of `--pocketbase` that starts with a dash is joined to the flag with `=`, or the tool takes it for an option of
its own. The tool adds the app's data and migrations folders to the command.

### The default accounts

| Account | Where it lives | Handle in the tests |
| --- | --- | --- |
| `administrator` | a superuser: the dashboard | `administrator` |
| `member` | a record of the users collection: the API under its rules | `member` |

Each account (`<name>@example.com`) has the password of the workspace's other default lists. They are written from a
file only its owner reads, which the site script reads and deletes (never on a command line of the host). **Cancel**
removes them, except the app's last superuser: the back end refuses to delete it (an app with none would ask its first
visitor to make one), so `administrator` stays when it is the only one, and the tool says so. They are for local apps
and for tests.

The row's Tests menu offers **Add the test users** and **Cancel the test users** for an app this plugin claims: they
run the same list as

```bash
bash cmd-tools-add-users.sh pocketbasesite pocketbase       # the core's tool, with the plugin's list
bash cmd-tools-cancel-users.sh pocketbasesite pocketbase
```

The plugin's name has no dash, so the core's cancel tool finds `cancel_pocketbase_users` as it is (workspace#1154 does
not touch it). An app built without `--install` has no site script: the tools say so and change nothing.

### Test an app

```bash
bash cmd-tools-testing.sh pocketbasesite                  # webship-js, the step pack, the users registry, a first feature
bash cmd-tools-testing.sh pocketbasesite --run            # run the suite in the container
bash cmd-tools-testing.sh pocketbasesite --run --path tests/features/site.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a PocketBase app it also adds `@webship-js/pocketbase-steps` to
`package.json`, lists its step definitions in `cucumber.js` after webship-js's own, writes the users registry (the
handles above with the collection each lives in, overridable with `CMS_<HANDLE>_EMAIL` and `_PASSWORD`), the address
of the mail catcher, the manager account of the clean-up, the tags that keep the pack's assertions that must fail out
of a normal run, and the app's address in place of the starter's `http://localhost:8080`. It places
`tests/features/site.feature` when the project has none, and makes sure the default accounts are in an app with the
test data. Run it again and it adds what is missing and keeps
what you changed.

A scenario of your own reads like this one, from the step pack's phrases (the skill `pocketbase-scenarios` lists them
by area):

```gherkin
Feature: The API rules of the posts
  Scenario: A member adds a post, but may not change it
    When the "member" user creates a record in "posts" through the API with:
      | title  | Webship test from the API |
      | status | draft                     |
    Then the API should accept it
    When the "member" user changes the record with "Webship test from the API" in "posts" through the API with:
      | title | Webship test changed by a member |
    Then the API should refuse it with 403 "Only superusers can perform this action."
```

`tests/features/site.feature` and the features of the step pack pass on an app built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `pocketbase-site-builder` | Build, maintain or remove an app with the commands above, in containers only |
| Agent | `pocketbase-tester` | Set the testing stack up, look at the dashboard in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `pocketbase-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the handles of the users registry, the traps found on a real app, and three features that pass on an app with the test data and the default accounts |
| Command | `/pocketbase-test <site> [feature or @tag]` | Run the suite of an app from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `pocketbase-build-and-test` | Start a session that builds an app, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `pocketbase-scenarios-for-an-area` | Start a session that writes and runs the scenarios of one area of an app |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh pocketbase-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh pocketbase-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh pocketbase-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/pocketbase.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.
