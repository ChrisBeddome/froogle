package Froogle::Constants;

use strict;
use warnings;

use Exporter 'import';
use Froogle::Utils::File ();
use Froogle::UserErrorHandler ();

sub ENVIRONMENT {
    # Check if we're running from a PAR bundle
    if ($ENV{PAR_TEMP}) {
        my $conf_path = "$ENV{PAR_TEMP}/inc/environment.conf";
        if (-f $conf_path) {
            open my $fh, '<', $conf_path or return 'development';
            my $env = <$fh>;
            close $fh;
            chomp $env if defined $env;
            return $env || 'development';
        }
    }

    # Otherwise (e.g. running from source) use the environment variable, or default to development
    return $ENV{FROOGLE_ENV} || 'development';
}

sub DATA_FILE_PATH {
    my $path = (ENVIRONMENT() eq 'development')
        ? Froogle::Utils::File::path_from_project_root('test/data.txt')
        : $ENV{FROOGLE_DATA_FILE_PATH};

    unless ($path) {
        Froogle::UserErrorHandler::raise('NO_DATA_FILE', "Environment variable FROOGLE_DATA_FILE_PATH is not set");
    }

    return $path;
}

use constant COMMAND_DIRECTORY => Froogle::Utils::File::path_from_application_root('Commands');

use constant FILE_KEY_MAPPING => qw(date type amount category desc necessity owe_zz);

use constant DEFAULT_COMMAND => 'overview';

# Transaction Types
use constant TRANSACTION_TYPE_INCOME => 'IN';
use constant TRANSACTION_TYPE_EXPENSE => 'OUT';
use constant TRANSACTION_TYPE_TRANSFER => 'TRF';
use constant TRANSACTION_TYPES => (TRANSACTION_TYPE_INCOME, TRANSACTION_TYPE_EXPENSE, TRANSACTION_TYPE_TRANSFER);

# Necessity Levels
use constant NECESSITY_FRIVOLOUS => '1';
use constant NECESSITY_UNNECESSARY => '2';
use constant NECESSITY_NECESSARY => '3';

# Special Values
use constant SPECIAL_VALUE_HALF => 'HALF';
use constant SPECIAL_VALUE_NEGATIVE_HALF => '-HALF';

# Category Codes for Transfers
use constant CATEGORY_PURCHASE_ASSET => 'PAS';
use constant CATEGORY_SELL_ASSET => 'SAS';
use constant CATEGORY_CASH_WITHDRAWAL => 'CWD';
use constant CATEGORY_CASH_DEPOSIT => 'CDP';
use constant CATEGORY_SETTLEMENT_PAID => 'SPD';
use constant CATEGORY_SETTLEMENT_RECEIVED => 'SRC';

# Category Codes for Income
use constant CATEGORY_TAX_ADJUSTMENT => 'TAX';

# Formatting Constants
use constant CURRENCY_FORMAT_WIDTH => 10;
use constant CATEGORY_TEXT_WIDTH => 36;
use constant DESCRIPTION_TEXT_WIDTH => 30;
use constant SEPARATOR_LENGTH_STANDARD => 60;
use constant SEPARATOR_LENGTH_CATEGORIES => 98;

# Field Indices (for parsing transaction lines)
use constant FIELD_INDEX_DATE => 0;
use constant FIELD_INDEX_TYPE => 1;
use constant FIELD_INDEX_AMOUNT => 2;
use constant FIELD_INDEX_CATEGORY => 3;
use constant FIELD_INDEX_DESC => 4;
use constant FIELD_INDEX_NECESSITY => 5;
use constant FIELD_INDEX_OWE_ZZ => 6;

# User Names (configurable via environment)
use constant USER_NAME_PRIMARY => ($ENV{FROOGLE_USER_PRIMARY} // 'Chris');
use constant USER_NAME_SECONDARY => ($ENV{FROOGLE_USER_SECONDARY} // 'ZZ');

use constant OUT_CATEGORY_CODES => {
    'GRC' => 'Groceries',
    'DNG' => 'Dining',
    'DRG' => 'Drugs/Alcohol',
    'REC' => 'Recreation/Entertainment/Leisure',
    'HOS' => 'Housing',
    'SRV' => 'Services',
    'HOM' => 'Home',
    'TRP' => 'Transportation',
    'PET' => 'Pets',
    'CLT' => 'Clothing',
    'HLT' => 'Health',
    'SCR' => 'Self Care',
    'GFT' => 'Gifts',
    'CHR' => 'Charity',
    'FAM' => 'Family',
    'IDT' => 'Idiot Tax',
    'SLF' => 'Self Improvement',
    'TOY' => 'Toys/Hobbies',
    'STU' => 'Studio',
    'OTH' => 'Other',
};

use constant IN_CATEGORY_CODES => {
    'SAL' => 'Salary',
    'BON' => 'Bonus',
    'STU' => 'Studio',
    'SEL' => 'Sold Items',
    'TAX' => 'Tax Adjustment',
    'GFT' => 'Gifts',
    'OTH' => 'Other',
};

use constant TRF_CATEGORY_CODES => {
    'PAS' => 'Purchase Asset',
    'SAS' => 'Sell Asset',
    'CWD' => 'Cash Withdrawal',
    'CDP' => 'Cash Deposit',
    'SPD' => 'Settlement Paid',
    'SRC' => 'Settlement Received',
};

use constant COMBINED_CATEGORY_CODES => {
    %{+OUT_CATEGORY_CODES},
    %{+IN_CATEGORY_CODES},
    %{+TRF_CATEGORY_CODES},
};

use constant NECESSITY_CODES => {
    "1" => "Frivolous",
    "2" => "Unnecessary", 
    "3" => "Necessary"
};

our @EXPORT_OK = qw(
    DATA_FILE_PATH
    FILE_KEY_MAPPING
    OUT_CATEGORY_CODES
    IN_CATEGORY_CODES
    TRF_CATEGORY_CODES
    COMBINED_CATEGORY_CODES
    NECESSITY_CODES
    ENVIRONMENT
    TRANSACTION_TYPE_INCOME
    TRANSACTION_TYPE_EXPENSE
    TRANSACTION_TYPE_TRANSFER
    TRANSACTION_TYPES
    NECESSITY_FRIVOLOUS
    NECESSITY_UNNECESSARY
    NECESSITY_NECESSARY
    SPECIAL_VALUE_HALF
    SPECIAL_VALUE_NEGATIVE_HALF
    CATEGORY_PURCHASE_ASSET
    CATEGORY_SELL_ASSET
    CATEGORY_CASH_WITHDRAWAL
    CATEGORY_CASH_DEPOSIT
    CATEGORY_SETTLEMENT_PAID
    CATEGORY_SETTLEMENT_RECEIVED
    CATEGORY_TAX_ADJUSTMENT
    CURRENCY_FORMAT_WIDTH
    CATEGORY_TEXT_WIDTH
    DESCRIPTION_TEXT_WIDTH
    SEPARATOR_LENGTH_STANDARD
    SEPARATOR_LENGTH_CATEGORIES
    FIELD_INDEX_DATE
    FIELD_INDEX_TYPE
    FIELD_INDEX_AMOUNT
    FIELD_INDEX_CATEGORY
    FIELD_INDEX_DESC
    FIELD_INDEX_NECESSITY
    FIELD_INDEX_OWE_ZZ
    USER_NAME_PRIMARY
    USER_NAME_SECONDARY
);

1;
