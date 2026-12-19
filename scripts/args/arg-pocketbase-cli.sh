#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The PocketBase project in this workspace.')
parser.add_argument('-p', '--pocketbase',
                    default="_none_",
                    help='A command of the back end\'s own binary in the web container, with its arguments (its data and migrations folders are added). A value that starts with a dash is joined to the flag with =. Example: --pocketbase "migrate collections"')
parser.add_argument('-r', '--restart',
                    action='store_true',
                    default=False,
                    help='Start the app again.')
parser.add_argument('--logs',
                    action='store_true',
                    default=False,
                    help='Show the end of the web container\'s log.')
parser.add_argument('--counts',
                    action='store_true',
                    default=False,
                    help='Say what the app holds (the accounts and the records of each collection of the test data), to compare test runs.')
parser.add_argument('-t', '--tidy',
                    action='store_true',
                    default=False,
                    help='Remove the records a stopped test run may leave (named "Webship test ...").')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Make the default accounts administrator and member again (their passwords back).')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Remove the default accounts from the app.')
ARGEOF
