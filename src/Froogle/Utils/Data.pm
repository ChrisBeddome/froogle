package Froogle::Utils::Data;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::Validators::FileValidator ();
use Froogle::Utils::Date ();
use Froogle::Utils::Formatting ();
use Froogle::UserErrorHandler ();
use Froogle::Output::Errors ();

sub split_line {
    my $line = shift;
    return map { s/^\s+|\s+$//gr } split /;\s*/, $line;
}

# Returns the transactions matching every criterion given. Criteria (all optional):
# types => [transaction types], from => date, to => date (both inclusive),
# necessity => level, category => code, text => text the details contain (ignoring case)
sub get_transactions {
    my %criteria = @_;
    my $data_file_path = Froogle::Constants::DATA_FILE_PATH();
    # A directory opens without error but reads as empty, which would show empty reports
    if (-d $data_file_path) {
        Froogle::UserErrorHandler::raise('NO_DATA_FILE', "$data_file_path: Is a directory");
    }
    open(my $fh, '<', $data_file_path) or Froogle::UserErrorHandler::raise('NO_DATA_FILE', "$data_file_path: $!");

    my ($transactions, $errors) = parse_file($fh);
    close($fh);

    if (@$errors > 0) {
        Froogle::Output::Errors::print_validation_errors(@$errors);
        Froogle::UserErrorHandler::raise("INVALID_DATA");
    }

    return filter_transactions($transactions, %criteria);
}

# Validates and decodes every line in a single pass, splitting each line once
sub parse_file {
    my $fh = shift;
    my (@records, @errors);

    while (my $line = <$fh>) {
        chomp $line;
        next if (line_empty($line));
        my @fields = split_line($line);
        my $error = Froogle::Validators::FileValidator::validate_fields(@fields);
        if ($error) {
            push(@errors, {line => $., message => $error});
            next;
        }
        push @records, decode_fields(@fields);
    }

    return (\@records, \@errors);
}

sub decode_fields {
    my @values = @_;
    my @keys = Froogle::Constants::FILE_KEY_MAPPING();
    my %record;

    @record{@keys} = (undef) x @keys;

    for my $i (0 .. $#keys) {
        if (defined $values[$i] && $values[$i] ne '') {
            $record{$keys[$i]} = $values[$i];
        }
    }

    return \%record;
}

sub filter_transactions {
    my ($transactions, %criteria) = @_;

    my %wanted_types = ();
    if (defined $criteria{types}) {
        foreach my $type (@{ $criteria{types} }) {
            $wanted_types{$type} = 1;
        }
    }

    my @filtered_transactions = ();

    foreach my $transaction (@$transactions) {
        if (defined $criteria{types}) {
            next unless $wanted_types{$transaction->{type}};
        }
        if (defined $criteria{from}) {
            next if Froogle::Utils::Date::compare_dates($transaction->{date}, $criteria{from}) < 0;
        }
        if (defined $criteria{to}) {
            next if Froogle::Utils::Date::compare_dates($transaction->{date}, $criteria{to}) > 0;
        }
        if (defined $criteria{necessity}) {
            next unless defined $transaction->{necessity} && $transaction->{necessity} == $criteria{necessity};
        }
        if (defined $criteria{category}) {
            next unless $transaction->{category} eq $criteria{category};
        }
        if (defined $criteria{text}) {
            next unless details_contain($transaction, $criteria{text});
        }
        push(@filtered_transactions, $transaction);
    }

    return @filtered_transactions;
}

# Whether the transaction's details contain the text, ignoring case. The text is
# matched as it is, not as a pattern. A line without details never matches
sub details_contain {
    my ($transaction, $text) = @_;
    return 0 unless defined $transaction->{desc};
    return index(lc($transaction->{desc}), lc($text)) >= 0 ? 1 : 0;
}

# How much a transaction changes the shared balance, in cents: positive when it adds
# to what the primary user owes the secondary, negative when it takes away. Undef for
# transactions that don't touch the balance. Whole cents keep the running total exact,
# so a balance that has been paid off comes out as exactly zero
sub shared_balance_change_in_cents {
    my $transaction = shift;
    my $type = $transaction->{type};
    my $category = $transaction->{category};

    if ($type eq Froogle::Constants::TRANSACTION_TYPE_EXPENSE()) {
        my $owe_zz = $transaction->{owe_zz};
        return undef unless defined $owe_zz;
        return to_cents($transaction->{amount}) if $owe_zz eq Froogle::Constants::SPECIAL_VALUE_HALF();
        return -to_cents($transaction->{amount}) if $owe_zz eq Froogle::Constants::SPECIAL_VALUE_NEGATIVE_HALF();
        return to_cents($owe_zz);
    }

    if ($type eq Froogle::Constants::TRANSACTION_TYPE_TRANSFER()) {
        return -to_cents($transaction->{amount}) if $category eq Froogle::Constants::CATEGORY_SETTLEMENT_PAID();
        return to_cents($transaction->{amount}) if $category eq Froogle::Constants::CATEGORY_SETTLEMENT_RECEIVED();
    }

    return undef;
}

# Rounds a dollar amount to the nearest cent, as a whole number of cents
sub to_cents {
    my $dollars = shift;
    return 0 + sprintf("%.0f", $dollars * 100);
}

sub total_income_for_transactions {
    my @transactions = @_;
    my $total = 0;
    foreach my $transaction (@transactions) {
        if ($transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_INCOME()) {
            $total += $transaction->{amount};
        }
    }
    return $total;
}

sub line_empty {
    my $line = shift;
    return Froogle::Utils::Formatting::trim($line) eq '';
}


# Totals for the transfers that move money between the bank and assets or the
# emergency cash fund, keyed by category code (PAS, SAS, CWD, CDP). Settlement
# payments (SPD, SRC) aren't included: they only change the zz balance, and the
# shared expenses they pay for were already counted as spending
sub transfer_totals {
    my @transactions = @_;
    my %totals = (
        Froogle::Constants::CATEGORY_PURCHASE_ASSET() => 0,
        Froogle::Constants::CATEGORY_SELL_ASSET() => 0,
        Froogle::Constants::CATEGORY_CASH_WITHDRAWAL() => 0,
        Froogle::Constants::CATEGORY_CASH_DEPOSIT() => 0,
    );
    foreach my $transaction (@transactions) {
        next unless $transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_TRANSFER();
        next unless exists $totals{$transaction->{category}};
        $totals{$transaction->{category}} += $transaction->{amount};
    }
    return %totals;
}

# The first and last dates in the data file, or an empty list when it has no lines
sub transaction_date_range {
    my ($first, $last);
    foreach my $transaction (get_transactions()) {
        my $date = $transaction->{date};
        $first = $date if !defined $first || Froogle::Utils::Date::compare_dates($date, $first) < 0;
        $last = $date if !defined $last || Froogle::Utils::Date::compare_dates($date, $last) > 0;
    }
    return defined $first ? ($first, $last) : ();
}

# Income, spending, savings and transfers for the transactions given, as overview
# shows them. Returns a hash reference with:
#   income, income_per_category (code => amount, only codes with income lines)
#   spending (necessity level => amount, every level), total_spending
#   transfers (as transfer_totals returns them)
#   saved: income minus spending
#   net_transfers: from the bank's side, what came back from assets and the cash
#     fund minus what went out to them, so negative when more went out
#   unallocated: saved plus net_transfers, the savings not moved anywhere yet
sub summarize_transactions {
    my @transactions = @_;
    my %spending = (
        Froogle::Constants::NECESSITY_FRIVOLOUS() => 0,
        Froogle::Constants::NECESSITY_UNNECESSARY() => 0,
        Froogle::Constants::NECESSITY_NECESSARY() => 0
    );
    my $income = 0;
    my %income_per_category;

    foreach my $transaction (@transactions) {
        if ($transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_INCOME()) {
            $income += $transaction->{amount};
            $income_per_category{$transaction->{category}} += $transaction->{amount};
        } elsif ($transaction->{type} eq Froogle::Constants::TRANSACTION_TYPE_EXPENSE()) {
            $spending{$transaction->{necessity}} += $transaction->{amount};
        }
        # Transfers are added up below by transfer_totals
    }

    # Added up in a fixed order: adding the amounts in hash order could round the
    # total differently from run to run
    my $total_spending = 0;
    foreach my $necessity (sort keys %spending) {
        $total_spending += $spending{$necessity};
    }

    my %transfers = transfer_totals(@transactions);
    my $saved = $income - $total_spending;
    my $net_transfers = ($transfers{Froogle::Constants::CATEGORY_SELL_ASSET()} + $transfers{Froogle::Constants::CATEGORY_CASH_DEPOSIT()})
        - ($transfers{Froogle::Constants::CATEGORY_PURCHASE_ASSET()} + $transfers{Froogle::Constants::CATEGORY_CASH_WITHDRAWAL()});

    return {
        income => $income,
        income_per_category => \%income_per_category,
        spending => \%spending,
        total_spending => $total_spending,
        transfers => \%transfers,
        saved => $saved,
        net_transfers => $net_transfers,
        unallocated => $saved + $net_transfers,
    };
}

our @EXPORT_OK = qw(split_line get_transactions details_contain shared_balance_change_in_cents to_cents total_income_for_transactions transfer_totals transaction_date_range summarize_transactions);

1;
