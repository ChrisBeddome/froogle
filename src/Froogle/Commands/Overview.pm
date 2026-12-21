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
    my @transactions = Froogle::Utils::Data::get_transactions(
        types => [applicable_transaction_types()],
        from => $options->{from},
        to => $options->{to},
    );
    my $summary = Froogle::Utils::Data::summarize_transactions(@transactions);
    my %income_per_category = %{ $summary->{income_per_category} };
    my %spending = %{ $summary->{spending} };
    my %transfers = %{ $summary->{transfers} };

    # Only categories with income in the range, largest first; equal amounts are
    # ordered by name, so the output doesn't vary between runs
    my $income_names = Froogle::Constants::IN_CATEGORY_CODES();
    my @income_by_category = map { +{ name => $income_names->{$_}, amount => $income_per_category{$_} } }
        sort {
            $income_per_category{$b} <=> $income_per_category{$a} || $income_names->{$a} cmp $income_names->{$b}
        } keys %income_per_category;

    Froogle::Output::Overview::print_report(
        from => $options->{from},
        to => $options->{to},
        income => $summary->{income},
        income_by_category => \@income_by_category,
        purchase_assets => $transfers{Froogle::Constants::CATEGORY_PURCHASE_ASSET()},
        sell_assets => $transfers{Froogle::Constants::CATEGORY_SELL_ASSET()},
        cash_withdrawals => $transfers{Froogle::Constants::CATEGORY_CASH_WITHDRAWAL()},
        cash_deposits => $transfers{Froogle::Constants::CATEGORY_CASH_DEPOSIT()},
        net_transfers => $summary->{net_transfers},
        necessary_spending => $spending{Froogle::Constants::NECESSITY_NECESSARY()},
        unnecessary_spending => $spending{Froogle::Constants::NECESSITY_UNNECESSARY()},
        frivolous_spending => $spending{Froogle::Constants::NECESSITY_FRIVOLOUS()},
        total_spending => $summary->{total_spending},
        saved => $summary->{saved},
        # Savings still sitting in the bank rather than moved somewhere: aim for zero
        unallocated => $summary->{unallocated},
    );
}

our @EXPORT_OK = qw(name run);

1;
