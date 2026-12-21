package Froogle::Commands::Overview;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::Utils::Data ();
use Froogle::Utils::Date ();
use Froogle::Output::Overview ();

sub name {
    return "overview";
}

sub applicable_options {
    return qw(from to);
}

sub applicable_transaction_types {
    return Froogle::Constants::TRANSACTION_TYPES();
}

sub defaults {
    return (
        to => Froogle::Utils::Date::get_today(),
        from => Froogle::Utils::Date::get_start_of_month()
    );
}

sub run {
    my ($class, $options) = @_;
    my %spending = (
        Froogle::Constants::NECESSITY_FRIVOLOUS() => 0,
        Froogle::Constants::NECESSITY_UNNECESSARY() => 0,
        Froogle::Constants::NECESSITY_NECESSARY() => 0
    );
    my $income = 0;
    my %income_per_category;

    my @transactions = Froogle::Utils::Data::get_transactions(
        types => [applicable_transaction_types()],
        from => $options->{from},
        to => $options->{to},
    );

    foreach my $transaction (@transactions) {
        if ($transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_INCOME()) {
            $income += $transaction->{amount};
            $income_per_category{$transaction->{category}} += $transaction->{amount};
        } elsif ($transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_TRANSFER()) {
            # Added up below by transfer_totals
            next;
        } else {
            $spending{$transaction->{necessity}} += $transaction->{amount};
        }
    }

    # Added up in a fixed order: adding the amounts in hash order could round the
    # total differently from run to run
    my $total_spending = 0;
    foreach my $necessity (sort keys %spending) {
        $total_spending += $spending{$necessity};
    }

    # Only categories with income in the range, largest first; equal amounts are
    # ordered by name, so the output doesn't vary between runs
    my $income_names = Froogle::Constants::IN_CATEGORY_CODES();
    my @income_by_category = map { +{ name => $income_names->{$_}, amount => $income_per_category{$_} } }
        sort {
            $income_per_category{$b} <=> $income_per_category{$a} || $income_names->{$a} cmp $income_names->{$b}
        } keys %income_per_category;

    my %transfers = Froogle::Utils::Data::transfer_totals(@transactions);
    my $pas_transfers = $transfers{Froogle::Constants::CATEGORY_PURCHASE_ASSET()};
    my $sas_transfers = $transfers{Froogle::Constants::CATEGORY_SELL_ASSET()};
    my $cash_withdrawals = $transfers{Froogle::Constants::CATEGORY_CASH_WITHDRAWAL()};
    my $cash_deposits = $transfers{Froogle::Constants::CATEGORY_CASH_DEPOSIT()};

    my $saved = $income - $total_spending;
    # From the bank's side: what came back minus what went out (into assets or the
    # emergency cash fund), so negative when more went out
    my $net_transfers = ($sas_transfers + $cash_deposits) - ($pas_transfers + $cash_withdrawals);

    Froogle::Output::Overview::print_report(
        from => $options->{from},
        to => $options->{to},
        income => $income,
        income_by_category => \@income_by_category,
        purchase_assets => $pas_transfers,
        sell_assets => $sas_transfers,
        cash_withdrawals => $cash_withdrawals,
        cash_deposits => $cash_deposits,
        net_transfers => $net_transfers,
        necessary_spending => $spending{Froogle::Constants::NECESSITY_NECESSARY()},
        unnecessary_spending => $spending{Froogle::Constants::NECESSITY_UNNECESSARY()},
        frivolous_spending => $spending{Froogle::Constants::NECESSITY_FRIVOLOUS()},
        total_spending => $total_spending,
        saved => $saved,
        # Savings still sitting in the bank rather than moved somewhere: aim for zero
        unallocated => $saved + $net_transfers,
    );
}

our @EXPORT_OK = qw(name run);

1;
