#!/usr/bin/env bash

# PocketBase for the Webship Workspace: run the open-source back end (its official release binary,
# checked against the release's checksums) in a container, add the test data of the step pack (two
# collections with their API rules and records, the app's settings with the project's mail catcher
# as its mail server), run the binary's own commands, add its accounts, and wire its step pack into
# the testing setup.
#
# Placed by `plugins.sh --install pocketbase` in core/scripts/plugins/pocketbase/functions/, where
# bootstrap sources it after the core's own functions. Everything runs in the project's container
# (DDEV by default), never on the host: the binary is bin/pocketbase, its data pb_data/ (SQLite), its
# migrations pb_migrations/, and the web container runs it as a daemon on port 8090. The router sends
# the project's address to it; the dashboard is at /_/.
#
# DDEV has no project type for PocketBase, so a PocketBase project is recognised by a file
# (.ddev/config.pocketbase.yaml, written by the builder), and four names are the ones the core's
# tools look for:
#   set_pocketbase_users          the default accounts               (cmd-tools-add-users.sh <project> pocketbase)
#   add_pocketbase_users          write them into the app            (the same tool, and --add-users of the builder)
#   cancel_pocketbase_users       remove them                        (cmd-tools-cancel-users.sh <project> pocketbase)
#   testing_configure_pocketbase  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack a PocketBase app is tested with, the release line it is required at, and where the
# test data comes from: the pack's site/ folder, from npm, or from the tarball or folder
# POCKETBASE_STEPS_SOURCE names.
readonly POCKETBASE_STEPS_PACKAGE='@webship-js/pocketbase-steps';
readonly POCKETBASE_STEPS_VERSION='^2.0.0';

# The release of the back end an app is made with (the release the step pack was proven on).
readonly POCKETBASE_DEFAULT_RELEASE='0.40.6';

# The port the app listens on in the web container.
readonly POCKETBASE_PORT='8090';

# The default accounts, the ones a scenario logs in as. The back end has no roles in its dashboard:
# administrator is a superuser (the dashboard and everything), member a verified record of the app's
# "users" collection (the app's API under its rules; the dashboard refuses it). Accounts are
# configuration, created once in the app; a test suite never creates or deletes one.
function set_pocketbase_users() {
  users=(administrator member);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
    printf -v "user_${user}_fullname" '%s' "${user^}" ;
  done
  user_administrator_role='superuser' ;
  user_member_role='member' ;
}

# Is this folder a PocketBase project? The builder leaves .ddev/config.pocketbase.yaml in it.
function pocketbase_is_project() {
  [ -f "${1}/.ddev/config.pocketbase.yaml" ] ;
}

# Was the test data of the step pack added (--install)? It brings bin/site.mjs.
function pocketbase_is_installed() {
  [ -f "${1}/bin/site.mjs" ] ;
}

