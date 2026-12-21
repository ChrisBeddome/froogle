package Froogle::Output::Trend;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

use Froogle::Constants ();
use Froogle::Output::Format ();

my $LABEL_WIDTH = 10;
my $COUNT_WIDTH = 7;
my $AMOUNT_WIDTH = 14;
my $BAR_WIDTH = 40;

sub print_report {
    my %report = @_;
    my $line_length = $LABEL_WIDTH + $COUNT_WIDTH + $AMOUNT_WIDTH + 2 + $BAR_WIDTH;

    # The bars are scaled so the biggest month fills the width
    my $largest = 0;
    foreach my $row (@{ $report{rows} }) {
        $largest = $row->{amount} if $row->{amount} > $largest;
    }

    say "";
    say Froogle::Output::Format::formatted_date_range($report{from}, $report{to});
    say $report{description};
    say "";
    say sprintf("%-${LABEL_WIDTH}s%${COUNT_WIDTH}s%${AMOUNT_WIDTH}s", "Month", "Lines", "Amount");
    say "=" x $line_length;
    foreach my $row (@{ $report{rows} }) {
        my $bar = bar($row->{amount}, $largest);
        say format_row(Froogle::Output::Format::format_month($row->{month}), $row->{count}, $row->{amount})
            . ($bar ne "" ? "  $bar" : "");
    }
    say "-" x $line_length;
    say format_row("Total", $report{total}{count}, $report{total}{amount});
    say format_row("Per month", sprintf("%.2f", $report{per_month}{count}), $report{per_month}{amount});
    say "";
}

sub format_row {
    my ($label, $count, $amount) = @_;
    return sprintf("%-${LABEL_WIDTH}s%${COUNT_WIDTH}s", $label, $count)
        . "  " . Froogle::Output::Format::format_currency($amount, $AMOUNT_WIDTH - 2);
}

# A month with any spending gets at least one mark, however small it is next to the
# biggest month
sub bar {
    my ($amount, $largest) = @_;
    return "" unless $amount > 0 && $largest > 0;
    my $length = int($amount / $largest * $BAR_WIDTH + 0.5);
    $length = 1 if $length < 1;
    return "#" x $length;
}

our @EXPORT_OK = qw(print_report);

1;
