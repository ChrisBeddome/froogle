package Froogle::Commands::OweZZ;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::Utils::Data ();
use Froogle::Utils::Date ();
use Froogle::Output::OweZZ ();

sub name {
    return "zz";
}

sub applicable_options {
    return qw();
}

sub applicable_transaction_types {
    return (Froogle::Constants::TRANSACTION_TYPE_EXPENSE(), Froogle::Constants::TRANSACTION_TYPE_TRANSFER());
}

sub defaults {
    return ();
}

# The balance is the running total of every shared expense and settlement payment.
# Only the entries since the balance was last zero are shown: the ones that make up
# what is owed now
sub run {
    my @entries = ();
    my @transactions = Froogle::Utils::Data::get_transactions(types => [applicable_transaction_types()]);
    foreach my $position (0 .. $#transactions) {
        my $change = Froogle::Utils::Data::shared_balance_change_in_cents($transactions[$position]);
        next unless defined $change;
        push(@entries, { transaction => $transactions[$position], change => $change, position => $position });
    }

    # In date order, and in file order within a day
    @entries = sort {
        Froogle::Utils::Date::compare_dates($a->{transaction}{date}, $b->{transaction}{date}) || $a->{position} <=> $b->{position}
    } @entries;

    my $balance = 0;
    my $first_shown = 0;
    foreach my $index (0 .. $#entries) {
        $balance += $entries[$index]{change};
        $first_shown = $index + 1 if $balance == 0;
    }

    my @lines = map {
        { transaction => $_->{transaction}, amount => $_->{change} / 100 }
    } @entries[$first_shown .. $#entries];

    Froogle::Output::OweZZ::print_report(
        lines => \@lines,
        balance => $balance / 100,
    );
}

our @EXPORT_OK = qw(name run);

1;
