package Froogle::Output::Search;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

use Froogle::Constants ();
use Froogle::Output::Format ();

sub print_report {
    my %report = @_;

    say "";
    say defined $report{from}
        ? Froogle::Output::Format::formatted_date_range($report{from}, $report{to})
        : "Everything up to " . Froogle::Output::Format::format_date($report{to});
    say $report{description};
    say "";

    unless ($report{summary}) {
        say "No matching lines";
        say "";
        return;
    }

    foreach my $transaction (@{ $report{transactions} }) {
        say format_transaction($transaction);
    }

    my $summary = $report{summary};
    my @months = @{ $summary->{months} };
    my $width = Froogle::Constants::CURRENCY_FORMAT_WIDTH();
    say "";
    say sprintf("Lines:    %${width}s   %.2f a month", $summary->{count}, $summary->{count_per_month});
    say "Total:    " . Froogle::Output::Format::format_currency($summary->{total}, $width)
        . "   " . Froogle::Output::Format::format_currency($summary->{amount_per_month}) . " a month";
    say "Average:  " . Froogle::Output::Format::format_currency($summary->{average}, $width) . "   a line";
    my $month_range = Froogle::Output::Format::format_month($months[0]);
    $month_range .= " - " . Froogle::Output::Format::format_month($months[-1]) if @months > 1;
    say sprintf("Months:   %${width}s   %s", scalar(@months), $month_range);
    say sprintf("First:    %${width}s", $summary->{first});
    say sprintf("Last:     %${width}s", $summary->{last});
    say "";
}

sub format_transaction {
    my $transaction = shift;
    my $amount = Froogle::Output::Format::format_currency($transaction->{amount}, Froogle::Constants::CURRENCY_FORMAT_WIDTH());
    return "$transaction->{date}  $transaction->{category}  $amount  $transaction->{desc}";
}

our @EXPORT_OK = qw(print_report);

1;
