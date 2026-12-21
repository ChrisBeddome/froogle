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
    say "   overview:  Displays income, spending, savings and transfers for the specified date range (the default command)";
    say "   list:      Lists all spending transactions for the specified date range";
    say "   details:   Lists all spending transactions for the specified date range with additional details";
    say "   zz:        Displays the balance owed on shared transactions, with the lines since it was last zero (or from --from) and the balance after each";
    say "   cats:      Displays spending per category for the specified date range, as a share of spending and of income,";
    say "              then what went to assets and the cash fund, and what is unallocated, as a share of income";
    say "   months:    Displays income, spending, saved, net transfers, unallocated and the savings rate for each month";
    say "   trend:     Displays spending per month with a bar for each, for all spending or the lines picked by";
    say "              --category, --necessity and the text";
    say "   search:    Lists the spending lines whose details contain the text, with the count, total and averages";
    say "   help:      Displays this message";
    say "";
    say "Options: ";
    say "";
    say "   -f, --from:      First day of the date range, YYYY-MM-DD (default: start of the current month, see below for others)";
    say "   -t, --to:        Last day of the date range, YYYY-MM-DD (default: today)";
    say "   -n, --necessity: Filter transactions by necessity (1 = frivolous, 2 = unnecessary, 3 = necessary)";
    say "   -c, --category:  Filter transactions by expense category code";
    say "   -p, --period:    A named date range instead of --from and --to, e.g. this_month, last_30_days, feb2025 (see below)";
    say "";
    say "   --from and --to work with overview, list, details, cats, months, trend and search, and --from with zz.";
    say "   --necessity and --category work with list, details, trend and search";
    say "   --from defaults: months and trend show the last 12 months, search everything up to --to, zz since the balance was last zero";
    say "";
    say "   trend and search also take text to look for in DETAILS, ignoring case: whatever follows the command that isn't an option";
    say "";
    say "Periods (--period works with every command that takes both --from and --to, so not zz, and can't be used with them): ";
    say "";
    say "   today, yesterday";
    say "   this_week, this_month, this_year:       from the start of it to today (weeks start on Monday)";
    say "   last_week, last_month, last_year:       the whole one before this one";
    say "   last_N_days, last_N_weeks:              the N up to and including today, e.g. last_7_days is today and the 6 days before";
    say "   last_N_months, last_N_years:            N calendar months (12N for years) to today, this one included, e.g. last_3_months";
    say "                                           in December is October 1 to today";
    say "   feb or february, feb2025:               a whole month, this year's unless a year is given (feb_2025 and feb-2025 work too)";
    say "   2025:                                   a whole year";
    say "   all_time:                               from the first line in the data file to today (or the last line, if later)";
    say "";
    say "Data file format: ";
    say "";
    say "   One transaction per line, fields separated by ';'";
    say "";
    say "   DATE ; TYPE ; AMOUNT ; CATEGORY ; DETAILS ; NECESSITY ; OWE ZZ";
    say "";
    say "   DATE:       YYYY-MM-DD";
    say "   TYPE:       IN (income), OUT (expense) or TRF (transfer)";
    say "   AMOUNT:     a number, 0 or more, e.g. 54.66. IN TAX lines can be negative (a balance owed)";
    say "   CATEGORY:   a category code for the line's type, see below";
    say "   DETAILS:    optional free text";
    say "   NECESSITY:  OUT only, 1, 2 or 3 (see --necessity)";
    say "   OWE ZZ:     OUT only, optional. Positive if $primary owes $secondary, negative if $secondary owes $primary.";
    say "               For a 50/50 split, HALF ($primary owes) or -HALF ($secondary owes): the whole AMOUNT is owed";
    say "";
    say "   IN and TRF lines end after DETAILS";
    say "   Record paying back shared expenses as TRF lines: SPD when $primary pays, SRC when $secondary pays";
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
    say "   show shared expenses and payments since 1 October 2026, starting from what was owed then: ";
    say "       => froogle zz -f 2026-10-01";
    say "";
    say "   show income, spending and savings for each month of 2025: ";
    say "       => froogle months -f 2025-01-01 -t 2025-12-31";
    say "";
    say "   show dining spending for each of the last 12 months: ";
    say "       => froogle trend -c DNG";
    say "";
    say "   list every spending line mentioning coffee, with how much and how often: ";
    say "       => froogle search coffee";
    say "";
    say "   show spending per category for last month: ";
    say "       => froogle cats -p last_month";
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
