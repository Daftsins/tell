# perl play.pl LUA FOLDER SESSION     one session with the player.lua of that folder: what goes in, each behind a >, and what comes out. A session has the app,
# then programs, each under a line `= NAME`, and behind `= in` the lines that go in. `@NAME` there: that program is what stands in the file from now on, `@none` takes it away.
$SIG{PIPE} = "IGNORE"; use strict; use IPC::Open3; use File::Temp qw(tempdir); use IO::Handle; use Symbol qw(gensym);
my ($lua, $folder, $session) = @ARGV; alarm 30;
my ($app, %programs, @in, $at); open my $f, "<", $session or die $!;
while (<$f>) { chomp; if (!defined $app) { $app = $_ } elsif (/^= (\w+)$/) { $at = $1 } elsif ($at eq "in") { push @in, $_ } else { $programs{$at} .= "$_\n" } }
my $dir = tempdir(CLEANUP => 1); my $path = "$dir/p.tell";
sub save { my $n = shift; unlink $path; return if $n eq "none"; open my $o, ">", $path or die $!; print $o $programs{$n}; close $o }
save("first");
my ($to, $from, $err) = (undef, undef, gensym);
open my $e, ">", "$dir/err" or die $!;
my $pid = open3($to, $from, ">&" . fileno($e), $lua, "$folder/player.lua", $folder, $path, $app); $to->autoflush(1);
for my $l (@in) {
  if ($l =~ /^@(\w+)$/) { print "> $l\n"; save($1); next }
  print "> $l\n"; print $to "$l\n";
  if ($l =~ /^step /) { while (my $r = <$from>) { $r =~ s/\Q$dir\E/DIR/g; print $r; last if $r eq "end\n" } }
}
close $to; print while <$from>; waitpid $pid, 0; print "ended with ", $? >> 8, "\n";
close $e; open $e, "<", "$dir/err"; while (<$e>) { s/\Q$dir\E/DIR/g; s/^\S*\.lua:\d+: //; print "! $_" }
