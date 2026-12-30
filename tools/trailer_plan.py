# The shots of tools/trailer.py, in order. (A turn is where the machine changes its hour.)

section('attract', 0,
    ('face', 6, 'hour=0 seed=4 from=0.2 words=glass do=2.0:say:attract1 near="0,14.3,9.5,38>0,14.6,6.4,34"'),
    ('logo', 4, 'hour=0 seed=4 from=4.0 words=all logo=1 near="0.45,11,17,16>0.45,11,15.5,13"'),
    ('plunger', 2, 'hour=1 seed=3 auto=0 do=1.4:pull+,3.58:pull- from=2.0 near="5.6,3.4,7,30,-18>5.6,4.6,7.5,34,-14"'))

section('seed', 0,
    ('lane', 5, 'hour=1 seed=3 auto=0 do=1.4:pull+,3.0:pull-,2.9:call:_say_hour from=2.9 words=card near="1.6,12.5,17,24,-6>0.6,13.5,14,26,4"'),
    ('bulbs', 4, 'hour=1 seed=3 from=5.8 near="0,16.4,10,52>0,16.6,9,44"'),
    ('ear', 4, 'hour=1 seed=3 from=6.1 words=glass do=6.4:grow0,6.6:say:done_seed near="-7.9,16.3,6.4,30,-22>-8.0,16.4,5.4,26,-10"'))

section('word', 16,
    ('to_word', 5, 'turn=8.9 hour=1 seed=3 do=7:won words=both cam=low'),
    ('mouth', 7, 'hour=2 seed=3 from=8.15 words=glass do=8.2:hear,8.7:tell,10.65:say:mouth1 slow=0:1.5,1.15:1 hush=ltr_H,ltr_E near="0,13.0,6.5,30>0,13.0,5.2,26"'),
    ('arm', 6, 'hour=2 seed=3 from=8.0 words=glass do=8.2:grow2,8.7:say:arm1 near="-3.2,13.4,9,30,14>-3.4,14.4,8,30,-4"'))

section('flattery', 16,
    ('to_flattery', 5, 'turn=8.9 hour=2 seed=3 do=7:won,8.72:say:cue_flattery words=both near="0,13,19,9>0,13,15,10"'),
    ('man', 4, 'hour=3 seed=1 from=7.5 words=glass do=8.02:man slow=0:1,0.42:0.35,1.25:1 near="3.0,10.4,4.8,30>3.0,10.4,4.4,26"'),
    ('nose', 10, 'hour=3 seed=1 from=7.8 words=glass do=8.2:grow4,8.1:say:nose1 hush=great1,save near="0,13.8,8,32>0,14.6,7,28"'))

section('unify', 32,
    ('to_babel', 8, 'turn=15.1 early=2 hour=3 seed=3 do=7:won,18.2:say:cue_unify words=both near="0,12.6,12,8,0,1.0>0,12.6,17,12,0,2.4"'),
    ('belts', 4, 'hour=4 seed=1 auto=0 save=99 from=7.8 do=7.79:shoot:-3.63/6.86/0/0 slow=0:0.55,1.75:1 hush=1 near="-2.2,10.2,9.2,21,-28,0.8>-0.9,12.3,9.4,10,-8,2.2"'),
    ('bees', 4, 'hour=4 seed=1 from=8.2 words=glass do=8.4:floor near="0,13.0,9,24>0,13.0,8,20"'),
    ('collapse', 7, 'hour=4 seed=1 from=9.1 words=glass do=8.2:floor,8.7:floor,9.2:won,10.85:say:done_unify near="0.2,12.4,13,20>0.2,12.4,15,18"'))

section('pattern', 16,
    ('to_pattern', 5, 'turn=12.5 hour=4 seed=3 do=7:won words=both near="0,11,25,74,-12>0,11,21,66,12"'),
    ('across', 5, 'hour=5 seed=3 auto=0 save=99 from=7.9 do=7.59:cross,9.49:right+,9.79:right- hush=1 near="0.8,14.2,13,34,-12>3.0,12.6,9.5,38,-26"'),
    ('third', 10, 'hour=5 seed=3 from=7.6 words=glass do=7.7:eye hush=hand1 near="0,15.0,9.5,34>0,16.3,7.8,35"'))

section('memory', 16,
    ('to_memory', 5, 'turn=8.9 hour=5 seed=3 do=1:gave_extra+,7:won words=both near="0,12,17,16,-38>0,12,16,14,-20"'),
    ('keep', 4, 'hour=6 seed=3 from=5.4 words=glass do=5.6:hole near="0,13.8,7.5,34>0,13.8,6.0,28"'),
    ('tube', 5, 'hour=6 seed=3 from=9.6 words=glass do=5:hole,8:hole,10:say:kept1 near="0,24.6,8,16>0,24.6,7,12"'))

