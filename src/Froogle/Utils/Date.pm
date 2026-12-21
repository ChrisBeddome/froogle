package Froogle::Utils::Date;

use strict;
use warnings;

use Exporter 'import';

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

our @EXPORT_OK = qw(validate_date validate_option_date get_today get_start_of_month get_start_of_month_months_ago month_of months_between compare_dates);

1;

