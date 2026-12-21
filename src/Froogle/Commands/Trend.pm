package Froogle::Commands::Trend;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::Utils::Data ();
use Froogle::Utils::Date ();
use Froogle::Output::Format ();
use Froogle::Output::Trend ();

sub name {
    return "trend";
}

sub applicable_options {
    return qw(from to necessity category text);
}

sub applicable_transaction_types {
    return (Froogle::Constants::TRANSACTION_TYPE_EXPENSE());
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
        necessity => $options->{necessity},
        category => $options->{category},
        text => $options->{text},
    );

    my (%count_per_month, %amount_per_month);
    foreach my $transaction (@transactions) {
        my $month = Froogle::Utils::Date::month_of($transaction->{date});
        $count_per_month{$month}++;
        $amount_per_month{$month} += $transaction->{amount};
    }

    # Every month in the range, so months without any lines show up as zeros
    my @months = Froogle::Utils::Date::months_between($options->{from}, $options->{to});
    my @rows = ();
    my ($total_count, $total_amount) = (0, 0);
    foreach my $month (@months) {
        my $count = $count_per_month{$month} // 0;
        my $amount = $amount_per_month{$month} // 0;
        push(@rows, { month => $month, count => $count, amount => $amount });
        $total_count += $count;
        $total_amount += $amount;
    }

    Froogle::Output::Trend::print_report(
        from => $options->{from},
        to => $options->{to},
        description => Froogle::Output::Format::spending_filter_description(
            category => $options->{category},
            necessity => $options->{necessity},
            text => $options->{text},
        ),
        rows => \@rows,
        total => { count => $total_count, amount => $total_amount },
        per_month => { count => $total_count / @months, amount => $total_amount / @months },
    );
}

our @EXPORT_OK = qw(name run);

1;
