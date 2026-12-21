package Froogle::Output::Months;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

use Froogle::Constants ();
use Froogle::Output::Format ();

my $MONTH_WIDTH = 8;
my $AMOUNT_WIDTH = 15;
my $RATE_WIDTH = 10;
my @AMOUNT_COLUMNS = (
    [income => "Income"],
    [spending => "Spending"],
    [saved => "Saved"],
    [net_transfers => "Net Transfers"],
    [unallocated => "Unallocated"],
);

sub print_report {
    my %report = @_;
    my $line_length = $MONTH_WIDTH + $AMOUNT_WIDTH * @AMOUNT_COLUMNS + $RATE_WIDTH;

    say "";
    say Froogle::Output::Format::formatted_date_range($report{from}, $report{to});
    say "";
    say sprintf("%-${MONTH_WIDTH}s", "Month")
        . join("", map { sprintf("%${AMOUNT_WIDTH}s", $_->[1]) } @AMOUNT_COLUMNS)
        . sprintf("%${RATE_WIDTH}s", "Saved %");
    say "=" x $line_length;
    foreach my $row (@{ $report{rows} }) {
        say format_row(Froogle::Output::Format::format_month($row->{month}), $row);
    }
    say "-" x $line_length;
    say format_row("Total", $report{total_row});
    say "";
}

sub format_row {
    my ($label, $row) = @_;
    my $text = sprintf("%-${MONTH_WIDTH}s", $label);
    foreach my $column (@AMOUNT_COLUMNS) {
        # Each amount gets two spaces before it, so the headers don't run together
        $text .= "  " . Froogle::Output::Format::format_currency($row->{$column->[0]}, $AMOUNT_WIDTH - 2);
    }
    my $rate_text = defined $row->{savings_rate}
        ? Froogle::Output::Format::format_percentage($row->{savings_rate})
        : "-";
    return $text . sprintf("%${RATE_WIDTH}s", $rate_text);
}

our @EXPORT_OK = qw(print_report);

1;
