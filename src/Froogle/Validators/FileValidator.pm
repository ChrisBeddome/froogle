package Froogle::Validators::FileValidator;

use strict;
use warnings;

use Exporter 'import';

use Froogle::Constants ();
use Froogle::Utils::Date ();

# Takes the fields of a non-empty line, returns an error message if invalid
sub validate_fields {
    my (@fields) = @_;

    my $date_idx = Froogle::Constants::FIELD_INDEX_DATE();
    my $type_idx = Froogle::Constants::FIELD_INDEX_TYPE();
    my $amount_idx = Froogle::Constants::FIELD_INDEX_AMOUNT();

    return "Invalid date format" unless Froogle::Utils::Date::validate_date($fields[$date_idx]);

    # Only a tax adjustment can be negative: a balance owed at filing takes away from income
    my $category = $fields[Froogle::Constants::FIELD_INDEX_CATEGORY()] // '';
    my $can_be_negative = $fields[$type_idx] eq Froogle::Constants::TRANSACTION_TYPE_INCOME()
        && $category eq Froogle::Constants::CATEGORY_TAX_ADJUSTMENT();
    unless ($fields[$amount_idx] =~ ($can_be_negative ? qr/^-?\d+(\.\d+)?$/ : qr/^\d+(\.\d+)?$/)) {
        return $can_be_negative ? "Third field should be a number" : "Third field should be a positive number";
    }

    if ($fields[$type_idx] eq Froogle::Constants::TRANSACTION_TYPE_INCOME()) {
        return validate_income(@fields);
    } elsif ($fields[$type_idx] eq Froogle::Constants::TRANSACTION_TYPE_EXPENSE()) {
        return validate_expense(@fields);
    } elsif ($fields[$type_idx] eq Froogle::Constants::TRANSACTION_TYPE_TRANSFER()) {
        return validate_transfer(@fields);
    }

    return "Invalid transaction type";
}

sub validate_income {
    my (@fields) = @_;
    my $category_idx = Froogle::Constants::FIELD_INDEX_CATEGORY();
    return "Invalid number of fields" unless @fields >= 3 && @fields <= 5;
    return "Invalid category code" unless exists Froogle::Constants::IN_CATEGORY_CODES()->{$fields[$category_idx]};
    return undef;
}

sub validate_expense {
    my (@fields) = @_;

    my $category_idx = Froogle::Constants::FIELD_INDEX_CATEGORY();
    my $necessity_idx = Froogle::Constants::FIELD_INDEX_NECESSITY();
    my $owe_zz_idx = Froogle::Constants::FIELD_INDEX_OWE_ZZ();

    # Lines from before shared balances were kept as a running total had a SETTLED field
    return "Too many fields: the SETTLED field is no longer used, remove it" if @fields == 8;
    return "Invalid number of fields" unless @fields >= 6 && @fields <= 7;
    return "Invalid category code" unless exists Froogle::Constants::OUT_CATEGORY_CODES()->{$fields[$category_idx]};

    my $necessity = $fields[$necessity_idx];
    unless ($necessity eq Froogle::Constants::NECESSITY_FRIVOLOUS() ||
            $necessity eq Froogle::Constants::NECESSITY_UNNECESSARY() ||
            $necessity eq Froogle::Constants::NECESSITY_NECESSARY()) {
        return "Sixth field should be 1, 2, or 3";
    }

    return undef if @fields <= 6;

    my $owe_field = $fields[$owe_zz_idx];
    my $half = Froogle::Constants::SPECIAL_VALUE_HALF();
    my $neg_half = Froogle::Constants::SPECIAL_VALUE_NEGATIVE_HALF();

    if ($owe_field !~ /^-?\d+(\.\d+)?$/ && $owe_field ne $half && $owe_field ne $neg_half) {
        return "Seventh field should be a number, '$half' or '$neg_half'";
    }

    return undef;
}

sub validate_transfer {
    my (@fields) = @_;

    my $category_idx = Froogle::Constants::FIELD_INDEX_CATEGORY();
    return "Invalid number of fields" unless @fields >= 3 && @fields <= 5;
    return "Invalid category code" unless exists Froogle::Constants::TRF_CATEGORY_CODES()->{$fields[$category_idx]};
    return undef;
}

our @EXPORT_OK = qw(validate_fields);

1;