# Go to the project a tool was asked about, or say why not.
function pocketbase_enter_project() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." ;
    return 1 ;
  fi
  if ! pocketbase_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a PocketBase project (it has no .ddev/config.pocketbase.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# What the container tool is told about the app: the router sends the project's address to the app
# on port 8090, which the web container runs as a daemon. The web container is capped at 1 GB (the
# app itself takes about 100 MB).
function pocketbase_write_ddev_config() {
  local project_path="$1" release="$2";
  mkdir -p "${project_path}/.ddev" || return 1 ;
  cat > "${project_path}/.ddev/config.pocketbase.yaml" <<YAMLEOF
# PocketBase in this project. Written by the PocketBase builder of the workspace; build again rather
# than editing by hand. The web container serves no files of its own: the router sends ports 80 and
# 443 of the project's address to the app on port ${POCKETBASE_PORT}, which the web container runs
# as a daemon (its dashboard at /_/).
web_extra_exposed_ports:
  - name: pocketbase
    container_port: ${POCKETBASE_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: pocketbase
    command: "bash /var/www/html/.ddev/pocketbase-serve.sh"
    directory: /var/www/html
web_environment:
  - POCKETBASE_RELEASE=${release}
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.pocketbase-memory.yaml" <<'YAMLEOF'
# A memory cap, so a build on a shared machine never takes more than its share.
# Written by the PocketBase builder of the workspace.
services:
  web:
    mem_limit: 1g
YAMLEOF
  cat > "${project_path}/.ddev/pocketbase-serve.sh" <<'SHEOF'
#!/usr/bin/env bash
# Serves the app on port 8090, with its data in pb_data/ and its migrations in pb_migrations/. It
# waits for the binary rather than fail. Written by the PocketBase builder of the workspace.
cd /var/www/html && [ -x bin/pocketbase ] || { sleep 5; exit 1; }
export PB_APP_URL="https://${DDEV_HOSTNAME%%,*}"
exec bin/pocketbase serve --http=0.0.0.0:8090 --dir=/var/www/html/pb_data --migrationsDir=/var/www/html/pb_migrations
SHEOF
  chmod +x "${project_path}/.ddev/pocketbase-serve.sh" ;
}

# A command in the web container, with stdin closed: an open stdin pipe keeps some tools waiting for
# input when a builder runs in the background.
function pocketbase_exec() {
  ddev exec "$*" < /dev/null ;
}

# The release of the back end in the project.
function pocketbase_release() {
  pocketbase_exec 'cd /var/www/html && bin/pocketbase --version' 2>/dev/null | awk '{print $NF}' | tr -d '\r' ;
}

# Start the app again.
function pocketbase_restart() {
  ddev exec "supervisorctl restart webextradaemons:pocketbase >/dev/null 2>&1; true" < /dev/null ;
}

# Wait until the app answers on its own port.
function pocketbase_wait() {
  local attempt ;
  for attempt in $(seq 1 90) ; do
    if ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${POCKETBASE_PORT}/api/health" < /dev/null > /dev/null 2>&1 ; then
      return 0 ;
    fi
    sleep 2 ;
  done
  echo "The app did not answer; the last lines of the web container:" ;
  ddev logs -s web --tail 40 < /dev/null 2>&1 | tail -40 ;
  return 1 ;
}

# The release binary for the container's architecture, checked against the release's own checksums.
function pocketbase_fetch_binary() {
  local release="$1" ;
  pocketbase_exec "set -e; mkdir -p /var/www/html/bin; cd /var/www/html/bin; case \"\$(uname -m)\" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; *) echo \"No release for \$(uname -m)\" >&2; exit 1 ;; esac; \
zip=pocketbase_${release}_linux_\${arch}.zip; base=https://github.com/pocketbase/pocketbase/releases/download/v${release}; \
curl -fsSL -o \"\$zip\" \"\$base/\$zip\"; curl -fsSL -o checksums.txt \"\$base/checksums.txt\"; \
grep \" \$zip\$\" checksums.txt | sha256sum -c - >/dev/null; unzip -oq \"\$zip\" pocketbase; rm -f \"\$zip\" checksums.txt; chmod +x pocketbase" ;
}

# The test data of the step pack (its site/ folder) into .webship-test-app/ of the project: from the
# tarball or folder POCKETBASE_STEPS_SOURCE names, else from npm at the release line of this plugin
# (npm runs in the web container).
function pocketbase_fetch_test_app() {
  local project_path="$1" dir="$1/.webship-test-app" ;
  rm -rf "${dir}" && mkdir -p "${dir}" || return 1 ;
  if [ -n "${POCKETBASE_STEPS_SOURCE:-}" ] && [ -d "${POCKETBASE_STEPS_SOURCE}/site" ] ; then
    cp -a "${POCKETBASE_STEPS_SOURCE}/site/." "${dir}/" || return 1 ;
  elif [ -n "${POCKETBASE_STEPS_SOURCE:-}" ] && [ -f "${POCKETBASE_STEPS_SOURCE}" ] ; then
    tar -xzf "${POCKETBASE_STEPS_SOURCE}" -C "${dir}" --strip-components=2 package/site || return 1 ;
  else
    ddev exec "cd /tmp && rm -f webship-js-pocketbase-steps-*.tgz && npm pack --silent '${POCKETBASE_STEPS_PACKAGE}@${POCKETBASE_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-pocketbase-steps-*.tgz -C /var/www/html/.webship-test-app --strip-components=2 package/site && rm -f webship-js-pocketbase-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -f "${dir}/bin/site.mjs" ] || { echo "The test data of ${POCKETBASE_STEPS_PACKAGE} has no bin/site.mjs." ; return 1 ; } ;
}

# Add the test data of the step pack: its migrations (pb_migrations/, applied at the next start) and
# its site script (bin/site.mjs: the accounts, the counts, the tidy-up).
function pocketbase_add_test_app() {
  local project_path="$1" ;
  pocketbase_fetch_test_app "${project_path}" || { echo "The test data could not be fetched from ${POCKETBASE_STEPS_PACKAGE}." ; return 1 ; } ;
  mkdir -p "${project_path}/pb_migrations" "${project_path}/bin" || return 1 ;
  cp -a "${project_path}/.webship-test-app/pb_migrations/." "${project_path}/pb_migrations/" || return 1 ;
  cp "${project_path}/.webship-test-app/bin/site.mjs" "${project_path}/bin/site.mjs" || return 1 ;
  rm -rf "${project_path}/.webship-test-app" ;
}

# Build a PocketBase app from nothing: the container, the release binary, and with --install the test
# data of the step pack, served (with its accounts when asked for).
function pocketbase_build() {
  trim_project_name ;
  local release="${PB_VERSION:-${POCKETBASE_DEFAULT_RELEASE}}" ;
  if ! [[ "${release}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] ; then
    echo "--pb-version takes a release of the back end such as ${POCKETBASE_DEFAULT_RELEASE}, not \"${release}\"." ;
    exit 1 ;
  fi
  if ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9]([a-z0-9-]*[a-z0-9])?$ ]] ; then
    echo "The project name \"${PROJECT_NAME}\" must be small letters, digits and dashes: it is the host name of the app." ;
    exit 1 ;
  fi
  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the accounts are written by the site script of the test data." ;
    exit 1 ;
  fi
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}" ;
  cd "${project_path}" || exit 1 ;

  # A generic web server with no database container: the app keeps its data in SQLite files of its own.
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  pocketbase_write_ddev_config "${project_path}" "${release}" || exit 1 ;
  mkdir -p pb_migrations bin ;
  if [ "${INSTALL}" == 'yes' ] ; then
    pocketbase_add_test_app "${project_path}" || exit 1 ;
  fi
  ddev_up start -y || exit 1 ;

  echo "Fetching the back end's release ${release} (checked against the release's checksums)." ;
  pocketbase_fetch_binary "${release}" || { echo "The release ${release} could not be fetched." ; exit 1 ; } ;
  pocketbase_restart ;
  pocketbase_wait || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    if [ "${ADD_USERS}" == 'yes' ] ; then
      set_pocketbase_users ;
      add_pocketbase_users || exit 1 ;
      cd "${project_path}" || exit 1 ;
    fi
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: PocketBase $(pocketbase_release), the test data of ${POCKETBASE_STEPS_PACKAGE}." ;
  else
    echo "${doc_name} ${PROJECT_NAME} has been built and is served: PocketBase $(pocketbase_release), as it comes (make the first superuser with cmd-tools-pocketbase-cli.sh ${PROJECT_NAME} --pocketbase \"superuser create EMAIL PASS\", or the link in its log)." ;
  fi
  echo "Go to https://${PROJECT_NAME}.ddev.site/_/ (the dashboard; the mail catcher at https://${PROJECT_NAME}.ddev.site:8026)" ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch /_/ ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Run the site script of the test data with a file only its owner may read (the password and the
# accounts; the script deletes it), so the password never goes on a command line. $1 is accounts add,
# accounts remove or tidy.
function pocketbase_site_script() {
  local command="$1" user n m g list="" first p ;
  for user in "${users[@]}" ; do
    n="user_${user}_name"; m="user_${user}_mail"; g="user_${user}_role";
    list="${list:+${list},}{\"handle\":\"${!n}\",\"email\":\"${!m}\",\"name\":\"${user^}\",\"kind\":\"${!g:-member}\"}" ;
  done
  first="${users[0]}" ; p="user_${first}_password" ;
  local password_json ;
  password_json="$(printf '%s' "${!p}" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))')" ;
  (umask 077 ; printf '{"password":%s,"accounts":[%s]}\n' "${password_json}" "${list}" > .ddev/pocketbase-accounts.json) || return 1 ;
  pocketbase_exec "cd /var/www/html && node --no-warnings bin/site.mjs ${command} .ddev/pocketbase-accounts.json" ;
  local rc=$? ;
  rm -f .ddev/pocketbase-accounts.json ;
  return ${rc} ;
}

# Write the default accounts into the app; an account that is there already gets its password back.
# The app must have the test data (--install).
function add_pocketbase_users() {
  pocketbase_enter_project || return 1 ;
  if ! pocketbase_is_installed . ; then
    echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no site script, so no accounts." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  local user m n g ;
  for user in "${users[@]}" ; do
    n="user_${user}_name"; m="user_${user}_mail"; g="user_${user}_role";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!n}";
    echo "          Email: ${!m}";
    echo "           Role: ${!g:-member}";
    echo " ================================================================= ";
  done
  echo "The password is the workspace's shared test password." ;
  pocketbase_site_script 'accounts add' ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# Remove the default accounts from the app.
function cancel_pocketbase_users() {
  pocketbase_enter_project || return 1 ;
  if ! pocketbase_is_installed . ; then
    echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no site script, so no accounts." ;
    cd ${WORKSPACE_ROOT}/${doc_name}; return 1 ;
  fi
  pocketbase_site_script 'accounts remove' ;
  local rc=$? ;
  cd ${WORKSPACE_ROOT}/${doc_name};
  return ${rc} ;
}

# What the app holds, one line each: the accounts, the records of each collection of the test data
# (with a hash of their content), the collections.
function pocketbase_counts() {
  pocketbase_exec 'cd /var/www/html && node --no-warnings bin/site.mjs counts' ;
}

# What cmd-tools-pocketbase-cli.sh does: the first of --pocketbase, --restart, --logs, --counts,
# --tidy, --add-users, --cancel-users that was asked for; with none of them, what the app is.
function pocketbase_cli_tool() {
  trim_project_name ;
  pocketbase_enter_project || exit 1 ;

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ ! "${POCKETBASE}" == '_none_' ] ; then
    # Unquoted on purpose: --pocketbase "migrate collections" is a command and its arguments.
    pocketbase_exec "cd /var/www/html && bin/pocketbase ${POCKETBASE} --dir=/var/www/html/pb_data --migrationsDir=/var/www/html/pb_migrations" ;
    exit $? ;
  fi

  if [ "${RESTART}" == 'yes' ] ; then
    pocketbase_restart ;
    pocketbase_wait || exit 1 ;
    echo "PocketBase $(pocketbase_release): served again at https://${PROJECT_NAME}.ddev.site/_/" ;
  elif [ "${LOGS}" == 'yes' ] ; then
    ddev logs -s web --tail 100 < /dev/null ;
  elif [ "${COUNTS}" == 'yes' ] ; then
    if ! pocketbase_is_installed . ; then echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no test data." ; exit 1 ; fi
    pocketbase_counts || exit 1 ;
  elif [ "${TIDY}" == 'yes' ] ; then
    if ! pocketbase_is_installed . ; then echo "${doc_name}/${PROJECT_NAME} was built without --install: it has no test data." ; exit 1 ; fi
    set_pocketbase_users ;
    pocketbase_site_script 'tidy' || exit 1 ;
  elif [ "${ADD_USERS}" == 'yes' ] ; then
    set_pocketbase_users ;
    add_pocketbase_users || exit 1 ;
  elif [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_pocketbase_users ;
    cancel_pocketbase_users || exit 1 ;
  else
    echo "${doc_name}/${PROJECT_NAME}: PocketBase $(pocketbase_release) at https://${PROJECT_NAME}.ddev.site/_/" ;
    echo "" ;
    if pocketbase_is_installed . ; then echo "Test data: ${POCKETBASE_STEPS_PACKAGE}" ; else echo "Test data: none (the app as it comes)" ; fi
    echo "Served: $(ddev exec "curl -fsS -o /dev/null http://127.0.0.1:${POCKETBASE_PORT}/api/health" < /dev/null > /dev/null 2>&1 && echo 'answering' || echo 'not answering: serve it again with --restart')" ;
    if pocketbase_is_installed . && [ -f pb_data/data.db ] ; then
      echo "Holds:" ;
      pocketbase_counts ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a PocketBase project. The core's testing_configure calls this
# in the project folder once webship-js is scaffolded and before the dependencies are installed; for a
# project that is not PocketBase it changes nothing.
#
# It adds the pack to package.json, lists its step definitions in cucumber.js after webship-js's own,
# gives cucumber.js the tags that keep the pack's assertions that must fail out of a normal run, the
# address of the mail catcher, the manager account, and the users registry of the default accounts (a
# handle a scenario reads, mapped to an account and the collection it lives in), and writes a first
# feature when the project has none of its own. Every part is skipped when it is already there, so a
# second run adds what the first missed and never resets a suite.
function testing_configure_pocketbase() {
  local project_path="$1";
  pocketbase_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  PocketBase: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the PocketBase step pack (${POCKETBASE_STEPS_PACKAGE} ${POCKETBASE_STEPS_VERSION}).";
  set_pocketbase_users ;
  local registry="" user user_password user_role ;
  for user in "${users[@]}" ; do
    user_password="user_${user}_password"; user_role="user_${user}_role";
    registry="${registry}${user}|${!user_role}|${!user_password}"$'\n' ;
  done

  local site_name ;
  site_name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "${project_path}/.ddev/config.yaml" | head -n 1)" ;

  python3 - "${project_path}" "${POCKETBASE_STEPS_PACKAGE}" "${POCKETBASE_STEPS_VERSION}" 'CMS' "${registry}" "https://${site_name:-${PROJECT_NAME}}.ddev.site" <<'PYEOF' || return 1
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
if not re.search(r"^[ \t]*mailUrl:", src, re.M):
    additions += [
        pad + "// The mail catcher's API (Mailpit) of the project: the site's address on port 8026.",
        pad + "mailUrl: process.env.MAIL_URL || '%s:8026'," % address,
    ]
    print('  cucumber.js: the address of the mail catcher')
if not re.search(r"^[ \t]*manager:", src, re.M):
    additions += [
        pad + "// The account that removes what a scenario made, through the app's API: a superuser.",
        pad + "manager: 'administrator',",
    ]
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The users registry: a handle a scenario reads, mapped to an account of the app and the collection it lives in",
        pad + "// (the default accounts: cmd-tools-pocketbase-cli.sh --add-users). Override one with %s_<HANDLE>_EMAIL and _PASSWORD." % prefix,
        pad + "users: {",
    ]
    for handle, role, password in rows:
        env = '%s_%s' % (prefix, handle.upper())
        collection = '_superusers' if role == 'superuser' else 'users'
        additions.append(pad + "  %s: { name: '%s', email: process.env.%s_EMAIL || '%s@example.com', password: process.env.%s_PASSWORD || '%s', collection: '%s' }," % (handle, handle, env, handle, env, password, collection))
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

  # A first feature, when the project has none for the app yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/pocketbase/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/site.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/site.feature" \
      && echo "  tests/features/site.feature: a first feature for the login, a collection's records and what the API rules allow" ;
  fi

  # The scenarios log in as the default accounts: make sure an app with the test data has them.
  if pocketbase_is_installed "${project_path}" ; then
    if ( cd "${project_path}" && pocketbase_site_script 'accounts add' > /dev/null 2>&1 ) ; then
      echo "  the default accounts are in the app (${users[*]})" ;
    else
      echo "  the default accounts could not be written: add them with cmd-tools-pocketbase-cli.sh ${PROJECT_NAME:-<name>} --add-users" ;
    fi
  else
    echo "  the app was built without --install: it has no test data, and the step pack's scenarios need it" ;
  fi
}
