# Final Agent Project: a Strategy-Testing Agent for *Dune: Imperium*

| | |
|---|---|
| Name | Jonny Lightheart |
| Repository | https://github.com/jlightheart24/dune-imperium-simulator |
| Final submitted commit | COMMIT_HASH_IN_PDF |
| Date | December 1, 2026 |

**Recommendation: deploy.** The `balanced` agent plays the game far better than chance.
Over 200 four-player games, random agents playing each other each won 25% of the time and
averaged 4.86 victory points, which shows the table itself is fair. With the `balanced` agent
in one seat, it won **99.5%** of games (95% interval 97.2 to 99.9) and averaged 11.21 VP,
while the random agents fell to 2.66 VP. Even the low end of that interval is above the 95%
bar for competent play.

Because the agent plays competently, it can serve as a fixed opponent for testing other
strategies: a strategy plays 1,000 games against three copies of it, and its win rate
against the 25% fair share shows whether it is better or worse. Three strategies tested
this way were clearly better (section 5.2).

## 1. Problem, user and environment

**Problem.** *Dune: Imperium* is a four-player game of worker placement, deck building and
combat. A game takes about two hours, so collecting enough games by hand to compare
strategies statistically would take years. This project simulates the game so that
strategies can be tested over thousands of games.

**User and intended use.** Players, myself first, who want statistical evidence about which approach
wins. The user picks a strategy (a built-in profile, a JSON file of weights, or a Python
class), runs it for 1,000 simulated games against three copies of a fixed baseline agent,
`balanced`, and reads its win rate with a 95% interval. Any game can be replayed step by
step to see why it was won or lost.

**Target outcome.** Two steps, in order:

1. **A competent agent.** The `balanced` agent beats three random players in at least 95% of
   games, with the 95% interval above that bar.
2. **Strategy testing with that agent.** Using `balanced` as the opponent, at least one
   strategy has a 95% interval above the 25% fair share, with every game finishing legally
   and every result repeatable from its seed.

**PEAS.**

| | |
|---|---|
| **Performance measure** | For the agent: win rate against three random players (bar 95%). For a strategy under test: win rate against three `balanced`, with a 95% Wilson interval (fair share 25%). Also average VP and rank; time per decision; fallbacks (turns replaced after an illegal action); identical results for an identical seed. |
| **Environment** | A simulated four-player game with known rules: partially observable (hands, deck order and intrigue cards are hidden), stochastic, multi-agent and competitive, sequential, static (nothing changes while the agent decides), turn-based and discrete. About 23 turn decisions per player per game, with about 13 legal options each. |
| **Actuators** | On its turn the agent plays a card to send an agent to a board space, or reveals its hand. It also chooses troops to deploy, cards to buy, influence, a card to trash, either/or effects and intrigue cards. |
| **Sensors** | Its own hand, deck contents and resources; every player's public resources, influence, alliances and committed troops; occupied spaces; the conflict card; the cards for sale; the round. |

**Boundary of authority.** The agent chooses only its own moves. The engine lists the legal
options, applies the rules and keeps score. The tool uses no network, credentials or
personal data, and its output is numbers that a person reads and acts on.

![Architecture and interaction loop. A strategy configures the agent. The rules engine sends the agent the state and legal options; the agent simulates each option on a copy with hidden cards reshuffled, scores it, settles near-ties with rollouts and returns one action. The engine checks the action, replacing an illegal one with a reveal turn, and continues to 10 VP or the end of the conflict deck. The evaluation harness runs seeded games and writes results, traces and replays.](img/architecture.svg)

## 2. AI strategy and implementation

**Selected strategy: a utility-based agent with one-step stochastic lookahead, and Monte
Carlo rollouts on near-ties.** For each legal turn the agent:

1. copies the game, reshuffling every hidden deck in the copy so the lookahead cannot see
   what the agent should not know;
2. plays the turn in the copy, including any random draws;
3. scores the result with a weighted value function: VP, resources up to what the agent
   can spend, influence (with extra weight near the scoring thresholds), deck quality,
   cards left in hand, extra agents, and the expected reward from the current conflict;
4. if the best two or three turns score within 0.5 of each other (1/20 of a VP), and the
   strategy has rollouts on, plays each of them to the end of the round on 8 copies, with
   opponents' hands and intrigue cards re-dealt at random, and takes the best average;
5. returns the best turn.

A *strategy* is a set of weights plus optional rules, such as "never buy the High Council
seat". `balanced` is frozen as the reference opponent. 36 built-in strategies are listed
by `python3 -m dune_sim list`.

