#!/usr/bin/env bash

# workspace-name: Krayin CRM (a sales CRM, with the test data)

# Installed by the Krayin CRM plugin (plugins.sh --install krayin); __WORKSPACE__ is the workspace it was installed
# into.
#
# Build a CRM site in containers: the release of Krayin CRM from the package registry (Composer), in a project of type
# laravel served by nginx at https://<name>.ddev.site. With --install its own installer, the site in production mode
# and the test data of the step pack (made-up organizations, persons, products and leads, a role and a group); with
# --add-users its default accounts administrator, manager and sales in their roles.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="krayin";
distribution_title="Krayin CRM";
distribution_webroot="public";

ARGPARSE_DESCRIPTION="Build a Krayin CRM site in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/krayin/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/krayin/args/arg-krayin.sh || exit 1 ;

shift $#;

krayin_build ;
