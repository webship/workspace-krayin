#!/usr/bin/env bash

# Krayin CRM for the Webship Workspace: build a sales site of the open-source CRM from its release on the package
# registry (Composer), installed with its own installer, with the test data of the step pack (made-up organizations,
# persons, products and leads on the default pipeline, a role and a group for the default accounts), run Artisan in
# its container, and wire its step pack into the testing setup.
#
# Placed by `plugins.sh --install krayin` in core/scripts/plugins/krayin/functions/, where bootstrap sources it after
# the core's own functions. Everything runs in containers (DDEV by default: `ddev exec php artisan …`), never on the
# host. Only the open-source release: no paid service, no sign-in to any service.
#
# The CRM is a Laravel application, so a site is a project of the DDEV type laravel (nginx, PHP 8.3, MariaDB). That
# type is not the system's own: the plugin claims the project with a file of its own (.ddev/config.krayin.yaml,
# written by the builder: the release and whether the test data is in), and four names are the ones the core's tools
# look for:
#   set_krayin_users          the default accounts                     (cmd-tools-add-users.sh <project> krayin)
#   add_krayin_users          make them in the site, in their roles    (the same tool, and --add-users of the builder)
#   cancel_krayin_users       disable them again                       (cmd-tools-cancel-users.sh <project> krayin)
#   testing_configure_krayin  the step pack in the testing stack       (cmd-tools-testing.sh <project>)
#
# A workspace with the Laravel plugin too: that plugin's testing hook takes every project of the type laravel, so it
# would add the Laravel step pack and its starter-kit accounts to a CRM site. The hooks run in the order of their names,
# this one first: it makes the Laravel hook pass over a project this plugin claims (and only those).

# The step pack a CRM site is tested with, and the release line it is required at. The test data tool the builder uses
# ships in that package (its site/ folder): the builder takes it from the release line below, or from the package
# tarball or folder KRAYIN_STEPS_SOURCE names.
readonly KRAYIN_STEPS_PACKAGE='@webship-js/krayin-steps';
readonly KRAYIN_STEPS_VERSION='^2.0.0';

# The release the builder installs when none is asked for, the one the step pack is proven on.
readonly KRAYIN_DEFAULT_VERSION='2.2.8';

# The default accounts, the ones a scenario signs in as, each with its role: administrator (the Administrator role,
# sees every record), manager (Sales Manager: everything but the settings, sees the records of the group "Sales
# Team"), sales (Sales: leads, contacts, activities and mail; no deletes, no quotes, no settings; sees their own).
# Accounts are configuration: a test suite never creates or deletes one. The CRM signs in with the e-mail address.
function set_krayin_users() {
  users=(administrator manager sales);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_role='Administrator';
  user_manager_role='Sales Manager';
  user_sales_role='Sales';
}

# Is this folder a site of this plugin? The builder leaves .ddev/config.krayin.yaml in it.
function krayin_is_project() {
  [ -f "$1/.ddev/config.krayin.yaml" ] ;
}

