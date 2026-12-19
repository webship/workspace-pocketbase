#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Add the test data of the step pack (the collections posts and categories with their API rules and records, the app settings with the mail catcher as its mail server) and its site script. Without it the app as it comes, with no superuser yet.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, make the default accounts: administrator (a superuser) and member (a record of the users collection), each @example.com with the workspace\'s shared password. What the test scenarios log in as.')
parser.add_argument('-v', '--pb-version',
                    default="",
                    help='The release of the back end, 0.40.6 (the current one) by default. Example: --pb-version 0.40.6')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the dashboard in a browser when it is ready.')
ARGEOF
