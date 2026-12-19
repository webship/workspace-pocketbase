#!/usr/bin/env bash

# Installed by the PocketBase plugin (plugins.sh --install pocketbase); __WORKSPACE__ is the workspace it was installed into.
#
# The tools of a PocketBase app of this workspace, in its container: what the app is, a command of its own binary, a
# restart, the log, what the test data holds, the tidy-up after a stopped run, and the default accounts.

# Bootstrap.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

distribution_name="pocketbase";

ARGPARSE_DESCRIPTION="The tools of a PocketBase app of __WORKSPACE__: status, the binary's commands, the log, the counts, the tidy-up, the default accounts"
source ${WORKSPACE_SCRIPTS}/plugins/pocketbase/args/arg-pocketbase-cli.sh || exit 1 ;

shift $#;

pocketbase_cli_tool ;
