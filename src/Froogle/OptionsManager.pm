package Froogle::OptionsManager;

use strict;
use warnings;

use Getopt::Long qw(GetOptionsFromArray);
use Exporter 'import';

use Froogle::Constants ();
use Froogle::CommandDispatcher ();
use Froogle::UserErrorHandler ();
use Froogle::Utils::Data ();
use Froogle::Utils::Date ();
use Froogle::Utils::Formatting ();
use Froogle::Utils::Period ();
use Froogle::Validators::OptionsValidator ();

my $command;
my $command_package;
my %options;

sub initialize {
    my $args = shift;
    $command = command_from_args($args);
    $command_package = Froogle::CommandDispatcher::get_package_from_command($command);
    Froogle::UserErrorHandler::raise('COMMAND_NOT_FOUND') unless $command_package;
    %options = options_from_args($args);
    %options = resolve_period(%options);
    %options = combine_with_defaults(%options);
    Froogle::Validators::OptionsValidator::run_validations($command, %options);
}

sub get_options {
    return %options;
}

sub get_command {
    return $command;
}

sub options_from_args {
    my $args = shift;
    my %temp_options = parse_options($args);
    return %temp_options;
}

# --period is shorthand for --from and --to, so it's turned into them before the
# defaults are filled in, and the rest of the program only sees from and to
sub resolve_period {
    my %temp_options = @_;
    my $period = delete $temp_options{period};
    return %temp_options unless defined $period;

    my @applicable_options = $command_package->applicable_options();
    unless ((grep { $_ eq 'from' } @applicable_options) && (grep { $_ eq 'to' } @applicable_options)) {
        Froogle::UserErrorHandler::raise('INVALID_OPTION', "Option 'period' not applicable to '${command}' command");
    }
    if (defined $temp_options{from} || defined $temp_options{to}) {
        Froogle::UserErrorHandler::raise('INVALID_OPTION', "Use --period or --from and --to, not both");
    }

    my ($from, $to) = Froogle::Utils::Period::period_to_range($period,
        today => Froogle::Utils::Date::get_today(),
        data_date_range => \&Froogle::Utils::Data::transaction_date_range,
    );
    unless (defined $from) {
        Froogle::UserErrorHandler::raise('INVALID_OPTION', "Unknown period: $period (e.g. this_month, last_week, last_30_days, feb, feb2025, 2025, all_time; see 'froogle help')");
    }
    # Earlier dates aren't needed, and far enough back they stop being valid dates
    if ($from lt '1900-01-01') {
        Froogle::UserErrorHandler::raise('INVALID_OPTION', "Period starts before 1900: $period");
    }

    $temp_options{from} = $from;
    $temp_options{to} = $to;
    return %temp_options;
}

sub combine_with_defaults {
    my %temp_options = @_;
    my %defaults = $command_package->defaults();
    
    for my $key (keys %defaults) {
        $temp_options{$key} //= $defaults{$key};
    }
    
    return %temp_options;
}

sub parse_options {
    my $args = shift;
    my %options;
    GetOptionsFromArray($args,
        'from|f=s'   => \$options{from},
        'to|t=s'   => \$options{to},
        'necessity|n=i'   => \$options{necessity},
        'category|c=s'   => \$options{category},
        'period|p=s'   => \$options{period}
    ) or Froogle::UserErrorHandler::raise("INVALID_OPTION");

    for my $key (keys %options) {
        delete $options{$key} unless defined $options{$key};
    }

    # Whatever is left isn't an option: the text to look for (search and trend),
    # several words joined with single spaces
    my $text = Froogle::Utils::Formatting::trim(join(' ', @$args));
    $options{text} = $text if $text ne '';

    return %options;
}

sub command_from_args {
    my $args = shift;
    my $command = Froogle::Constants::DEFAULT_COMMAND;
    my $first_arg = shift @$args;

    # If the first argument is not an option (doesn't start with '-'), treat it as a command
    if (defined $first_arg && $first_arg !~ /^-/) {
        $command = $first_arg;
    } else {
        unshift @$args, $first_arg if defined $first_arg;  # Push back the first arg if not a command
    }
    return $command;
}


our @EXPORT_OK = qw(initialize get_options get_command);

1;