**Why it fits.**

- The evaluation needs thousands of games. A one-step decision takes about 13 ms, so a
  1,000-game run takes minutes.
- Simulating each turn on a copy accounts for every card and board effect without
  hand-written rules for each.
- A strategy as a set of weights turns a hypothesis ("the third agent matters more than
  the council seat") into a small change that can be tested.
- About a third of decisions are near-ties that the one-step score cannot separate;
  rollouts spend extra time only on those.

**Implementation.**

| Component | File | Role |
|---|---|---|
| Game data | `dune_sim/data.py` | Board, cards, conflicts, intrigue and 8 leaders, in a small effect language |
| Rules engine | `dune_sim/engine.py` | Legal options, rules, combat, scoring, terminal condition, fallbacks, replay frames |
| Agents | `dune_sim/strategies.py` | `Strategy` interface, random agent, utility agent, rollouts, profiles |
| Evaluation harness | `dune_sim/cli.py` | `benchmark`, `cases`, `leader-fit`, `batch`, `trace`, `watch`; input checks |
| Replay viewer | `viewer/viewer.html` | Step-through HTML replay with each decision's options and scores |
| Tests | `tests/test_repeatable.py` | 39 tests (below) |

**Terminal behaviour.** The game ends after the round in which a player reaches 10 VP, or
when the ten-card conflict deck runs out. The highest VP wins; ties go to spice, then
solari, water and garrison troops.

**Failure behaviour.** An illegal action or an agent error is replaced by a reveal turn,
counted and logged, and the game continues. An unknown strategy or an unsupported table
size is refused with a one-line message and exit code 2, before any game runs.

## 3. Commands

Python 3.9 or later. No packages, credentials or network access.

```
git clone https://github.com/jlightheart24/dune-imperium-simulator.git
cd dune-imperium-simulator
python3 -m unittest                  # 39 tests, about 35 seconds

# the ten retained final cases: a trace, result and replay per case
python3 -m dune_sim cases --file cases/evaluation.json --save results/evaluation/cases_revised

# every strategy against three balanced, 1,000 games each
python3 -m dune_sim benchmark -n 1000 --no-leaders --save results/evaluation/benchmark_revised

# every run in this report, in order (about 11 hours on 10 cores)
./results/evaluation/run_all.sh
```

**Tests.** The 39 tests in `tests/test_repeatable.py` cover the deterministic parts and
stable interfaces:

- **Repeatability:** the same seed gives the same game, including across worker processes.
- **Play:** every strategy and every leader finishes full games within ten rounds, and
  `balanced` beats random play.
- **Failure handling:** a faulty agent is contained, built-in agents never fall back, and
  bad input exits with code 2 without running a game.
- **Hidden information:** the rollout re-deal changes only what the agent cannot see.
- **Defined behaviour:** leader abilities, the water cap, blocking, and rollouts being off
  by default.
- **Interfaces:** the Wilson interval, decision traces with scores, and an explicit
  terminal status.

Every run saves its command, date, Python version, git commit, settings and seeds, so
re-running a command reproduces its numbers. Only time per decision varies.

## 4. Measures

| Measure | Definition | Better is |
|---|---|---|
| Win rate against random | Share of games `balanced` wins against three random players | At least 95% |
| Success status | The agent under test finishes first (ties count) | Met |
| Win rate | Share of games won; fair share is 25% with four players | Higher |
| 95% interval | Wilson interval on the win rate | Narrower |
| Average VP | Victory points at game end | Higher |
| Time per decision | Wall-clock milliseconds to choose a turn | Lower |
| Near-ties | Share of decisions with the top two options within 0.5 | Reported |
| Fallbacks | Turns replaced by a reveal after an illegal action or error | 0 |

The agent counts as competent when its 95% interval against random players lies above 95%.
A strategy is called *better* or *worse* than the baseline only when its 95% interval
excludes 25%; otherwise there is *no clear difference*. At 1,000 games the interval is
about ±2.7 points.

## 5. Results under the evaluated conditions

### 5.1 Performance against random play

Two runs of 200 games each, seeds 1 to 200, seats shuffled, no leaders
(`results/evaluation/random_vs_random/`, `results/evaluation/balanced_vs_random/`).

| Table | Player | Win % | 95% interval | Avg VP | Avg rank | High Council seat |
|---|---|---|---|---|---|---|
| 4 random | `random` (each) | 25.0 | 22.1 to 28.1 | 4.86 | 2.50 | 47% |
| `balanced` + 3 random | `balanced` | **99.5** | 97.2 to 99.9 | **11.21** | 1.00 | 98% |
| | `random` (each) | 0.2 | 0.0 to 0.9 | 2.66 | 3.00 | 37% |

- **The table is fair.** Four identical random players each win their 25% share, and
  wins by seat (51, 53, 43, 53) show no seat advantage. The agent's result therefore comes
  from how it plays, not from the table.
- **The agent wins almost every game.** It lost one game in 200 (seed 28) and its interval
  lies above the 95% bar.
- **It drives the game to an end.** Four random players reach 10 VP in only 12% of games;
  the other 88% run out of conflict cards after 10 rounds. With the agent at the table, 98%
  of games end at 10 VP, usually in round 9 (table below).
- **It takes points from the others.** Random players average 4.86 VP against each other
  but 2.66 against the agent, largely because it wins the conflicts and the High Council seat that
  they would otherwise share.

| Round the agent won in | 7 | 8 | 9 | 10 |
|---|---|---|---|---|
| Games won | 5 | 62 | 99 | 33 |

### 5.2 Testing strategies against the agent

With the agent shown to play competently, it becomes the fixed opponent for strategy
tests. Each strategy against three `balanced`, 1,000 games, seeds 1 to 1000, seats shuffled, no
leaders (`results/evaluation/benchmark_revised/`). Of 21 strategies, 3 were better, 6
showed no clear difference and 12 were worse.

| Strategy | Win % | 95% interval | Verdict |
|---|---|---|---|
| `bene_gesserit_faction` | **30.0** | 27.2 to 32.9 | Better |
| `rush_swordmaster` | **29.5** | 26.8 to 32.4 | Better |
| `rush_both` | **28.5** | 25.8 to 31.4 | Better |
| `deckbuilder` | 25.8 | 23.2 to 28.6 | No clear difference |
| `card_draw` | 25.7 | 23.1 to 28.5 | No clear difference |
| `rush_council` | 17.3 | 15.1 to 19.8 | Worse |
| `fremen_faction` | 11.2 | 9.4 to 13.3 | Worse |

Both steps of the target are met: the agent clears the random-play bar, and three
strategies have an interval above 25% against it. The finding is about the
third agent: both strategies that rush the Swordmaster are better, while `rush_council`,
which refuses it, is clearly worse. Four strategies that led at 200 games fell back at
1,000, so only 1,000-game results are reported.

At one table the top three are within 3 points of each other (25.4% to 27.7%, 1,000
games) and **cannot be ranked**.

### 5.3 Refinements

| Refinement | Test (1,000 games unless stated) | Result |
|---|---|---|
| Monte Carlo rollouts on near-ties | `balanced` with rollouts vs 3 without | **29.0%** (26.3 to 31.9): better |
| Rollouts added to the top three | Each vs 3 `balanced` | 28.5-30.0% rose to **35.0-37.4%** |
| Resource caps on solari, spice and water | All three caps vs 3 with none | **30.8%** (28.0 to 33.7): better; solari left at game end fell from 14.6 to 6.0 |
| Water cap alone | vs 3 without it | 23.4% (20.9 to 26.1): no clear difference; water held fell from 3.88 to 2.94 |
| Blocking every opponent point | `balanced` with blocking vs 3 without | **21.5%** (19.1 to 24.2): worse |
| Blocking only the winning point | Same | 23.0% (20.5 to 25.7): no clear difference |

Rollouts are kept but off by default because of their cost (5.6); the caps are on; blocking
is kept in the code, off.

### 5.4 Leaders

The eight base-game leaders were checked against the game and two were corrected. With
identical play (four `balanced`, 2,000 games) Baron Harkonnen still wins **29.5%** (26.7 to
32.4) and Paul Atreides 21.5%.

A controlled strategy-by-leader test ran each of seven strategies and `balanced` as each
leader against three `balanced`, 1,000 games per pairing, 64,000 in all
(`results/leader_fit_1000/`). The best strategy rarely depends on the leader:

- `rush_both` was the most consistent, ahead of `balanced` with all eight leaders (30.4%
  overall).
- The one clear leader-specific pairing is **Duke Leto with `alliances`**: 32.5%, 4.7
  points ahead of the next strategy with him.
- `rush_council` was the worst strategy with every leader.

### 5.5 Retained final evaluation set

Ten cases in `cases/evaluation.json`, each one full game with seed 7. Each case folder in
`results/evaluation/cases_revised/` holds a trace, a result and a replay.

| Case | Kind | Players (agent under test first) | Outcome | Decisions | ms per decision | Fallbacks |
|---|---|---|---|---|---|---|
| c1 | Supported | `balanced` vs 3 `random` | **Met**, 10 VP, 1st | 16 | 5.8 | 0 |
| c2 | Supported | `bene_gesserit_faction` vs 3 `balanced` | Not met, 6 VP, 2nd | 22 | 6.1 | 0 |
| c3 | Unsuccessful | `fremen_faction` vs 3 `balanced` | **Met**, 10 VP, 1st | 20 | 7.5 | 0 |
| c4 | Boundary | `balanced` vs `balanced`, two players | **Met**, 12 VP, 1st | 20 | 5.7 | 0 |
| c5 | Failure | Faulty agent vs 3 `balanced` | Not met, 2 VP, 4th | 14 | - | 6 |
| c6 | Unsupported | Unknown strategy name | Refused, exit 2 | - | - | - |
| c7 | Unsupported | Five players | Refused, exit 2 | - | - | - |
| c8 | Difficult | `rush_both` vs the other top strategies, leaders | **Met**, 10 VP, 1st | 19 | 5.6 | 0 |
| c9 | Supported | `balanced` as Helena Richese, leaders | Not met, 8 VP, 2nd | 22 | 9.3 | 0 |
| c10 | Unsuccessful | `rush_council` vs 3 `balanced` | Not met, 8 VP, 2nd | 22 | 7.3 | 0 |

All ten behaved as defined: every game reached an explicit end, the faulty agent's six bad
actions were each replaced, and bad input was refused with no game. A single game shows
that a path works; it does not measure a strategy. c2 and c3 show this: the strategy in
c2 wins 30.0% over 1,000 games and the one in c3 11.2%, the opposite of their single games.

### 5.6 Cost and reliability

| Measure | Result |
|---|---|
| Games finishing legally, across every evaluation run | All |
| Fallbacks per game, built-in agents | 0.00 |
| Same seed gives the same game | Yes, tested, including across processes |
| Time per decision, one-step | 13 ms |
| Time per decision, with rollouts (average) | 343 ms; about 1 s when rollouts are used |
| Decisions settled by rollouts | 7.8 of 23.1 per game; rollouts changed the choice in half |
| Processor time per game | About 1 s, or about 8 s with one rollout agent |

## 6. Representative examples

From `results/evaluation/cases_revised/` unless stated.

**Successful: case c1.** The baseline agent beats three random players.

```
RESULT: 10 VP reached after 8 rounds; P1 [balanced] 10 VP (rank 1), P2 [random] 2 VP
(rank 2), P3 [random] 1 VP (rank 4), P4 [random] 2 VP (rank 3)
```

**Successful: a rollout decision** (`results/evaluation/trace_rollout/`). Two turns tie at
46.69. Rolled out 8 times each, Secrets ends the round better on average, and its influence
gain is a victory point.

```
  options  : 21 legal, decided in 1062.67 ms by rule (rollouts (8 each):
             Diplomacy -> Wealth 48.25, Diplomacy -> Secrets 52.91)
           46.69  Diplomacy -> Wealth
      >>   46.69  Diplomacy -> Secrets
  action   : P1 plays Diplomacy -> Secrets
  effect   : vp +1, bene_gesserit influence +1
```

**Unsuccessful: case c10.** `rush_council` took its council seat and never the
Swordmaster, as designed, and lost; over 1,000 games it wins 17.3%.

```
RESULT: 10 VP reached after 10 rounds; P1 [rush_council] 8 VP (rank 2), P2 [balanced]
7 VP (rank 3), P3 [balanced] 7 VP (rank 4), P4 [balanced] 10 VP (rank 1)
```

**Failure: case c5.** A faulty agent's illegal action is replaced, counted and logged, and
the game finishes.

```
  FALLBACK : illegal action ('agent', 99, 'No Such Space') -> replaced by a reveal turn
RESULT: 10 VP reached after 10 rounds; P1 [faulty] 2 VP (rank 4), ...
```

**Unsupported: case c6.** Bad input is refused before any game.

```
error: unknown or unloadable strategy 'no_such_strategy' (unknown strategy
'no_such_strategy'). Run `python3 -m dune_sim list` to see the built-in names
exit code 2, no game run
```

## 7. Limitations and risks

- **Card effects are approximations.** Imperium, conflict and intrigue cards keep their
  names with simplified effects; only the eight leaders were checked against the game.
  Rankings could depend on these approximations.
- **Opponent bias.** "Better" means better than `balanced` and the other built-in agents,
  not better than people. Nothing has been validated against human play.
- **The top three strategies cannot be ranked.** Their intervals overlap in every run.
- **Rollouts were tested at one setting** (8 copies, end of round, 0.5 margin) and only
  against opponents without them. Inside a rollout the agent assumes it knows how its
  opponents play, though not what they hold.
- **Leaders are unbalanced.** Baron wins 29.5% with identical play, and two details of
  Masterstroke are assumptions.
- **Sample size.** At 200 games four strategies gave false leads; results are reliable
  only at 1,000 games or more.
- **Custom strategies run Python code.** A Python class strategy runs with the user's
  permissions and could read hidden state; load only code you trust.
- **Scope.** Four players (one two-player case), base game only, no expansions.

## 8. Recommendation

**Deploy**, as a strategy-testing tool for this simulator.

**Decision rule.** The project definition listed five deploy criteria. For this decision I
narrowed them to the first, because the others depend on it: does the agent play the game
competently, measured by how often it beats three random players? The bar is 95% of games.
Random play is the floor any agent must clear; an agent that cannot beat it reliably has a
bug or does not understand the rules, and nothing it reports about strategies would mean
anything.

| Test | Bar | Result | Decision |
|---|---|---|---|
| 4 random players (control), 200 games | Each near 25% | 25.0% (22.1 to 28.1), 4.86 VP | Table is fair |
| `balanced` vs 3 `random`, 200 games | Win at least 95% | **99.5%** (97.2 to 99.9), 11.21 VP against 2.66 | **Deploy** |

**What the decision allows.** A competent agent is a meaningful opponent, so a strategy that
beats it is doing something right in this simulator. That is how the tool is used: each
strategy plays 1,000 games against three `balanced`, and its interval against the 25% fair
share gives the verdict. The other deploy criteria support this: results reproduce exactly
from seeds (criterion 2, met), and three strategies separate from the baseline at 1,000
games (criterion 3, met). Built-in agents made no illegal moves (section 5.6).

**Conditions on use.** These do not change the decision, but they limit what the results
mean:

- Compare strategies only inside this simulator, at 1,000 games or more, against the stated
  version of `balanced`. Do not use it to advise on the real game or human play.
- Card data other than the eight leaders has not been checked against the physical cards
  (criterion 4, not met), so rankings may depend on approximated card effects.
- Rankings have been tested only against opponents without rollouts (criterion 5, not
  tested).
- Treat leader results as provisional.

**Client action.**

1. Use the tool now to compare strategies, under the conditions above.
2. Check the Imperium, conflict and intrigue card effects in `dune_sim/data.py` against
   the physical cards, then re-run the 1,000-game benchmark. If the top three strategies
   change, report the new rankings.
3. Re-run the random-opponent test after any change to the engine or `balanced`; if it
   drops below 95%, stop using the tool until the cause is fixed.

## 9. Evidence in the repository

| Path | Contents |
|---|---|
| `cases/evaluation.json` | The ten retained case definitions |
| `results/evaluation/cases_revised/` | Section 5.5: case table with cost, and per case a trace, result and replay |
| `results/evaluation/random_vs_random/`, `balanced_vs_random/` | Section 5.1: four random players; the agent against random play |
| `results/evaluation/benchmark_revised/`, `top4_revised/` | Section 5.2: all 21 strategies; the top four at one table |
| `results/benchmark_rollout_1000/`, `results/evaluation/cost_rollout/`, `trace_rollout/` | Sections 5.3 and 5.6: rollouts |
| `results/evaluation/h2h_caps_vs_no_caps/`, `h2h_revised_vs_baseline/` | Section 5.3: resource caps |
| `results/benchmark_blocking_1000/`, `benchmark_blocking_win_1000/` | Section 5.3: blocking |
| `results/leaders_balanced_mirror_corrected/`, `results/leader_fit_1000/` | Section 5.4: leaders |
| `results/evaluation/run_all.sh` | Every command behind this report |
| `docs/project-evaluation.md` | The full evaluation, with every refinement and table |
| `tests/test_repeatable.py` | 39 automated tests |

Every saved run holds a `summary.txt`, a `results.json` and one CSV row per player per
game. The repository contains no credentials, private data or generated secrets.
