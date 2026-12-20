#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the site with the CRM\'s own installer, in production mode, and add the test data of the step pack: the roles Sales Manager and Sales, the group Sales Team, two made-up organizations, three persons, three products and three leads on the default pipeline. Without it the release as it comes, its web installer waiting.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default accounts administrator, manager and sales (each its role, @example.com, the workspace\'s shared password). What the test scenarios sign in as.')
parser.add_argument('-v', '--krayin-version',
                    default="",
                    help='The release from the package registry, 2.2.8 (the one the step pack is proven on) by default. Example: --krayin-version 2.2.8')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the sign-in page in a browser when the site is ready.')
ARGEOF
