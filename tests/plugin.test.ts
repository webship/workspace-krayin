import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import path from 'path';
import { spawnSync } from 'child_process';

import { register, assistantContext, PLATFORM, COMMANDS, AGENTS } from '../src/index';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const read = (f: string) => fs.readFileSync(path.join(PKG, f), 'utf8');
const manifest = JSON.parse(read('package.json')).workspacePlugin;

test('the manifest names the platform, and every file it names ships', () => {
  assert.strictEqual(manifest.name, PLATFORM);
  const named = [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args, ...manifest.scripts.machine,
    ...manifest.ai.agents, ...manifest.ai.skills, ...manifest.ai.commands, ...manifest.ai.prompts, ...manifest.features];
  for (const f of named) assert.ok(fs.existsSync(path.join(PKG, f)), `${f} is in the package`);
  assert.deepStrictEqual(manifest.commands.files.map((f: string) => path.basename(f)), COMMANDS);
  assert.deepStrictEqual(manifest.ai.agents.map((f: string) => path.basename(f, '.md')), AGENTS);
  assert.deepStrictEqual(manifest.commands.types, ['sites'], 'the commands go to sites folders only');
  const files: string[] = JSON.parse(read('package.json')).files;
  for (const f of named) assert.ok(files.includes(f.split('/')[0]), `${f} is published with the package`);
  // The machine files land side by side in core/scripts/plugins/krayin/: no two may share a name.
  const names = manifest.scripts.machine.map((f: string) => path.basename(f));
  assert.strictEqual(new Set(names).size, names.length, 'the machine files have names of their own');
  assert.deepStrictEqual(names, ['site.feature'], 'the first feature of an app goes beside the functions');
});

