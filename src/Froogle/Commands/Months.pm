package Froogle::Commands::Months;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::Utils::Data ();
use Froogle::Utils::Date ();
use Froogle::Output::Months ();

sub name {
    return "months";
}

sub applicable_options {
    return qw(from to);
}

sub applicable_transaction_types {
    return Froogle::Constants::TRANSACTION_TYPES();
}

# The last 12 months, this one included
sub defaults {
    return (
        to => Froogle::Utils::Date::get_today(),
        from => Froogle::Utils::Date::get_start_of_month_months_ago(11)
    );
}

sub run {
    my ($class, $options) = @_;
    my @transactions = Froogle::Utils::Data::get_transactions(
        types => [applicable_transaction_types()],
        from => $options->{from},
        to => $options->{to},
    );

    my %transactions_per_month;
    foreach my $transaction (@transactions) {
        push(@{ $transactions_per_month{Froogle::Utils::Date::month_of($transaction->{date})} }, $transaction);
    }

    # Every month in the range, so months without any lines show up as zeros
    my @rows = ();
    foreach my $month (Froogle::Utils::Date::months_between($options->{from}, $options->{to})) {
        my @month_transactions = @{ $transactions_per_month{$month} // [] };
        push(@rows, summary_row($month, Froogle::Utils::Data::summarize_transactions(@month_transactions)));
    }

    # Worked out from all the lines at once rather than by adding up the rows, so it
    # matches overview for the same range
    my $total_row = summary_row(undef, Froogle::Utils::Data::summarize_transactions(@transactions));

    Froogle::Output::Months::print_report(
        from => $options->{from},
        to => $options->{to},
        rows => \@rows,
        total_row => $total_row,
    );
}

# The savings rate is undef when there's no income to save from
sub summary_row {
    my ($month, $summary) = @_;
    return {
        month => $month,
        income => $summary->{income},
        spending => $summary->{total_spending},
        saved => $summary->{saved},
        net_transfers => $summary->{net_transfers},
        unallocated => $summary->{unallocated},
        savings_rate => $summary->{income} > 0 ? $summary->{saved} / $summary->{income} * 100 : undef,
    };
}

our @EXPORT_OK = qw(name run);

1;
