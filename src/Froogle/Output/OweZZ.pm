package Froogle::Output::OweZZ;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

use Froogle::Constants ();
use Froogle::Output::Format ();

sub print_report {
    my %report = @_;

    say "";
    foreach my $line (@{ $report{lines} }) {
        say format_line($line);
    }
    say "                                                                ==============";
    say Froogle::Output::Format::who_owe_who_text($report{balance}) . ":                                                      " . Froogle::Output::Format::format_currency(abs($report{balance}), Froogle::Constants::CURRENCY_FORMAT_WIDTH());
    say "";
}

sub format_line {
    my $line = shift;
    my $transaction = $line->{transaction};
    my $desc = $transaction->{'desc'} // Froogle::Constants::COMBINED_CATEGORY_CODES()->{$transaction->{'category'}};
    my $amount = $line->{amount};
    my $label = $transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_TRANSFER()
        ? who_paid_who_text($transaction->{category})
        : Froogle::Output::Format::who_owe_who_text($amount);
    return $label . "         " . Froogle::Output::Format::truncate_or_pad($desc, Froogle::Constants::DESCRIPTION_TEXT_WIDTH()) . "             " . Froogle::Output::Format::format_currency(abs($amount), Froogle::Constants::CURRENCY_FORMAT_WIDTH());
}

# Same length as who_owe_who_text, so the columns line up
sub who_paid_who_text {
    my $category = shift;
    my $primary = Froogle::Constants::USER_NAME_PRIMARY();
    my $secondary = Froogle::Constants::USER_NAME_SECONDARY();
    return $category eq Froogle::Constants::CATEGORY_SETTLEMENT_PAID() ? "$primary Paid $secondary" : "$secondary Paid $primary";
}

our @EXPORT_OK = qw(print_report);

1;