# Go to the project a tool was asked about, or say why not.
function krayin_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! krayin_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a CRM site of this plugin (it has no .ddev/config.krayin.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# Was the site installed with the test data of the step pack (built with --install)?
function krayin_is_installed() {
  grep -q '^  - KRAYIN_TEST_DATA=true$' "${1:-.}/.ddev/config.krayin.yaml" 2>/dev/null ;
}

# The plugin's claim on the project, and what the web container is told: the release and whether the test data is in.
# Also a memory cap for the web and database containers.
function krayin_write_ddev_config() {
  local project_path="$1" version="$2" install="$3" ;
  cat > "${project_path}/.ddev/config.krayin.yaml" <<YAMLEOF
# The claim of the workspace's Krayin CRM plugin on this project (a CRM site from its release on the package
# registry). Written by the builder of the workspace; build again rather than editing by hand.
web_environment:
  - KRAYIN_VERSION=${version}
  - KRAYIN_TEST_DATA=${install}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.krayin-memory.yaml" <<YAMLEOF
# The memory cap of the containers of this CRM site (written by the builder of the workspace).
services:
  web:
    mem_limit: 1g
  db:
    mem_limit: 1g
YAMLEOF
}

# The test data tool of the step pack (site/tools/webship-test-setup.php), into the root of the site: from the tarball
# or folder KRAYIN_STEPS_SOURCE names, else from npm at the release line of this plugin (npm runs in the web container).
function krayin_fetch_test_tool() {
  local project_path="$1" ;
  local target="${project_path}/webship-test-setup.php" ;
  if [ -n "${KRAYIN_STEPS_SOURCE:-}" ] && [ -d "${KRAYIN_STEPS_SOURCE}/site" ] ; then
    cp "${KRAYIN_STEPS_SOURCE}/site/tools/webship-test-setup.php" "${target}" || return 1 ;
  elif [ -n "${KRAYIN_STEPS_SOURCE:-}" ] && [ -f "${KRAYIN_STEPS_SOURCE}" ] ; then
    tar -xzf "${KRAYIN_STEPS_SOURCE}" -O package/site/tools/webship-test-setup.php > "${target}" || return 1 ;
  else
    ddev exec "cd /tmp && rm -rf webship-js-krayin-steps-*.tgz && npm pack --silent '${KRAYIN_STEPS_PACKAGE}@${KRAYIN_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-krayin-steps-*.tgz -O package/site/tools/webship-test-setup.php > /var/www/html/webship-test-setup.php && rm -f webship-js-krayin-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -s "${target}" ] || { echo "The test data tool of ${KRAYIN_STEPS_PACKAGE} was not found." ; return 1 ; } ;
}

# Run the test data tool (setup, users, cancel, counts, tidy) in the web container. The password of the accounts goes
# in a file only its owner reads, which the tool reads and this function deletes: never on a command line.
function krayin_test_tool() {
  local action="$1" password="${2:-}" ;
  if [ ! -s webship-test-setup.php ] ; then
    krayin_fetch_test_tool "$(pwd)" || return 1 ;
  fi
  if [ -z "${password}" ] ; then
    ddev exec "php webship-test-setup.php ${action}" < /dev/null ;
    return $? ;
  fi
  ( umask 077 ; printf '%s\n' "${password}" > .webship-test-password ) || return 1 ;
  ddev exec "WEBSHIP_TEST_PASSWORD_FILE=.webship-test-password php webship-test-setup.php ${action}" < /dev/null ;
  local status=$? ;
  rm -f .webship-test-password ;
  return ${status} ;
}

# The settings of the site in its .env: the name, the address, UTC, the project's database, and mail to the project's
# mail catcher. Written to a file first, then merged by PHP in the container (values with spaces need no shell quoting).
function krayin_write_env() {
  local base_url="$1" ;
  printf '%s\n' 'APP_NAME="Webship CRM"' 'APP_ENV=local' 'APP_DEBUG=false' "APP_URL=${base_url}" 'APP_TIMEZONE=UTC' \
    'DB_CONNECTION=mysql' 'DB_HOST=db' 'DB_PORT=3306' 'DB_DATABASE=db' 'DB_USERNAME=db' 'DB_PASSWORD=db' \
    'MAIL_MAILER=smtp' 'MAIL_HOST=localhost' 'MAIL_PORT=1025' 'MAIL_ENCRYPTION=null' 'MAIL_FROM_ADDRESS=crm@example.com' \
    'MAIL_FROM_NAME="Webship CRM"' > .webship-env || return 1 ;
  ddev exec 'php -r '"'"'$env = file_get_contents(".env"); foreach (file(".webship-env", FILE_IGNORE_NEW_LINES) as $line) { [$k] = explode("=", $line, 2); $env = preg_match("/^$k=.*$/m", $env) ? preg_replace("/^$k=.*$/m", addcslashes($line, "\\$"), $env) : rtrim($env, "\n")."\n$line\n"; } file_put_contents(".env", $env);'"'"'' < /dev/null ;
  local status=$? ;
  rm -f .webship-env ;
  return ${status} ;
}

# The release the site runs.
function krayin_versions() {
  local version ;
  version="$(sed -n 's/^  - KRAYIN_VERSION=//p' .ddev/config.krayin.yaml)" ;
  echo "Krayin CRM ${version:-(unknown)}" ;
}

# Build a site from nothing: the project and the release; with --install the CRM's own installer, the site in
# production mode and the test data of the step pack, with --add-users the default accounts in their roles.
function krayin_build() {
  trim_project_name ;
  local base_url="https://${PROJECT_NAME}.ddev.site" ;
  local version="${KRAYIN_VERSION:-${KRAYIN_DEFAULT_VERSION}}" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;
  local install='false' ;

  if ! [[ "${version}" =~ ^2\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--krayin-version takes a release such as ${KRAYIN_DEFAULT_VERSION} (the default), not ${version}. Nothing was changed." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the default accounts get their roles from the test data." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi
  [ "${INSTALL}" == 'yes' ] && install='true' ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  ddev config --project-type=laravel --docroot=public --project-name=${PROJECT_NAME} --php-version=8.3 \
    --webserver-type=nginx-fpm --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  krayin_write_ddev_config "${project_path}" "${version}" "${install}" || exit 1 ;
  ddev_up start -y < /dev/null || exit 1 ;

  echo "The release ${version}, from the package registry." ;
  ddev composer create-project "krayin/laravel-crm:${version}" --no-dev --prefer-dist --no-interaction < /dev/null \
    || { echo "The release ${version} could not be installed." ; exit 1 ; } ;
  krayin_write_env "${base_url}" || { echo "The settings of the site could not be written." ; exit 1 ; } ;

  if [ "${INSTALL}" == 'yes' ] ; then
    set_krayin_users ;
    # The installer refuses to make the tables in production mode: the site is in the local mode while it runs.
    echo "The CRM's own installer." ;
    ddev exec "php artisan krayin-crm:install --skip-env-check --skip-admin-creation --no-interaction" < /dev/null > /dev/null \
      || { echo "The installation failed." ; exit 1 ; } ;
    ddev exec "sed -i 's/^APP_ENV=.*/APP_ENV=production/' .env" < /dev/null || exit 1 ;
    krayin_fetch_test_tool "${project_path}" || { echo "The test data tool could not be fetched from ${KRAYIN_STEPS_PACKAGE}." ; exit 1 ; } ;
    echo "The test data: the roles, the group, the accounts, the made-up organizations, persons, products and leads." ;
    krayin_test_tool setup "${user_administrator_password}" || { echo "The test data could not be made." ; exit 1 ; } ;
    if [ "${ADD_USERS}" != 'yes' ] ; then
      krayin_test_tool cancel > /dev/null ;
    fi
  else
    ddev exec "php artisan key:generate --force" < /dev/null > /dev/null ;
  fi
  ddev exec "php artisan optimize:clear > /dev/null && php artisan config:cache > /dev/null && php artisan route:cache > /dev/null" < /dev/null ;

  echo "${doc_name} ${PROJECT_NAME} has been built: $(krayin_versions), at ${base_url}." ;
  if [ "${INSTALL}" == 'yes' ] && [ "${ADD_USERS}" == 'yes' ] ; then
    echo "Sign in at ${base_url}/admin/login. The default accounts: administrator, manager, sales (each @example.com, the workspace's shared password)." ;
  elif [ "${INSTALL}" == 'yes' ] ; then
    echo "Sign in at ${base_url}/admin/login as administrator@example.com; add the other accounts with cmd-tools-krayin-artisan.sh ${PROJECT_NAME} --add-users." ;
  else
    echo "The release as it comes (built without --install): its web installer waits at ${base_url}." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch "${base_url}/admin/login" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Make the default accounts in the site, in their roles (an account that is there gets its password, role and group
# back and is enabled again).
function add_krayin_users() {
  krayin_enter_project || return 1 ;
  if ! krayin_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install): build it again with --install." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name user_mail user_role ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail"; user_role="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo "  User password: the workspace's shared password";
    echo "      User role: ${!user_role}";
    echo " ================================================================= ";
  done
  local status=0 password="user_${users[0]}_password" ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  krayin_test_tool users "${!password}" || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# Disable the default accounts manager and sales (the site keeps their records; administrator stays: it is the site's
# own).
function cancel_krayin_users() {
  krayin_enter_project || return 1 ;
  if ! krayin_is_installed ; then
    echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user user_name ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo " ================================================================= ";
  done
  local status=0 ;
  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || status=1 ;
  fi
  krayin_test_tool cancel || status=1 ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${status} ;
}

# What cmd-tools-krayin-artisan.sh does: the first of --run, --logs, --counts, --tidy, --add-users, --cancel-users that
# was asked for; with none of them, what the site is.
function krayin_artisan_tool() {
  trim_project_name ;
  krayin_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${RUN}" == '_none_' ] ; then
    if ! [[ "${RUN}" =~ ^[a-z][A-Za-z0-9:_-]*( .*)?$ ]] ; then
      echo "--run takes an Artisan command and its arguments (about, route:list, queue:work --once …), not ${RUN}." ;
      exit 1 ;
    fi
    ddev exec "php artisan ${RUN}" < /dev/null ;
    exit $? ;
  fi

  if [ "${LOGS}" == 'yes' ] ; then
    ddev exec "tail -n 200 storage/logs/laravel.log 2>/dev/null || echo 'The site has written no log yet.'" < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] || [ "${TIDY}" == 'yes' ] ; then
    if krayin_is_installed ; then
      krayin_test_tool "$([ "${TIDY}" == 'yes' ] && echo tidy || echo counts)" ;
    else
      echo "${PROJECT_NAME} has not the test data (it was built without --install)." ;
    fi
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_krayin_users ;
    add_krayin_users ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_krayin_users ;
    cancel_krayin_users ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(krayin_versions)" ;
    echo "  the site:            https://${PROJECT_NAME}.ddev.site/admin/login" ;
    if krayin_is_installed ; then
      echo "  the test data:       the made-up organizations, persons, products and leads (the accounts: administrator, manager, sales, each @example.com, the workspace's shared password)" ;
    else
      echo "  the release as it comes (built without --install): its web installer, no accounts" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The Laravel plugin's testing hook, made to pass over a project this plugin claims. Done once, when this plugin's
# hook runs first (the core calls the hooks in the order of their names) and the Laravel plugin is installed too; a
# workspace without it is not touched.
function krayin_yield_laravel_hook() {
  declare -f testing_configure_laravel > /dev/null || return 0 ;
  declare -f krayin_laravel_hook_of_its_own > /dev/null && return 0 ;
  eval "$(declare -f testing_configure_laravel | sed '1s/^testing_configure_laravel/krayin_laravel_hook_of_its_own/')" ;
  function testing_configure_laravel() {
    if krayin_is_project "$1" ; then
      echo "  Laravel: $(basename "$1") is a CRM site of the Krayin CRM plugin, tested with its own step pack." ;
      return 0 ;
    fi
    krayin_laravel_hook_of_its_own "$@" ;
  }
}

# The step pack in the testing stack of a CRM site. The core's testing_configure calls this in the project folder
# once webship-js is scaffolded and before the dependencies are installed; for a project that is not one of this
# plugin's it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own, gives cucumber.js
# the tags that keep the pack's assertions that must fail out of a normal run, the browser messages the site's error
# statuses cause and the users registry of the default accounts (a handle a scenario reads, mapped to an account), and
# writes a first feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite.
function testing_configure_krayin() {
  local project_path="$1";
  krayin_yield_laravel_hook ;
  krayin_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Krayin CRM: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the CRM step pack (${KRAYIN_STEPS_PACKAGE} ${KRAYIN_STEPS_VERSION}).";
  set_krayin_users ;
  local registry="" user user_mail user_password ;
  local -A names=([administrator]='Ada Admin' [manager]='Mina Manager' [sales]='Sam Sales') ;
  for user in "${users[@]}" ; do
    user_mail="user_${user}_mail"; user_password="user_${user}_password";
    registry="${registry}${user}|${!user_mail}|${!user_password}|${names[${user}]}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${KRAYIN_STEPS_PACKAGE}" "${KRAYIN_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, prefix, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the users registry to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*javascript:", src, re.M):
    additions += [
        pad + "// Left out: the browser logs \"Failed to load resource ... status of N\" for a page that answers with an error",
        pad + "// status: the refusal page a role may not open (401), a page that does not exist (404), a form the site refuses (422).",
        pad + "javascript: { mode: process.env.WEBSHIP_JS_ERROR_MODE || 'warn', levels: ['error'], ignore: 'status of (400|401|403|404|422)', beforeScenario: false, afterScenario: true },",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the site (the default accounts:",
        pad + "// cmd-tools-krayin-artisan.sh --add-users). Override one with %s_<HANDLE>_EMAIL and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, mail, password, name in rows:
        env = '%s_%s' % (prefix, handle.upper())
        additions.append(pad + "  %s: { email: process.env.%s_EMAIL || '%s', password: process.env.%s_PASSWORD || '%s', name: '%s' }," % (handle, env, mail, env, password, name))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the site's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the site (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature, when the project has none for the site yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/krayin/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the sign-in, the board and the accounts in their roles" ;
  fi

  # The scenarios sign in as the default accounts: make sure a site with the test data has them.
  if krayin_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && krayin_test_tool users "${user_administrator_password}" > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the site (${users[*]})" ;
    else
      echo "  The default accounts could not be made: is the site running (ddev start in ${project_path})?" ;
    fi
  else
    echo "  ${PROJECT_NAME:-the site} has not the test data (built without --install): tests/features/site.feature needs it." ;
  fi
}
