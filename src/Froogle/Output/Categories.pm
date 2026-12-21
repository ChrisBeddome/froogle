package Froogle::Output::Categories;

use strict;
use warnings;

use feature 'say';
use Exporter 'import';

use Froogle::Constants ();
use Froogle::Output::Format ();

sub print_report {
    my %report = @_;

    say "";
    say Froogle::Output::Format::formatted_date_range($report{from}, $report{to});
    say "";
    say "Category                                    Amount    Percentage (spending)    Percentage (income)";
    say "=" x Froogle::Constants::SEPARATOR_LENGTH_CATEGORIES();
    foreach my $row (@{ $report{rows} }) {
        say format_row($row);
    }
    say "-" x Froogle::Constants::SEPARATOR_LENGTH_CATEGORIES();
    say format_row($report{total_row});
    say "";
    foreach my $row (@{ $report{transfer_rows} }) {
        say format_row($row);
    }

    say "";
}

# A row without a percentage of spending (a transfer) leaves that column blank
sub format_row {
    my $row = shift;
    my $category_text = Froogle::Output::Format::truncate_or_pad($row->{name}, Froogle::Constants::CATEGORY_TEXT_WIDTH());
    my $amount_text = Froogle::Output::Format::format_currency($row->{amount}, Froogle::Constants::CURRENCY_FORMAT_WIDTH());
    my $percentage_of_spending_text = defined $row->{percentage_of_spending}
        ? Froogle::Output::Format::format_percentage($row->{percentage_of_spending})
        : " " x length(Froogle::Output::Format::format_percentage(0));
    my $percentage_of_income_text = Froogle::Output::Format::format_percentage($row->{percentage_of_income});
    return $category_text . $amount_text . "                   " . $percentage_of_spending_text . "                " . $percentage_of_income_text;
}

our @EXPORT_OK = qw(print_report);

1;
