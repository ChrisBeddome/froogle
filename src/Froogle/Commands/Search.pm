package Froogle::Commands::Search;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::UserErrorHandler ();
use Froogle::Utils::Data ();
use Froogle::Utils::Date ();
use Froogle::Output::Format ();
use Froogle::Output::Search ();

sub name {
    return "search";
}

sub applicable_options {
    return qw(from to necessity category text);
}

sub applicable_transaction_types {
    return (Froogle::Constants::TRANSACTION_TYPE_EXPENSE());
}

# Everything up to today: a habit is easier to see over all the data than over a month
sub defaults {
    return (
        to => Froogle::Utils::Date::get_today(),
    );
}

sub validate_options {
    my %options = @_;
    unless (defined $options{text}) {
        Froogle::UserErrorHandler::raise('INVALID_OPTION', "search needs the text to look for, e.g. froogle search coffee");
    }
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

    my %report = (
        from => $options->{from},
        to => $options->{to},
        description => Froogle::Output::Format::spending_filter_description(
            category => $options->{category},
            necessity => $options->{necessity},
            text => $options->{text},
        ),
        transactions => \@transactions,
    );

    if (@transactions) {
        my ($total, $first, $last) = (0, undef, undef);
        foreach my $transaction (@transactions) {
            $total += $transaction->{amount};
            $first = $transaction->{date} if !defined $first || Froogle::Utils::Date::compare_dates($transaction->{date}, $first) < 0;
            $last = $transaction->{date} if !defined $last || Froogle::Utils::Date::compare_dates($transaction->{date}, $last) > 0;
        }
        # Averaged over the months searched: from --from, or the first match when
        # there's no --from, to --to
        my @months = Froogle::Utils::Date::months_between($options->{from} // $first, $options->{to});
        $report{summary} = {
            count => scalar(@transactions),
            total => $total,
            average => $total / @transactions,
            first => $first,
            last => $last,
            months => \@months,
            count_per_month => @transactions / @months,
            amount_per_month => $total / @months,
        };
    }

    Froogle::Output::Search::print_report(%report);
}

our @EXPORT_OK = qw(name run);

1;
