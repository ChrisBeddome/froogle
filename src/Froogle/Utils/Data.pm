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
# necessity => level, category => code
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
        push(@filtered_transactions, $transaction);
    }

    return @filtered_transactions;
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

our @EXPORT_OK = qw(split_line get_transactions shared_balance_change_in_cents to_cents total_income_for_transactions transfer_totals);

1;
