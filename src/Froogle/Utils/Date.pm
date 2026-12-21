package Froogle::Utils::Date;

use strict;
use warnings;

use Exporter 'import';
use Time::Local ();

sub validate_date {
    my ($date) = @_;
    return $date =~ /^\d{4}-\d{2}-\d{2}$/ ? 1 : 0;
}

# Stricter than validate_date: the month must be 01-12 and the day 01-31.
# The day isn't checked against the length of the month, so e.g. 2024-09-31
# still works as an inclusive end of September
sub validate_option_date {
    my ($date) = @_;
    return 0 unless validate_date($date);
    my ($month, $day) = (split /-/, $date)[1, 2];
    return ($month >= 1 && $month <= 12 && $day >= 1 && $day <= 31) ? 1 : 0;
}

sub get_today {
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime(time);
    $year += 1900;
    $mon += 1;
    return sprintf("%04d-%02d-%02d", $year, $mon, $mday);
}

sub get_start_of_month {
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime(time);
    $year += 1900;
    $mon += 1;
    return sprintf("%04d-%02d-01", $year, $mon);
}

# The first day of the month $count months before the current one, e.g. with a
# count of 11 the start of a 12 month range that ends this month
sub get_start_of_month_months_ago {
    my $count = shift;
    my ($sec,$min,$hour,$mday,$mon,$year,$wday,$yday,$isdst) = localtime(time);
    $year += 1900;
    # Months since year 0, with $mon counting from 0
    my $months = $year * 12 + $mon - $count;
    return sprintf("%04d-%02d-01", int($months / 12), $months % 12 + 1);
}

# The YYYY-MM month a YYYY-MM-DD date falls in
sub month_of {
    my $date = shift;
    return substr($date, 0, 7);
}

# Every YYYY-MM month from the one the first date falls in to the one the second
# falls in, both included, in order
sub months_between {
    my ($from, $to) = @_;
    my ($year, $month) = split /-/, month_of($from);
    my ($last_year, $last_month) = split /-/, month_of($to);
    my @months;
    while ($year < $last_year || ($year == $last_year && $month <= $last_month)) {
        push @months, sprintf("%04d-%02d", $year, $month);
        $month++;
        if ($month > 12) {
            $month = 1;
            $year++;
        }
    }
    return @months;
}

# The date a number of days after (or, if negative, before) the given one. Worked out
# at noon UTC, so daylight saving changes can't move it to the wrong day
sub add_days {
    my ($date, $days) = @_;
    my ($year, $month, $day) = split /-/, $date;
    my $time = Time::Local::timegm(0, 0, 12, $day, $month - 1, $year) + $days * 24 * 60 * 60;
    my @parts = gmtime($time);
    return sprintf("%04d-%02d-%02d", $parts[5] + 1900, $parts[4] + 1, $parts[3]);
}

# The same day a number of months later (or earlier), moved back to the last day of
# the month when that month is shorter, e.g. one month before 2026-03-31 is 2026-02-28
sub add_months {
    my ($date, $count) = @_;
    my ($year, $month, $day) = split /-/, $date;
    my $months = $year * 12 + ($month - 1) + $count;
    $year = int($months / 12);
    $month = $months % 12 + 1;
    my $last_day = days_in_month($year, $month);
    return sprintf("%04d-%02d-%02d", $year, $month, $day > $last_day ? $last_day : $day);
}

sub days_in_month {
    my ($year, $month) = @_;
    return 29 if $month == 2 && ($year % 4 == 0 && ($year % 100 != 0 || $year % 400 == 0));
    return (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31)[$month - 1];
}

# The last day of the month the date falls in
sub end_of_month {
    my ($year, $month) = split /-/, shift;
    return sprintf("%04d-%02d-%02d", $year, $month, days_in_month($year, $month));
}

# The Monday on or before the date
sub start_of_week {
    my $date = shift;
    my ($year, $month, $day) = split /-/, $date;
    my $weekday = (gmtime(Time::Local::timegm(0, 0, 12, $day, $month - 1, $year)))[6];  # 0 is Sunday
    return add_days($date, -(($weekday + 6) % 7));
}

# Compares two YYYY-MM-DD dates as numbers with the dashes removed: negative if the
# first is earlier, zero if equal, positive if later. Comparing as numbers rather than
# strings keeps an option value with a trailing newline (which validate_date accepts)
# equal to the same date
sub compare_dates {
    my ($first, $second) = @_;

    my $first_number = $first;
    $first_number =~ s/-//g;

    my $second_number = $second;
    $second_number =~ s/-//g;

    return $first_number <=> $second_number;
}

our @EXPORT_OK = qw(validate_date validate_option_date get_today get_start_of_month get_start_of_month_months_ago month_of months_between add_days add_months days_in_month end_of_month start_of_week compare_dates);

1;

