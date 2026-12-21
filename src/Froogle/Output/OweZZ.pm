package Froogle::Output::OweZZ;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

use Froogle::Constants ();
use Froogle::Output::Format ();

# Each line: date, what the line did, details, amount, then the balance after it
sub print_report {
    my %report = @_;
    my $width = Froogle::Constants::CURRENCY_FORMAT_WIDTH();

    say "";
    if ($report{initial_balance} != 0) {
        say format_initial_balance_line($report{from}, $report{initial_balance});
    }
    foreach my $line (@{ $report{lines} }) {
        say format_line($line);
    }
    say " " x amount_column() . "=" x $width;
    my $total_label = ($report{balance} == 0 ? "Settled" : Froogle::Output::Format::who_owe_who_text($report{balance})) . ":";
    say sprintf("%-*s", amount_column(), $total_label) . Froogle::Output::Format::format_currency(abs($report{balance}), $width);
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
    return $transaction->{date} . "  "
        . $label . "  "
        . Froogle::Output::Format::truncate_or_pad($desc, Froogle::Constants::DESCRIPTION_TEXT_WIDTH()) . "  "
        . Froogle::Output::Format::format_currency(abs($amount), Froogle::Constants::CURRENCY_FORMAT_WIDTH()) . "    "
        . balance_text($line->{balance});
}

# What was owed before the first line shown, when that isn't zero
sub format_initial_balance_line {
    my ($date, $balance) = @_;
    return sprintf("%-*s", balance_column(), $date . "  " . " " x label_width() . "  INITIAL BALANCE")
        . balance_text($balance);
}

sub balance_text {
    my $balance = shift;
    my $who = $balance == 0 ? "Settled" : Froogle::Output::Format::who_owe_who_text($balance);
    return sprintf("%-*s", label_width(), $who) . " " . Froogle::Output::Format::format_currency(abs($balance), Froogle::Constants::CURRENCY_FORMAT_WIDTH());
}

# All the labels ("X Owes Y", "X Paid Y") are the same length
sub label_width {
    return length(Froogle::Output::Format::who_owe_who_text(0));
}

# Where the amount starts: after the date, label and details (padded to the width
# truncate_or_pad gives them)
sub amount_column {
    return 10 + 2 + label_width() + 2 + Froogle::Constants::DESCRIPTION_TEXT_WIDTH() + 3 + 2;
}

sub balance_column {
    return amount_column() + Froogle::Constants::CURRENCY_FORMAT_WIDTH() + 4;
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