test('every command finds the workspace by itself, names its folder, and sources its args from where the installer puts them', () => {
  for (const f of manifest.commands.files) {
    const src = read(f);
    assert.match(src, /^#!\/usr\/bin\/env bash/, `${f} is a bash script`);
    assert.match(src, /WORKSPACE_SCRIPTS="\$\{WORKSPACE_SCRIPTS:-\$\(cd "\$\(dirname "\$\{BASH_SOURCE\[0\]\}"\)\/\.\.\/core\/scripts" && pwd\)\}"/, `${f} locates the tooling from its own path`);
    assert.match(src, /workspace\.__WORKSPACE__\.settings\.yml/, `${f} loads the settings of the folder it is installed into`);
    assert.match(src, /source \$\{WORKSPACE_SCRIPTS\}\/plugins\/krayin\/args\/arg-[a-z-]+\.sh \|\| exit 1 ;/, `${f} reads its arguments from the plugin's args`);
    assert.match(src, /^distribution_name="krayin";$/m, `${f}: the user list of the core's tools is krayin`);
    const last = src.trim().split('\n').pop() as string;
    assert.match(read('scripts/functions/fun-krayin.sh'), new RegExp(`^function ${last.replace(/ ;$/, '')}\\(\\)`, 'm'), `${f} ends by calling a function the plugin defines`);
  }
  assert.match(read('commands/cmd-krayin-project.sh'), /^# workspace-name: Krayin CRM/m, 'the builder carries the name the Build list shows');
  assert.doesNotMatch(read('commands/cmd-tools-krayin-artisan.sh'), /^# workspace-name:/m, 'a tool is not a builder');
});

test('every shell script parses', () => {
  for (const f of [...manifest.commands.files, ...manifest.scripts.functions, ...manifest.scripts.args]) {
    const r = spawnSync('bash', ['-n', path.join(PKG, f)], { encoding: 'utf8' });
    assert.strictEqual(r.status, 0, `${f}: ${r.stderr}`);
  }
});

test('the claim file is the plugin\'s own name, and is a real overlay of the container tool: the release and the test data', () => {
  const src = read('scripts/functions/fun-krayin.sh');
  assert.match(src, /\.ddev\/config\.krayin\.yaml/, 'the file the core reads as the plugin\'s claim (#490): config.<plugin>.yaml');
  assert.match(src, /^web_environment:\n  - KRAYIN_VERSION=\$\{version\}\n  - KRAYIN_TEST_DATA=\$\{install\}$/m, 'the web container is told the release and whether the test data is in');
  assert.match(src, /mem_limit: 1g/, 'every container has a memory cap');
  assert.match(src, /^function set_krayin_users\(\) \{/m, 'the claim names a plugin with a user list: set_<plugin>_users');
});

test('the functions carry the names the core\'s tools look for, and build the site the official way', () => {
  const src = read('scripts/functions/fun-krayin.sh');
  for (const fn of ['set_krayin_users', 'add_krayin_users', 'cancel_krayin_users', 'testing_configure_krayin', 'krayin_build', 'krayin_artisan_tool']) {
    assert.match(src, new RegExp(`^function ${fn}\\(\\) \\{`, 'm'), `${fn} is defined`);
  }
  assert.match(src, /--project-type=laravel --docroot=public/, 'a laravel project with the public docroot');
  assert.match(src, /--webserver-type=nginx-fpm/, 'nginx');
  assert.match(src, /--nodejs-version=\$\(ddev_nodejs_version\)/, 'the project carries the Node.js of the workspace rule');
  assert.match(src, /readonly KRAYIN_DEFAULT_VERSION='2\.2\.8';/, 'the release the pack is proven on');
  assert.match(src, /ddev composer create-project "krayin\/laravel-crm:\$\{version\}"/, 'the release from the package registry, in the container');
  assert.match(src, /php artisan krayin-crm:install --skip-env-check --skip-admin-creation --no-interaction/, 'the CRM\'s own installer, without its default account');
  assert.match(src, /APP_ENV=production/, 'the site runs in production mode');
  assert.match(src, /'MAIL_HOST=localhost' 'MAIL_PORT=1025'/, 'mail to the project\'s mail catcher');
  assert.match(src, /npm pack --silent '\$\{KRAYIN_STEPS_PACKAGE\}@\$\{KRAYIN_STEPS_VERSION\}'/, 'the test data tool comes from the step pack at its release line');
  assert.match(src, /umask 077 ; printf '%s\\n' "\$\{password\}" > \.webship-test-password/, 'the password goes to a file only its owner reads, never on a command line');
  assert.match(src, /ddev exec "php artisan \$\{RUN\}"/, 'Artisan runs in the web container');
  assert.doesNotMatch(src, /ddev stop -y/, 'ddev stop takes no -y');
});

test('the help of --run shows an Artisan command', () => {
  assert.match(read('scripts/args/arg-krayin-artisan.sh'), /Example: --run "about"/);
  assert.ok(read('README.md').includes('--run "about"'), 'the README shows it');
  assert.ok(read('ai/agents/krayin-site-builder.md').includes('--run "about"'), 'the site-builder agent shows it');
});

test('each agent is a definition the AI Agents folder can list: named after its file, described, on the fable model', () => {
  for (const f of manifest.ai.agents) {
    const src = read(f);
    const head = src.split('\n---\n')[0];
    assert.match(head, /^---\n/, `${f} opens with frontmatter`);
    assert.match(head, new RegExp(`^name: ${path.basename(f, '.md')}$`, 'm'));
    assert.match(head, /^description: .{80,}$/m, `${f} says when to use it`);
    assert.match(head, /^model: fable$/m);
    assert.match(head, /^tools:\n(  - \S+\n?)+/m);
    assert.match(src, /cmd-tools-testing\.sh|cmd-krayin-project\.sh/, `${f} names the plugin's commands`);
  }
  const tester = read('ai/agents/krayin-tester.md');
  assert.match(tester, /Never create or delete an account in a suite/);
  assert.match(tester, /No platform name in a step phrase/);
  assert.match(tester, /Playwright MCP browser first/);
});

test('register() adds the assistant context and nothing else', () => {
  const calls: string[] = [];
  const api: any = { name: 'krayin', addAssistantContext: (fn: () => string) => calls.push(fn()) };
  register(api);
  assert.strictEqual(calls.length, 1);
  assert.strictEqual(calls[0], assistantContext());
  for (const c of COMMANDS) assert.ok(calls[0].includes(c), `the assistant is told about ${c}`);
  for (const a of AGENTS) assert.ok(calls[0].includes(a), `the assistant is told about ${a}`);
});

test('the docs say container-based, name only what ships, and carry no personal value', () => {
  const docs = ['README.md', ...manifest.ai.agents, 'scripts/functions/fun-krayin.sh'];
  for (const f of docs) {
    const src = read(f);
    assert.doesNotMatch(src, /DDEV-only/i, `${f}: the workspace is container-based, DDEV by default`);
    assert.doesNotMatch(src, /\/home\/(?!YOUR_USER)[a-z]/, `${f} carries no personal path`);
    const mails = src.match(/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[a-z]{2,}/g) || [];
    for (const m of mails) assert.match(m, /@example\.(com|org)$/, `${f}: ${m} is not an example address`);
  }
  for (const c of COMMANDS) assert.ok(read('README.md').includes(c), `the README lists ${c}`);
});
