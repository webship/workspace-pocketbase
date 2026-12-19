/**
 * PocketBase for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the CLI tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/pocketbase/ (with the first feature of an app), and its
 * AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the
 * command in AI Commands, the prompts in AI Prompts. The dashboard needs nothing drawn for it: the builder is in the
 * Build list because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other.
 * What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A PocketBase app is a DDEV project of type generic: the plugin claims it with
 * .ddev/config.pocketbase.yaml, and the core's tools call its functions under pocketbase.
 */
export const PLATFORM = 'pocketbase';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-pocketbase-project.sh', 'cmd-tools-pocketbase-cli.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['pocketbase-site-builder', 'pocketbase-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['pocketbase-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['pocketbase-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['pocketbase-build-and-test', 'pocketbase-scenarios-for-an-area'];

/** What the assistant is told about PocketBase in this workspace. */
export function assistantContext(): string {
  return [
    'PocketBase (a plugin, @webship.co/workspace-pocketbase): an app of the open-source back end in one file (its REST API, its auth and its dashboard at /_/) is built with',
    '`bash cmd-pocketbase-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the official release binary (0.40.6 by default, with `--pb-version`), checked against the release\'s checksums,',
    'served as a daemon of a DDEV project of type generic (no database container: the data is in SQLite files of the app; the web container capped at 1 GB) at https://<name>.ddev.site.',
    '`--install` adds the test data of the step pack @webship-js/pocketbase-steps (a migration: the collections posts and categories with their API rules and records, the project\'s mail catcher as the mail server) and its site script;',
    '`--add-users` makes the accounts administrator (a superuser) and member (a record of the users collection), each @example.com with the workspace\'s shared password.',
    '`bash cmd-tools-pocketbase-cli.sh <name>` says what the app is; `--pocketbase "<command>"` runs a command of the binary in the web container,',
    '`--restart` starts the app again, `--logs` shows its log, `--counts` says what the test data holds, `--tidy` removes what a stopped test run left,',
    '`--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the PocketBase step pack; `--run` runs the suite.',
    `For PocketBase work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source back end: never a hosted service or a sign-in to any vendor.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
