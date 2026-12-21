package Froogle::Output::Format;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();

sub format_currency {
    my ($dollars, $width) = @_;

    my $formatted_amount = sprintf("%.2f", $dollars);
    # Floating point noise around zero (e.g. income minus equal spending) would
    # otherwise show as -0.00, depending on the order amounts were summed in
    $formatted_amount = '0.00' if $formatted_amount eq '-0.00';

    if (defined $width) {
        my $total_length = $width - 1;  # Subtract 1 for the dollar sign
        return sprintf("\$%${total_length}s", $formatted_amount);
    }

    return "\$" . $formatted_amount;
}

sub who_owe_who_text {
    my $amount = shift;
    my $primary = Froogle::Constants::USER_NAME_PRIMARY();
    my $secondary = Froogle::Constants::USER_NAME_SECONDARY();
    return $amount >= 0 ? "$primary Owes $secondary" : "$secondary Owes $primary";
}

sub truncate_or_pad {
    my ($input, $length, $pad_left) = @_;
     if (length($input) > $length) {
        $input = substr($input, 0, $length) . '...';
    }
    $length += 3; #for ellipsis
    return $pad_left ? sprintf("%${length}s", $input) : sprintf("%-${length}s", $input);
}

sub format_percentage {
    my ($number) = @_;

    # Right-aligned to the width of "100.00%", so negative transfer shares line up too
    my $formatted = sprintf("%.2f%%", $number);
    $formatted = '0.00%' if $formatted eq '-0.00%';
    return sprintf("%7s", $formatted);
}

sub formatted_date_range {
    my ($from, $to) = @_;
    return format_date($from) . " - " . format_date($to);
}

my @MONTH_NAMES = qw(Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec);

sub format_date {
    my $date = shift;
    return $MONTH_NAMES[substr($date, 5, 2) - 1] . " " . substr($date, 8, 2) . " " . substr($date, 0, 4);
}

# A YYYY-MM month as e.g. "Dec 2026"
sub format_month {
    my $month = shift;
    return $MONTH_NAMES[substr($month, 5, 2) - 1] . " " . substr($month, 0, 4);
}

# Describes the expense lines picked by a category code, necessity level and text,
# any of which can be undef, e.g. 'Spending: Dining (DNG), Unnecessary, details containing "coffee"'
sub spending_filter_description {
    my %filters = @_;
    my @parts = ();
    if (defined $filters{category}) {
        push(@parts, Froogle::Constants::OUT_CATEGORY_CODES()->{$filters{category}} . " ($filters{category})");
    }
    if (defined $filters{necessity}) {
        push(@parts, Froogle::Constants::NECESSITY_CODES()->{$filters{necessity}});
    }
    if (defined $filters{text}) {
        push(@parts, "details containing \"$filters{text}\"");
    }
    return "Spending: " . (@parts ? join(", ", @parts) : "all lines");
}

our @EXPORT_OK = qw(format_currency who_owe_who_text truncate_or_pad format_percentage formatted_date_range format_date format_month spending_filter_description);

1;
