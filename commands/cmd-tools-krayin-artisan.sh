#!/usr/bin/env bash

# Installed by the Krayin CRM plugin (plugins.sh --install krayin); __WORKSPACE__ is the workspace it was installed
# into.
#
# Artisan and the run of one CRM site of this workspace, in its containers: say what the site is, run an Artisan
# command, show its log, say what the site holds, remove what a stopped test run left, add or cancel the default
# accounts. Nothing here runs on the host.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="krayin";

ARGPARSE_DESCRIPTION="Run Artisan for a CRM site of __WORKSPACE__: status, a command, its log, what it holds, a tidy-up, the default accounts"
# The args file comes with the plugin: core/scripts/plugins/krayin/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/krayin/args/arg-krayin-artisan.sh || exit 1 ;

shift $#;

krayin_artisan_tool ;
