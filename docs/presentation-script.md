# Presentation script (four minutes)

About 545 words: four minutes at about 140 words a minute, which is a brisk but normal
pace. Times are cumulative. If you run long, cut the sentences in brackets first; that
saves about 15 seconds.

## 1. Problem and agent task (0:00 to 0:40)

A game of *Dune: Imperium* takes about two hours with four players, so no group can play
enough games to tell a good strategy from a lucky one. So I built an agent that plays it
in a simulator, a thousand games at a time.

A player picks a strategy, runs it against three copies of a fixed baseline called
`balanced`, and reads a win rate with a 95% interval. The target was a strategy whose interval sits above 25%,
the fair share. The agent only chooses its own moves: the engine lists the legal moves and
keeps score, and an illegal move is replaced and logged.

## 2. Solution choice (0:40 to 1:30)

The agent is a utility agent. For every legal move it plays the move on a copy of the
game, with hidden cards reshuffled so it can't cheat, and scores the result with a
weighted value function. A strategy is just a set of weights.

When the top moves score almost the same, which happens on about a third of decisions,
it plays each of them to the end of the round eight times, re-dealing the opponents'
hidden hands each time, and takes the best average. The trace on the right is one of
those: two moves tie at 46.69, and the rollouts pick Secrets, which scores a victory point.

This fits because the evaluation needs thousands of games: a normal decision takes 13
milliseconds. [It also handles every card effect by simulation, with no hand-written rules.]

## 3. Evaluation and measurement (1:30 to 2:35)

Each strategy played one seat against three `balanced` agents for 1,000 games on fixed
seeds. A strategy counts as better only if its whole 95% interval clears 25%.

Three strategies clear it: the Bene Gesserit strategy and the two that rush the
Swordmaster, at 28 to 30%. Adding rollouts lifts them to 35 to 37%. Rushing the High
Council seat instead is clearly worse, at 17%.

The retained cases cover the other paths: a faulty agent's illegal moves are replaced and
the game still finishes, and bad input is refused before any game starts.

What this shows: three strategies reliably beat this baseline, and every result repeats
from its seed. What it doesn't show: which of the top three is best, or anything about
the real cards or human players.

## 4. Deployment conditions and limitations (2:35 to 3:20)

These results hold inside this simulator, with simplified card effects, against copies
of my own agents. The biggest risk is that "better" means better than `balanced`, not
better than people. The leaders are also unbalanced: one, Baron Harkonnen, wins nearly
30% with identical play.

For controls: trust a result only at 1,000 games, because 200-game runs gave four false
leads. Every run saves its settings and seeds. [Custom strategies run Python code, so
only load code you trust.] There is no personal data or network access.

## 5. Final recommendation (3:20 to 4:00)

My recommendation is **deploy**. The test I set for that decision is play against random
opponents: the baseline agent has to beat three random players in at least 95% of games. It
won 99.5% of 200 games, and even the low end of the 95% interval, 97.2%, clears the bar.

It's deployed as a tool for comparing strategies inside this simulator, at 1,000 games or
more. The card effects haven't all been checked against the physical cards, and the rankings
haven't been tested against rollout opponents, so it shouldn't be used to advise on the real
game. The client's next step is to check the cards and re-run the benchmark.
