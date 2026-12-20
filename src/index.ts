/**
 * Krayin CRM for Webship Workspace: a platform plugin.
 *
 * What the package carries is placed by the installer from the manifest: the builder and the Artisan tool in the sites
 * folders, their functions and argparse under core/scripts/plugins/krayin/ (with the first feature of a site), and its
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
 * The plugin's name. A CRM site is a DDEV project of type laravel: the plugin claims it with .ddev/config.krayin.yaml,
 * and the core's tools call its functions under krayin.
 */
export const PLATFORM = 'krayin';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-krayin-project.sh', 'cmd-tools-krayin-artisan.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['krayin-site-builder', 'krayin-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['krayin-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['krayin-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['krayin-build-and-test', 'krayin-scenarios-for-an-area'];

/** What the assistant is told about Krayin CRM in this workspace. */
export function assistantContext(): string {
  return [
    'Krayin CRM (a plugin, @webship.co/workspace-krayin): a sales CRM site is built with',
    '`bash cmd-krayin-project.sh <name> --install --add-users` from a sites folder (dev, test, sandboxes, demos):',
    'the release from the package registry (2.2.8 by default, with `--krayin-version`) installed with the CRM\'s own installer, in production mode,',
    'in a DDEV project of type laravel served by nginx (PHP 8.3, MariaDB, each container capped at 1 GB) at https://<name>.ddev.site, its admin at /admin.',
    '`--install` adds the test data of the step pack @webship-js/krayin-steps: the roles Sales Manager and Sales, the group Sales Team,',
    'the organizations Bluefield Trading and Cedar Works, three persons, three products and three leads on the default pipeline;',
    '`--add-users` makes the accounts administrator (Administrator), manager (Sales Manager) and sales (Sales), each @example.com with the workspace\'s shared password.',
    'Mail goes to the project\'s mail catcher only.',
    '`bash cmd-tools-krayin-artisan.sh <name>` says what the site is; `--run "<command>"` runs Artisan in the web container,',
    '`--logs` shows its log, `--counts` says what the site holds, `--tidy` removes what a stopped test run left, `--add-users` and `--cancel-users` manage the default accounts.',
    '`bash cmd-tools-testing.sh <name>` sets up webship-js with the CRM step pack; `--run` runs the suite.',
    `For CRM work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Only the open-source release: never a paid service or a sign-in to any service.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
