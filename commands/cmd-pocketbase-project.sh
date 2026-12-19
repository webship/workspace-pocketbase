#!/usr/bin/env bash

# workspace-name: PocketBase (the back end and its dashboard, with the test data)

# Installed by the PocketBase plugin (plugins.sh --install pocketbase); __WORKSPACE__ is the workspace it was installed into.
#
# Build a PocketBase app, the open-source back end in one file (its REST API, its realtime, its auth and its dashboard
# at /_/), in containers: the official release binary, checked against the release's checksums, served from a generic
# project at https://<name>.ddev.site with its data in SQLite files of its own. With --install the test data of the step
# pack (the collections posts and categories with their API rules and records, the app settings with the project's mail
# catcher as its mail server); with --add-users its default accounts administrator (a superuser) and member (a record of
# the users collection).

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="pocketbase";
distribution_title="PocketBase";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a ${distribution_title} project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/pocketbase/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/pocketbase/args/arg-pocketbase.sh || exit 1 ;

shift $#;

pocketbase_build ;
