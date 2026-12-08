#!/usr/bin/perl
# Replace user strings in a .NET assembly in place, for any InControl version.
# A new string must not be longer than the old one: it is written over the old
# entry with its own length, and the rest of the old entry is left unused.
use strict;
use warnings;
use Encode qw(encode);

my $check_only = @ARGV && $ARGV[0] eq '--check';
shift @ARGV if $check_only;
my ($input, $output) = @ARGV;
die "usage: patch_strings.pl INPUT OUTPUT | --check INPUT\n"
    unless defined $input && ($check_only || defined $output);

my @replacements = (
    ['Mad Catz, Inc. Mad Catz FPS Pro GamePad', 'Microsoft GamePad-1'],
    ['Mad Catz, Inc. MadCatz Call of Duty GamePad', 'Microsoft GamePad-2'],
    ['webcam', 'less C'],
);

# One #US heap entry: length byte, UTF-16LE text, flag byte.
sub heap_entry {
    my ($text) = @_;
    my $chars = encode('UTF-16LE', $text);
    my $flag = needs_flag($text) ? 1 : 0;
    return chr(length($chars) + 1) . $chars . chr($flag);
}

# The flag byte is 1 if any char is outside the simple ASCII set.
sub needs_flag {
    my ($text) = @_;
    for my $code (map { ord } split //, $text) {
        return 1 if $code > 0x7E;
        return 1 if $code >= 0x01 && $code <= 0x08;
        return 1 if $code >= 0x0E && $code <= 0x1F;
        return 1 if $code == 0x27 || $code == 0x2D;
    }
    return 0;
}

# Entry without the flag byte: compilers may set that byte differently.
sub entry_text {
    my ($text) = @_;
    my $entry = heap_entry($text);
    return substr($entry, 0, length($entry) - 1);
}

sub count_of {
    my ($data, $needle) = @_;
    my $count = 0;
    my $pos = 0;
    while (($pos = index($data, $needle, $pos)) >= 0) {
        $count++;
        $pos++;
    }
    return $count;
}

open(my $in, '<:raw', $input) or die "cannot read $input: $!\n";
my $data = do { local $/; <$in> };
close($in);

# --check: exit 0 if the file has the new names and the raw device skip.
# The full patch skips "Wireless Controller", this script skips "less C".
if ($check_only) {
    my $has_names = has_text($data, 'Microsoft GamePad-1')
        && has_text($data, 'Microsoft GamePad-2');
    my $has_skip = has_text($data, 'less C')
        || has_text($data, 'Wireless Controller');
    exit($has_names && $has_skip ? 0 : 1);
}

sub has_text {
    my ($data, $text) = @_;
    return count_of($data, entry_text($text)) > 0;
}

for my $pair (@replacements) {
    my ($old, $new) = @$pair;
    die "new string is longer than old: $new\n" if length($new) > length($old);
    # Short entries only: one length byte up to 63 chars.
    die "string too long: $old\n" if length($old) > 63;

    my $old_text = entry_text($old);
    my $found = count_of($data, $old_text);
    die "string found $found times, expected 1: $old\n" if $found != 1;

    # Replace the whole old entry, flag byte included.
    my $old_size = length($old_text) + 1;
    my $new_entry = heap_entry($new);
    my $padding = "\0" x ($old_size - length($new_entry));
    my $at = index($data, $old_text);
    substr($data, $at, $old_size, $new_entry . $padding);
}

open(my $out, '>:raw', $output) or die "cannot write $output: $!\n";
print $out $data;
close($out);