section('dream', 0,
    ('to_dream', 4, 'hush=cue_dream turn=8.9 hour=6 seed=3 do=7:won words=both near="0,11,17,14,12>0,11,16,12,0"'),
    ('lift', 5, 'hour=7 seed=3 from=9.7 words=glass do=10:up near="0,10.6,14,20>0,10.6,12,16"'),
    ('island', 4, 'hour=7 seed=3 from=12.0 do=10:up near="0,9.6,9,34,-24,1.6>0,9.6,8,30,10,2.0"'))

section('mirage', 0,
    ('to_mirage', 5, 'hush=cue_mirage turn=10.9 hour=7 seed=3 do=9:won,12.2:say:fact2 words=both near="0,12,18,16,0,0.3,-30>0,12,16,18,0,0.3,12"'),
    ('fold', 5, 'hush=across hour=8 seed=3 from=8.35 words=glass do=8.4:lie_ramp_l slow=0:1,0.2:0.4,1.3:1 near="-2.5,13.2,8.4,28,10,0.4>-2.5,13.2,7.6,25,4,0.4"'))

section('storm', 32,
    ('to_storm', 6, 'turn=8.9 hour=8 seed=3 do=7:won words=both cam=low'),
    ('discs', 5, 'hour=9 seed=3 auto=0 save=99 from=7.2 do=6.79:tide29,7.21:shoot:-1.96/7.01/9.15/6.14 near="0,8.8,9.5,42,-20>0,8.8,7.8,38,8"'),
    ('stayed', 6, 'hour=9 seed=3 from=8.6 words=glass do=9.25:say:done_storm cam=low'))

section('dawn', 64,
    ('to_dawn', 6, 'turn=8.9 early=2 hour=9 seed=3 do=7:won,9.25:say:cue_dawn words=both cam=low'),
    ('aim', 7, 'hour=10 seed=3 from=5.9 words=glass do=6:gun,7.2:aim_ramp_l,8.8:fire near="0.6,13.8,8,28,8>0.6,13.8,5.6,24,-4"'),
    ('morning', 7, 'hour=10 seed=3 from=8.7 words=glass do=7:won,9.3:say:daybreak near="0,14.0,11,22>0,14.2,8.4,26"'))

section('plenty', 32,
    ('to_plenty', 6, 'turn=11.9 hour=10 seed=3 do=4:won,10:call:_onward words=both near="0,12.4,13,30>0,12,18,14"'),
    ('hand', 6, 'hush=back hour=11 seed=3 from=6.4 words=glass do=6.5:palm near="0,12.2,8.4,28>0,12.4,7.0,24"'),
    ('two', 6, 'hush=back hour=11 seed=3 from=9.7 words=glass do=6.5:palm near="-7.0,8.5,13,30,-22>-6.6,11.5,12,27,-12"'))

section('vanity', 32,
    ('to_vanity', 5, 'hush=1 turn=12.2 hour=11 seed=3 do=7:won words=both near="0,12.5,13,22,-42>0,12.5,14,18,-12"'),
    ('alone', 6, 'hour=12 seed=1 from=6.15 words=glass do=6.2:say:cue_vanity hush=itself,needs,someone,nothing near="0.2,8.6,12.5,17>0.2,9.2,14.5,18"'),
    ('table', 6, 'hour=12 seed=3 from=16 words=glass do=7:come,8:come,9:come,10:come,11:come,12:come,13:come,16.05:say:two cam=low'))

section('wander', 76,
    ('to_wander', 6, 'turn=17.0 hour=12 seed=3 do=7:won words=both cam=low'),
    ('planets', 7, 'hour=13 seed=3 from=7 cam=low hush=1 do=7.2:see0,8.6:see4'),
    ('rings', 7, 'hour=13 seed=3 from=7.3 words=glass do=6:ring near="0,8.6,13,34,-16>0,8.6,11,30,10"'))

# the same step closer in every hour there is
def closer(k): return '0,%.2f,%.2f,%.1f' % (12.4 + 2.0 * k, 15.5 - 7.5 * k, 20 + 12 * k)
section('wander', 96,
    *[('all_%d' % h, 1, 'hour=%d seed=3 from=7 ease=0 near="%s>%s" lead=0.02 tail=0.3 fx=-3 hush=1' % (h, closer((h - 1) / 13), closer(h / 13))) for h in range(1, 14)],
    ('all', 3, 'hour=13 seed=3 from=9 cam=low hush=1'))

section('', 0,
    ('dot', 7, 'hour=13 seed=3 from=17.2 words=both do=7:won near="0.45,12.4,16.4,8.6>2.4,14.6,17.5,6.5"'))

section('attract', 0,
    ('end', 10, 'hour=0 pick=13 seed=4 from=2.05 words=all logo=1 do=3.2:say:attract3 near="0.45,11,17,16>0.45,11,19,20"'))
