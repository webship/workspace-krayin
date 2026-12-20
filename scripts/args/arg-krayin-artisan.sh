#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The CRM site in this workspace.')
parser.add_argument('-r', '--run',
                    default="_none_",
                    help='An Artisan command and its arguments, run in the web container (about, route:list, queue:work --once ...). Example: --run "about"')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the site\'s own log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the site holds (the accounts, roles, persons, organizations, products, leads, quotes, activities, mails, pipelines ...), to compare test runs.')
parser.add_argument('--tidy',
                    action='store_true',
                    default=False,
                    help='Remove the records a stopped test run left behind (those named "Webship test ...").')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts administrator, manager and sales again (their passwords, roles and group back, enabled).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Disable the default accounts manager and sales (administrator stays: it is the site\'s own).')
ARGEOF
