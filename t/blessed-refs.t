use strict;
use warnings;

# Params::Util's XS implementation of _ARRAY0 and _HASH0 wrongly accepts
# blessed references (rt#75561), contradicting its own documentation and its
# pure-Perl implementation.  That caused objects to be expanded into their
# guts by Log::Fmt, and blessed hashrefs to be mistaken for an options hash by
# the logging methods.  These tests exercise that.

BEGIN { $ENV{LOG_FMT_NO_XS} = 1 }

use Test::More 0.88;
use Log::Fmt;
use Log::Dispatchouli;

{
  package Thing::Hash;
  use overload q{""} => sub { "hash-thing-$_[0]{id}" }, fallback => 1;
}

{
  package Thing::Array;
  use overload q{""} => sub { "array-thing-$_[0][0]" }, fallback => 1;
}

my $hobj = bless { id => 7 }, 'Thing::Hash';
my $aobj = bless [ 42 ],      'Thing::Array';

is(
  Log::Fmt->format_event_string([ thing => $hobj ]),
  'thing=hash-thing-7',
  'blessed hashref is stringified, not expanded',
);

is(
  Log::Fmt->format_event_string([ thing => $aobj ]),
  'thing=array-thing-42',
  'blessed arrayref is stringified, not expanded',
);

{
  my $logger = Log::Dispatchouli->new_tester({ log_pid => 0 });

  $logger->log($hobj);
  $logger->log_event(evt => [ thing => $hobj, list => $aobj ]);

  is_deeply(
    [ map {; $_->{message} } $logger->events->@* ],
    [
      'obj(hash-thing-7)',
      'event=evt thing=hash-thing-7 list=array-thing-42',
    ],
    'blessed refs logged by Log::Dispatchouli are stringified',
  );
}

done_testing;
