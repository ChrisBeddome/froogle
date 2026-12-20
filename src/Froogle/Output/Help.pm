package Froogle::Output::Help;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

sub print_help {
    my %help = @_;
    my $primary = $help{primary_user};
    my $secondary = $help{secondary_user};

    say "";
    say "Commands: ";
    say "";
    say "   overview:  Displays a summary of income, transfers and spending for the specified date range (the default command)";
    say "   list:      Lists all spending transactions for the specified date range";
    say "   details:   Lists all spending transactions for the specified date range with additional details";
    say "   zz:        Displays a summary of money owed on unsettled shared transactions, from all dates";
    say "   cats:      Displays spending per category for the specified date range, as a share of spending and of income";
    say "   settle:    Marks all outstanding shared transactions as settled, after asking (saves a backup to <data file>.bak)";
    say "   help:      Displays this message";
    say "";
    say "Options: ";
    say "";
    say "   -f, --from:      First day of the date range, YYYY-MM-DD (default: start of the current month)";
    say "   -t, --to:        Last day of the date range, YYYY-MM-DD (default: today)";
    say "   -n, --necessity: Filter transactions by necessity (1 = frivolous, 2 = unnecessary, 3 = necessary)";
    say "   -c, --category:  Filter transactions by expense category code";
    say "";
    say "   --from and --to work with overview, list, details and cats. --necessity and --category work with list and details";
    say "";
    say "Data file format: ";
    say "";
    say "   One transaction per line, fields separated by ';'";
    say "";
    say "   DATE ; TYPE ; AMOUNT ; CATEGORY ; DETAILS ; NECESSITY ; OWE ZZ ; SETTLED";
    say "";
    say "   DATE:       YYYY-MM-DD";
    say "   TYPE:       IN (income), OUT (expense) or TRF (transfer)";
    say "   AMOUNT:     a number, 0 or more, e.g. 54.66";
    say "   CATEGORY:   a category code for the line's type, see below";
    say "   DETAILS:    optional free text";
    say "   NECESSITY:  OUT only, 1, 2 or 3 (see --necessity)";
    say "   OWE ZZ:     OUT only, optional. Positive if $primary owes $secondary, negative if $secondary owes $primary.";
    say "               For a 50/50 split, HALF ($primary owes) or -HALF ($secondary owes): the whole AMOUNT is owed";
    say "   SETTLED:    OUT only, 0 or 1, required when OWE ZZ is set";
    say "";
    say "   IN and TRF lines end after DETAILS";
    say "";
    say "Category codes: ";
    say "";
    say "   Income: ";
    print_categories($help{income_categories});
    say "";
    say "   Expenses: ";
    print_categories($help{expense_categories});
    say "";
    say "   Transfers: ";
    print_categories($help{transfer_categories});
    say "";
    say "Environment: ";
    say "";
    say "   FROOGLE_DATA_FILE_PATH:  Path to the data file (required)";
    say "   FROOGLE_USER_PRIMARY:    Your name, for shared transactions (now: $primary)";
    say "   FROOGLE_USER_SECONDARY:  The name of the person you share with (now: $secondary)";
    say "";
    say "Examples: ";
    say "";
    say "   list all spending for the month of January 2021: ";
    say "       => froogle list -f 2021-01-01 -t 2021-01-31";
    say "";
    say "   list all spending for the month of January 2021 in the 'Groceries' category: ";
    say "       => froogle list -f 2021-01-01 -t 2021-01-31 -c GRC";
    say "";
    say "   list all details of spending for the current month that is 'necessary': ";
    say "       => froogle details -n 3";
    say "";
}

sub print_categories {
    my $categories = shift;
    for my $code (sort keys %$categories) {
        say "       $code: $categories->{$code}";
    }
}

our @EXPORT_OK = qw(print_help);

1;
