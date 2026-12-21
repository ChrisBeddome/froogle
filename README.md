# froogle
Analytics for personal finances

## Usage ##

set ENV variable `FROOGLE_DATA_FILE_PATH` to a text file that adheres to the below format

optionally set `FROOGLE_USER_PRIMARY` and `FROOGLE_USER_SECONDARY` to the two names used for shared expenses (defaults: `Chris` and `ZZ`)

run `froogle help` to view commands, options and category codes. `froogle` with no command runs `overview` for the current month

### Commands

- `overview`: income, spending, savings and transfers for a date range (the default command)
- `list`: spending lines for a date range, one per line
- `details`: the same lines with date, amount, category, description and necessity each on their own line
- `cats`: spending per expense category, as a share of spending and of income, then the total and where the rest of the income went: net to assets (PAS - SAS), net to the emergency cash fund (CWD - CDP) and Unallocated (the same as `overview`'s), as a share of income
- `zz`: what Chris and ZZ owe each other, see [Shared expenses](#shared-expenses)
- `months`: one row per month with income, spending, Saved, Net Transfers, Unallocated and the savings rate, then a total for the range, see [Analytics](#analytics)
- `trend`: spending per month, with a text bar for each, for all spending or the lines picked by a category, necessity or text
- `search`: the spending lines whose details contain some text, with the count, total, average and how much and how often per month
- `help`: commands, options, the data format and category codes

`-f`/`--from` and `-t`/`--to` (YYYY-MM-DD) set the date range for `overview`, `list`, `details`, `cats`, `months`, `trend` and `search`, ending today by default. It starts at the start of the current month by default, except that `months` and `trend` show the last 12 months (this one included) and `search` looks at everything up to `--to`. `zz` takes `-f` only. `list`, `details`, `trend` and `search` can also be filtered with `-n`/`--necessity` (1, 2 or 3) and `-c`/`--category` (an expense code).

Instead of `-f` and `-t`, `-p`/`--period` takes a named range, e.g. `froogle cats -p last_month` or `froogle months -p 2025`. It works with every command that takes both `--from` and `--to` (so not `zz`), and can't be combined with them. Periods (any case):

- `today`, `yesterday`
- `this_week`, `this_month`, `this_year`: from the start of it to today. Weeks start on Monday.
- `last_week`, `last_month`, `last_year`: the whole week, month or year before this one.
- `last_N_days`, `last_N_weeks`: the N up to and including today, e.g. `last_7_days` is today and the 6 days before it.
- `last_N_months`, `last_N_years`: N whole calendar months (12N for years) up to today, this one included, the way `months` and `trend` count "the last 12 months". E.g. `last_3_months` on Dec 20 is Oct 1 to Dec 20, so `months -p last_3_months` shows exactly 3 rows.
- `feb` or `february`: that whole month this year. `feb2025` (or `feb_2025`, `feb-2025`): that month in 2025.
- `2025`: that whole year.
- `all_time`: from the first line in the data file to today, or to the last line if it's later.

`trend` and `search` take text to look for in DETAILS: whatever follows the command that isn't an option, e.g. `froogle search tim hortons -f 2026-01-01`.

### Running from source

`perl src/run.pl` runs in development mode: it reads `test/data.txt`, ignores `FROOGLE_DATA_FILE_PATH`, and prints a stack trace with errors. Set `FROOGLE_ENV=production` to read `FROOGLE_DATA_FILE_PATH` instead. The bundled binary always runs in production mode.

## Data Format

One transaction per line, fields separated by `;` (spaces around the separators are optional, blank lines are ignored):

**DATE** ; **TYPE** ; **AMOUNT** ; **CATEGORY** ; **DETAILS** ; **NECESSITY** ; **OWE ZZ**

`IN` and `TRF` lines only have the first five fields. **NECESSITY** and **OWE ZZ** are for `OUT` lines.

## Fields

- **DATE** (r): `YYYY-MM-DD`
- **TYPE** (r): `IN` (income), `OUT` (expense) or `TRF` (transfer)
- **AMOUNT** (r): a number, 0 or more, e.g. `54.66`. The one exception is `IN` **TAX** lines, which are negative for a balance owed
- **CATEGORY** (r): a category code for the line's type, see below
- **DETAILS** (o): free text; if empty, `list` and `zz` show the category name instead and `details` omits the description
- **NECESSITY** (r for `OUT`): `1/2/3`, shown in reports as frivolous, unnecessary and necessary
  - `1` = unnecessary and does not align with goals (e.g., McDonald's)
  - `2` = unnecessary but aligns with goals or can be otherwise justified (e.g., home improvement, self-improvement, gifts, hobbies)
  - `3` = necessary (e.g., rent, gas, groceries)
- **OWE ZZ** (o): for shared expenses, how much the line adds to what is owed: positive for Chris owes ZZ, negative for ZZ owes Chris. For a 50% split, AMOUNT is your half and HALF or -HALF means the whole AMOUNT is owed: HALF when ZZ paid, -HALF when Chris paid. See [Shared expenses](#shared-expenses)

## Examples

- `2024-09-01 ; OUT ; 54.66 ; GRC ; ; 3`
- `2024-09-01 ; OUT ; 102.55 ; PET ; Dog food for coli ; 3 ; 102.55`
- `2024-09-02 ; OUT ; 40.00 ; DNG ; Dinner ; 2 ; HALF`
- `2024-09-01 ; IN ; 5000 ; SAL ; UWO income`
- `2024-09-05 ; IN ; 300 ; STU ; Sold old synth`
- `2025-04-30 ; IN ; -350.00 ; TAX ; 2024 tax return, balance owed`
- `2024-09-03 ; TRF ; 1200 ; PAS ; Mortgage principal`
- `2024-09-04 ; TRF ; 2000 ; CWD ; Emergency cash fund`
- `2024-09-20 ; TRF ; 142.55 ; SPD ; Paid ZZ back`

## Shared expenses

What Chris and ZZ owe each other is a running balance, like a credit card statement. Every **OWE ZZ** amount adds to it, and paying back is its own `TRF` line: **SPD** when Chris pays ZZ, **SRC** when ZZ pays Chris. A payment doesn't have to cover the whole balance.

`zz` shows the balance and the lines since it was last zero, each with the balance after it. `zz -f YYYY-MM-DD` shows the lines from that date instead, including payments; if something was owed just before that date, the first line is an INITIAL BALANCE showing what. Because the balance is worked out from every line, editing or deleting an old shared expense changes it, even if it was paid back long ago. For a refund that's what you want: if ZZ is refunded for a dinner Chris already paid ZZ back for, deleting the line leaves ZZ owing Chris.

## Categories

Expenses (`OUT`):

- **GRC** - Groceries
- **DNG** - Dining
- **DRG** - Drugs/Alcohol (beer, liquor, coffee, cigarettes)
- **REC** - Recreation/Entertainment/Leisure
- **HOS** - Housing (rent, utilities, insurance, interest portion of mortgage, property tax)
- **SRV** - Services (phone, internet, etc.)
- **HOM** - Home (home improvement, household supplies, decor)
- **TRP** - Transportation (everyday getting around: gas, repair, insurance, parking, local transit)
- **PET** - Pets
- **CLT** - Clothing
- **HLT** - Health (medicine, vitamins, doctor, dental care including toothpaste and floss)
- **SCR** - Self Care (haircuts, hair products, soap, body wash, deodorant, grooming)
- **GFT** - Gifts
- **CHR** - Charity (donations, fundraisers, sponsoring someone's run)
- **FAM** - Family (spent on family other than gifts, e.g. travel to see family, funeral costs)
- **IDT** - Idiot Tax (money lost to your own mistakes, e.g. replacing something you broke, tickets, late fees)
- **SLF** - Self Improvement (education, gym)
- **TOY** - Toys/Hobbies (headphones, frisbee etc; studio gear is **STU**)
- **STU** - Studio (music and studio gear)
- **OTH** - Other

Travel for a vacation (flights, hotels, getting around while away) is **REC**, and travel to see family is **FAM**.

Income (`IN`):

- **SAL** - Salary
- **BON** - Bonus
- **STU** - Studio (selling music and studio gear)
- **SEL** - Sold Items (selling anything else)
- **TAX** - Tax Adjustment (refund when filing, or a negative amount for a balance owed)
- **GFT** - Gifts
- **OTH** - Other

Selling something you bought is income, not **SAS**: buying it was counted as spending, so the sale gets it back. **SAS** is only for assets bought with **PAS**. Studio gear has its own code on both sides, so buying and selling it can be followed on its own (e.g. if it ever becomes a business).

**SAL** is take-home pay, after tax is withheld, so filing a tax return adjusts it: a refund is a positive **TAX** line and a balance owed a negative one, dated when the money moves.

Transfers (`TRF`):

- **PAS** - Purchase Asset (e.g., principal portion of mortgage)
- **SAS** - Sell Asset (only when the money lands in your bank account, for the amount that lands; selling and leaving the cash in a brokerage account isn't logged)
- **CWD** - Cash Withdrawal (money put into the long-term emergency cash fund. Everyday cash withdrawals aren't logged: log what you buy with the cash as normal `OUT` lines)
- **CDP** - Cash Deposit (money taken out of the emergency cash fund. To spend emergency cash, log a **CDP** for it, then the purchase as a normal `OUT` line)
- **SPD** - Settlement Paid (Chris pays ZZ back for shared expenses)
- **SRC** - Settlement Received (ZZ pays Chris back for shared expenses)

Transfers are not counted as income or spending. `overview` shows a total for PAS, SAS, CWD and CDP, and Net Transfers is SAS + CDP - PAS - CWD: what came back to the bank minus what went out of it, so it's negative when more went out. SPD and SRC aren't counted in `overview`: your share of a shared expense is counted as spending when you log the expense, and `zz` keeps track of who has paid back what.

Investment gains are not counted as income: a sale is logged in full as **SAS**, without splitting out the gain, and gains or dividends left in a brokerage account aren't logged at all. So `overview`'s Saved is income minus spending, not a measure of investment performance.

## Overview

`overview` shows, for the date range:

- **Income**, broken down by category, for categories with income in the range.
- **Spending**: necessary, unnecessary and frivolous, and the total.
- **Saved**: income minus spending. Transfers don't change it: moving money into an asset or the cash fund doesn't make you richer or poorer.
- **Transfers**: the totals for Purchase Assets, Sell Assets, Cash Withdrawals and Cash Deposits, and **Net Transfers**: where the savings went, from the bank's side (negative when more went out than came back).
- **Unallocated**: Saved plus Net Transfers, the savings that haven't been put anywhere yet (into assets or the emergency cash fund). Aim to keep it near zero: positive means savings are piling up unassigned, negative means more was moved out than was saved.

Unallocated describes the logical state of your money, not your bank balance. Shared expenses count only your share as spending and settlement payments (SPD, SRC) aren't counted, so money you and ZZ still owe each other doesn't affect it: if everything is in order but ZZ hasn't paid you back yet, Unallocated can still be zero.

## Analytics

- **`months`** works each month out the same way as `overview`, so a row matches `overview` for that month and the total matches `overview` for the whole range. Every month in the range gets a row, including months without any lines. The savings rate (Saved %) is Saved as a share of income, shown as `-` for a month without income. The first and last months only count the days inside the range.
- **`trend`** shows the number of lines and the amount for each month, with a bar scaled so the biggest month fills it, then the total and the average per month. With no filters it shows all spending; `-c`, `-n` and text narrow it down, e.g. `froogle trend -n 1` for frivolous spending or `froogle trend coffee`.
- **`search`** looks for the text anywhere in DETAILS, ignoring case and taking the text as it is (not as a pattern). Lines without details never match. It lists the matches, then the number of lines, the total, the average per line, how much and how many per month, and the first and last dates. The monthly figures are averaged over every month from `--from` (or the first match, when there's no `--from`) to `--to`, so a habit you've stopped gets less frequent the longer ago it ended.

`trend` and `search` only look at expense (OUT) lines. `months`, like `overview`, also uses income and transfers.

## Compile to binary

[PAR::Packer](https://metacpan.org/pod/pp) can be used to bundle the source files into a portable executable.

A wrapper script to simplify this process is found in `bin/bundle`. It writes the binary to `froogle` in the repo root, set to production mode.
