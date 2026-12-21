package Froogle::Utils::Period;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Utils::Date ();

my @MONTH_NAMES = qw(january february march april may june july august september october november december);
my %MONTH_NUMBERS;
foreach my $index (0 .. $#MONTH_NAMES) {
    $MONTH_NUMBERS{$MONTH_NAMES[$index]} = $index + 1;
    $MONTH_NUMBERS{substr($MONTH_NAMES[$index], 0, 3)} = $index + 1;
}

# Turns a period name into the first and last dates it covers (YYYY-MM-DD, both
# included), relative to today. Returns an empty list for a name it doesn't know.
# Context:
#   today => YYYY-MM-DD
#   data_date_range => sub returning the first and last dates in the data, or an
#     empty list when there are none. Only called for all_time
#
# Periods (any case):
#   today, yesterday
#   this_week, this_month, this_year: from the start of it to today (weeks start on Monday)
#   last_week, last_month, last_year: the whole one before this one
#   last_N_days, last_N_weeks: the N up to and including today, e.g. last_7_days is
#     today and the 6 days before it
#   last_N_months, last_N_years: N whole calendar months (12N for years) up to today,
#     this one included, e.g. last_3_months on Dec 20 is Oct 1 to Dec 20
#   a month: feb or february (this year's), feb2025, feb_2025 or feb-2025
#   a year: 2025
#   all_time: from the first line in the data to the last line or today, whichever is later
sub period_to_range {
    my ($period, %context) = @_;
    my $today = $context{today};
    my $this_year = substr($today, 0, 4);
    $period = lc($period);

    return ($today, $today) if $period eq 'today';
    if ($period eq 'yesterday') {
        my $yesterday = Froogle::Utils::Date::add_days($today, -1);
        return ($yesterday, $yesterday);
    }

    return (Froogle::Utils::Date::start_of_week($today), $today) if $period eq 'this_week';
    return (substr($today, 0, 8) . '01', $today) if $period eq 'this_month';
    return ("$this_year-01-01", $today) if $period eq 'this_year';

    if ($period eq 'last_week') {
        my $start = Froogle::Utils::Date::add_days(Froogle::Utils::Date::start_of_week($today), -7);
        return ($start, Froogle::Utils::Date::add_days($start, 6));
    }
    if ($period eq 'last_month') {
        my $start = Froogle::Utils::Date::add_months(substr($today, 0, 8) . '01', -1);
        return ($start, Froogle::Utils::Date::end_of_month($start));
    }
    if ($period eq 'last_year') {
        my $year = sprintf("%04d", $this_year - 1);
        return ("$year-01-01", "$year-12-31");
    }

    # Up to six digits, so the arithmetic stays in range; anything that reaches back
    # before 1900 is turned down by the caller
    if ($period =~ /^last_(\d{1,6})_(day|week|month|year)s?$/) {
        my ($count, $unit) = ($1, $2);
        return () if $count < 1;
        my $start;
        if ($unit eq 'day') {
            $start = Froogle::Utils::Date::add_days($today, -($count - 1));
        } elsif ($unit eq 'week') {
            $start = Froogle::Utils::Date::add_days($today, -(7 * $count - 1));
        } else {
            # Whole calendar months, this one included, as the months and trend
            # commands count them: a window that started mid-month would give
            # them one month too many, both partial
            my $months = $unit eq 'month' ? $count : 12 * $count;
            $start = Froogle::Utils::Date::add_months(substr($today, 0, 8) . '01', -($months - 1));
        }
        return ($start, $today);
    }

    if ($period eq 'all_time') {
        my ($first, $last) = $context{data_date_range}->();
        return ($today, $today) unless defined $first;
        return ($first, Froogle::Utils::Date::compare_dates($last, $today) > 0 ? $last : $today);
    }

    if ($period =~ /^(\d{4})$/) {
        return ("$1-01-01", "$1-12-31");
    }

    if ($period =~ /^([a-z]+)(?:[_-]?(\d{4}))?$/ && exists $MONTH_NUMBERS{$1}) {
        my $start = sprintf("%04d-%02d-01", $2 // $this_year, $MONTH_NUMBERS{$1});
        return ($start, Froogle::Utils::Date::end_of_month($start));
    }

    return ();
}

our @EXPORT_OK = qw(period_to_range);

1;
