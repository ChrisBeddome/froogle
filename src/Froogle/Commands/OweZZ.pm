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
    return qw(from);
}

sub applicable_transaction_types {
    return (Froogle::Constants::TRANSACTION_TYPE_EXPENSE(), Froogle::Constants::TRANSACTION_TYPE_TRANSFER());
}

sub defaults {
    return ();
}

# The balance is the running total of every shared expense and settlement payment.
# By default only the entries since the balance was last zero are shown: the ones
# that make up what is owed now. With --from, the entries from that date are shown
# instead, starting from whatever the balance was just before it
sub run {
    my ($class, $options) = @_;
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

    # The balance after each entry, in cents
    my $balance = 0;
    my $first_shown = 0;
    foreach my $index (0 .. $#entries) {
        $balance += $entries[$index]{change};
        $entries[$index]{balance} = $balance;
        $first_shown = $index + 1 if $balance == 0;
    }

    if (defined $options->{from}) {
        $first_shown = first_entry_on_or_after($options->{from}, @entries);
    }

    my $initial_balance = $first_shown > 0 ? $entries[$first_shown - 1]{balance} : 0;

    my @lines = ();
    foreach my $entry (@entries[$first_shown .. $#entries]) {
        push(@lines, {
            transaction => $entry->{transaction},
            amount => $entry->{change} / 100,
            balance => $entry->{balance} / 100,
        });
    }

    Froogle::Output::OweZZ::print_report(
        from => $options->{from},
        initial_balance => $initial_balance / 100,
        lines => \@lines,
        balance => $balance / 100,
    );
}

# The index of the first entry dated on or after the given date, or the number of
# entries if there are none
sub first_entry_on_or_after {
    my ($date, @entries) = @_;
    foreach my $index (0 .. $#entries) {
        return $index if Froogle::Utils::Date::compare_dates($entries[$index]{transaction}{date}, $date) >= 0;
    }
    return scalar(@entries);
}

our @EXPORT_OK = qw(name run);

1;
