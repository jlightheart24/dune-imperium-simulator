#!/bin/sh
# Every aggregate run in the U0 evaluation, in order. About 9 hours on 10 cores.
set -e
cd "$(dirname "$0")/../.."
F=weights:strategies/balanced_flat_water.json
python3 -m dune_sim batch -n 1000 --no-leaders -p balanced $F $F $F --save results/evaluation/h2h_revised_vs_baseline
python3 -m dune_sim batch -n 1000 --no-leaders --water flat -p rush_both rush_swordmaster bene_gesserit_faction deckbuilder --save results/evaluation/top4_baseline
python3 -m dune_sim batch -n 1000 --no-leaders -p rush_both rush_swordmaster bene_gesserit_faction deckbuilder --save results/evaluation/top4_revised
python3 -m dune_sim benchmark -n 1000 --no-leaders --water flat --save results/evaluation/benchmark_baseline
python3 -m dune_sim benchmark -n 1000 --no-leaders --save results/evaluation/benchmark_revised
# the agent against random play, and four random players as the control (deploy criterion 1)
python3 -m dune_sim batch -n 200 --no-leaders -p balanced random random random --save results/evaluation/balanced_vs_random
python3 -m dune_sim batch -n 200 --no-leaders -p random random random random --save results/evaluation/random_vs_random
python3 -m dune_sim batch -n 200 --detail --no-leaders --water flat -p balanced balanced balanced balanced --save results/evaluation/mirror_baseline
python3 -m dune_sim batch -n 200 --detail --no-leaders -p balanced balanced balanced balanced --save results/evaluation/mirror_revised
python3 -m dune_sim cases --file cases/evaluation.json --water flat --save results/evaluation/cases_baseline
python3 -m dune_sim cases --file cases/evaluation.json --save results/evaluation/cases_revised
# blocking (section 5.7)
python3 -m dune_sim benchmark blocker blocker_hard bene_gesserit_faction_block rush_swordmaster_block rush_both_block -n 1000 --no-leaders --save benchmark_blocking_1000
python3 -m dune_sim benchmark blocker_win bene_gesserit_faction_win rush_swordmaster_win rush_both_win -n 1000 --no-leaders --save benchmark_blocking_win_1000
# leaders (a new environment feature in this checkpoint)
python3 -m dune_sim batch -n 2000 -p balanced balanced balanced balanced --save leaders_balanced_mirror_corrected
python3 -m dune_sim batch -n 2000 --detail -p bene_gesserit_faction rush_swordmaster rush_both deckbuilder --save top4_leaders_corrected
python3 -m dune_sim leader-fit bene_gesserit_faction rush_swordmaster rush_both rush_council deckbuilder card_draw alliances -n 1000 --save leader_fit_1000
# resource caps as a set (section 5.5)
N=weights:strategies/balanced_no_caps.json
python3 -m dune_sim batch -n 1000 --no-leaders -p balanced $N $N $N --save results/evaluation/h2h_caps_vs_no_caps
python3 -m dune_sim batch -n 200 --detail --no-leaders -p $N $N $N $N --save results/evaluation/mirror_no_caps
# Monte Carlo rollouts (section 5.4)
python3 -m dune_sim benchmark rollout -n 1000 --no-leaders --save benchmark_rollout_1000
python3 -m dune_sim batch -n 200 --detail --no-leaders -p balanced_rollout balanced balanced balanced --save results/evaluation/cost_rollout
python3 -m dune_sim trace -p balanced_rollout balanced balanced balanced --seed 7 --no-leaders --save results/evaluation/trace_rollout
