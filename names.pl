#!/usr/bin/perl
# looks for what nobody may read. One look for what goes out (public.sh) and for each commit (hooks/).
#   perl names.pl FOLDER NAMES MAILS HOME PLANNING   each file in FOLDER: private names, addresses, the word for the planning, and paths of a computer.
#                                                    NAMES and MAILS are files with one on each line. It says what it found and where
#   perl names.pl --commit LIST...                   each file the next commit has, as git has it, and its name. Only names, since paths and addresses may stand
#   perl names.pl --message FILE LIST...             in the planning. FILE is a commit's message. It says where, and which line of the list, and never the name
#   perl names.pl --list < LIST                      the names in a list, one on each line, without its remarks. Ends with 3 if it isn't plain text
# Ends with 0 if there is nothing, with 3 if there is something. Anything else: it couldn't look.
use strict; use warnings; use Encode; use File::Find; use Unicode::Normalize;
sub names_in {                                                       # nothing if it isn't plain text. A line that begins with # is a remark
  my $t = $_[0] // ''; $t =~ s/^\xEF\xBB\xBF//;
  return if $t =~ /^\{\\rtf/ || $t =~ /\0/ || !eval { decode('UTF-8', my $copy = $t, 1); 1 };
  return [grep { /\S/ && !/^#/ } map { s/^\s+|\s+$//gr } split /[\r\n]+/, $t];
}
sub all_of { open my $h, '<:raw', $_[0] or die "$_[0]: $!\n"; local $/; my $all = <$h> // ''; close $h or die "$_[0]: $!\n"; return $all }
if (@ARGV == 1 && $ARGV[0] eq '--list') { local $/; my $r = names_in(scalar <STDIN>) or exit 3; print "$_\n" for @$r; exit 0 }
my $quiet = @ARGV && $ARGV[0] =~ /^--(commit|message)$/ ? $1 : '';    # for a hook
shift if $quiet; my $message = $quiet eq 'message' ? shift : undef;
my ($out, $names, $mails, $home, $planning) = $quiet ? () : @ARGV;
die "see the top of names.pl\n" unless $quiet ? @ARGV : @ARGV == 5;
sub lines { open my $h, '<:raw', $_[0] or die "$_[0]: $!\n"; my @l = grep { length } map { s/\s+$//r } <$h>; return @l }
sub plain { return lc NFC($_[0]) }                                   # capitals don't matter, nor how an accent is kept
sub text { my $copy = $_[0]; return eval { decode('UTF-8', $copy, 1) } }
# A name as people write it: `Green Valley`, `green_valley`, `GreenValley`, and broken over two lines, also in a remark. A long one may be parted
# anywhere. A short one only where it has a space, a dot, a line or a new capital: `half linen` has `flin` in it.
my $LONG = 8;                                                        # letters: chosen 2026-12-24
my $MARKS = qr{(?:\n\s*(?:--+|//+|\#+|\*+)\s*)?};                     # what may stand at the beginning of a line of code
sub spelled {
  my @parts = grep { length } split /[\s_.\-]+|(?<=\p{Ll})(?=\p{Lu})/, NFC($_[0]);
  return qr/\Q${\plain($_[0])}\E/ unless @parts;
  my $long = length(join '', @parts) >= $LONG;
  my @said = map { my $p = plain($_); $long ? join("[\\s_-]*$MARKS", map { quotemeta } split //, $p) : quotemeta $p } @parts;
  my $all = join "[\\s_.-]*$MARKS", @said;
  return qr/$all/;
}
my @look;                                                            # what it is, and how it is found: in text, and in bytes
my @wanted = $quiet ? () : (['the private name', lines($names)], ['your address', lines($mails)], ['the planning', $planning]);
if ($quiet) { for my $list (@ARGV) {
  my $all = names_in(all_of($list)) or die "$list isn't plain text. Save it as plain text (UTF-8).\n";
  @$all or die "there is no name in $list. Write into it, one on each line, what nobody may read.\n";
  push @wanted, ['the private name', @$all, $list];
} }
for (@wanted) {
  my ($what, @all) = @$_; my $list = $quiet ? pop @all : ''; my $n = 0;
  for my $one (@all) {
    my $t = plain(text($one) // $one); my %b;
    for my $form (text($one) // $one, $t, uc $t, NFD($t)) { $b{lc encode('UTF-8', $form)} = 1; my $l = $form; $b{lc encode('iso-8859-1', $l)} = 1 if $l !~ /[^\x00-\xFF]/ }
    $n++; push @look, [$quiet ? "a private name, number $n in $list" : "$what `$one`", $what eq 'the private name' ? spelled(text($one) // $one) : qr/\Q$t\E/, join '|', map { quotemeta } sort keys %b];
  }
}
my $paths = '/User[s]/|/Volume[s]/|\\\\User[s]\\\\|(?<![\w.}~-])/hom[e]/\w|/privat[e]/|/var/folder[s]/';
$paths .= '|' . quotemeta($home) . '(?![\w-])' if !$quiet && $home =~ m{^/.*\w};
$paths .= '|~/(?!Tell\b|Applications\b|Library/Application|\.config/tell/|\.claude/skills/)[\w.]';      # those Tell itself uses are fine
my $bad = 0;
sub look {                                                           # a text, and what to call the place of a find in it
  my ($raw, $where) = @_; my %said;
  my $t = $raw =~ /\0/ ? undef : text($raw);
  my @forms = defined $t ? ([plain($t), 1]) : ([lc $raw, 2]);
  if (!defined $t && $raw =~ /\0/) { (my $close = $raw) =~ tr/\0//d; push @forms, [lc $close, 2] }     # fonts keep texts with two bytes for a letter
  for my $form (@forms) {
    for (@look) { my ($what, $text, $bytes) = @$_; my $re = $form->[1] == 1 ? $text : qr/$bytes/;
      while ($form->[0] =~ /$re/g) { my $at = $where->($form->[0], $-[0], $form->[1] == 2); print "$at: $what\n" unless $said{"$at$what"}++; $bad = 1 } }
  }
  return if $quiet;
  (my $close = $raw) =~ tr/\0//d;
  for my $bytes ($raw, $close) {
    while ($bytes =~ /$paths/g) { my $at = $where->($bytes, $-[0], !defined $t); print "$at: a path of somebody's computer\n" unless $said{$at . 'path'}++; $bad = 1 } }
}
sub places {                                                         # of a find in the text of a file, and what to call that
  my $name = $_[0];
  return sub { my ($in, $at, $bytes) = @_; return $bytes ? "$name, byte " . ($at + 1) : "$name, line " . (1 + (substr($in, 0, $at) =~ tr/\n//)) };
}
sub hidden {                                                         # a file's name, with *** for each private one in it
  my $t = text($_[0]); my $r = defined $t ? plain($t) : lc $_[0]; my $any;
  for (@look) { my $re = defined $t ? $_->[1] : qr/$_->[2]/; $any = 1 if $r =~ s/$re/***/g }
  return $any ? defined $t ? encode('UTF-8', $r) : $r : $_[0];
}
my $files = 0;
if ($quiet eq 'message') { look(all_of($message), places('the message')); exit($bad ? 3 : 0) }
if ($quiet) {                                                        # from git's index, which is what a commit is made of
  open my $list, '-|', qw(git ls-files --stage -z) or die "git: $!\n"; my @all;
  { local $/ = "\0"; while (<$list>) { chomp; /^(\d+) (\w+) \d\t(.*)$/s or die "what is $_\n"; push @all, [$1, $2, $3] } }
  close $list or die "git can't say what the commit has in it\n";
  for (@all) {
    my ($mode, $id, $path) = @$_; my $name = hidden($path); $files++;
    look($path, sub { "$name, in its name" });
    next if $mode eq '160000';                                       # another repo: only which commit of it
    open my $h, '-|', qw(git cat-file blob), $id or die "git: $!\n"; binmode $h; local $/; my $all = <$h> // ''; close $h or die "git can't read $name\n";
    look($all, $mode eq '120000' ? sub { "$name, where it leads" } : places($name));
  }
  exit($bad ? 3 : 0);                                                # none at all is fine: a commit may take the last file away
}
find({ no_chdir => 1, preprocess => sub { sort @_ }, wanted => sub {
  my $path = $_; return if $path eq $out; my $name = substr $path, length($out) + 1;
  if (!-d $path || -l $path) { look($name, sub { "$name, in its name" }) }
  if (-l $path) { $files++; look(readlink $path, sub { "$name, where it leads" }); return }
  return if -d $path; $files++;
  look(all_of($path), places($name));
} }, $out);
die "there are no files\n" unless $files;
exit($bad ? 3 : 0);
