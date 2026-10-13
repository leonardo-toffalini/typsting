#import "@preview/thmbox:0.3.0": *
#import "@preview/lilaq:0.5.0" as lq
#import "@preview/cetz:0.4.2"
#show: thmbox-init()

#set text(font: "Times New Roman")
#set page(numbering: "1")

#show math.equation.where(block: false): box

#let exercise-counter = counter("exercise")
#show: sectioned-counter(exercise-counter, level: 1)
#let exercise = exercise.with(counter: exercise-counter)

#let solution = proof.with(
    title: "Solution", 
)

#align(center)[
  #text(blue, size: 25pt)[*Homework 5*] \

  Toffalini Leonardo
]




#exercise[
  A lion is chasing 100 gnus. The utility of a gnu is the expected value of the
  random variable that has value -1 if the gnu is caught by the lion, and 0
  otherwise. The players are the gnus, and each of them has two possible
  strategies: Run or Fight. If the number of gnus fighting is 0, then the lion
  will catch a random gnu, so the utility of each gnu is -1/100. If k>0 gnus
  fight, then they succeed to chase the lion away with probability k/101.
  However, if they do not succeed, then the lion catches a random fighting gnu.
  Find the socially optimal, pareto-optimal, and pure Nash-equilibrium
  strategy-vectors for the gnus.
]

#solution[
  Calculating the socially optimal strategy we need to calculate the utility sum:

  case $k = 0$:
  $
    sum_(i = 1)^(100) u_i = sum_(i=1)^100 -1/100 = -1
  $

  case $k > 0$:
  $
    sum_(i=1)^100 u_i = sum_(i=1)^(100-k) 0 + sum_(i=1)^k -(101 - k)/(101 k) = k/101 - 1
  $

  This is clearly maximal when $k = 100$, achieving the total utility of $-1/101$.

  For finding the Paretor optimal strategies we first start by examining the
  case when all gnus run, in this case all gnus achieve a utility of $-1/100$,
  however, if all gnus changed to fighting, then all gnus would recieve a
  utility of $-1/(101 dot 100)$ which is better for all gnus.

  In the case where at least one gnu is fighting, for a gnu which is running it
  has utility $0$, and switching to fighting would lower this utility to some
  negative number. For a fighting gnu in this scenario, if it were to fight,
  they would get a higher utility but at the expense of making every other
  fighting gnu have a lower utility.

  In summary, when $k >= 1$, there is no other strategy which has at least as
  good utility for all gnus and strictly better utility for one gnu, meaning
  that $forall k >= 1$ the strategy where $k$ gnus fight is Pareto optimal.
  That is, the set of Pareto optimal strategies is ${s in {R, F}^100 : exists i
  "such that" s_i = F}$.

  The pure Nash equilibria of this game is the case when all gnus choose to
  run. Since for a single gnu in the case when every other gnu runs it is
  better off running too instead of being the sole fighter, in the case when
  there are other fighting gnus it is still better off running, guaranteeing a
  utility of $0$.
]

#pagebreak()

#exercise[
  Consider the following Pollution Game. There are n players, and each of them
  can choose between a polluting (P) and an environment-friendly (E) strategy.
  Polluting costs 2 for the player, but it also inflicts a cost of 1 to every
  other player. Being environment-friendly costs 3, but does not inflict any
  cost to other players. Thus, if k denotes the number of players that play
  strategy (P), then the utility of a player playing strategy (P) is –k-1,
  while the utility of a player playing strategy (E) is –k-3. Find the socially
  optimal, pareto-optimal, and pure Nash-equilibrium strategy-vectors for all
  n>1.
]

#solution[
  The sum of the utilities is
  $
    sum_(i=1)^n u_i &= sum_(i=1)^k (-k-1) + sum_(i=k+1)^n (-k-3) = -k(k+1) -(n-k)(k+3) \
    &=-k^2 - k - n k + k^2 - 3n + 3k = (2 - n)k - 3n
  $

  For $n = 2$, it actually doesnt matter what the two players play, they will
  get the same cumulative utility in the end, so all strategies are socially
  optimal in this case.

  For $n > 2$, the $(2 - n)k$ part is negativ, so it is in our best interest to
  minize $k$, that is, the socially optimal strategy is if everyone plays E
  strategy.

  Like in the previous problem, each strategy with at least one player playing
  E is Pareto optimal. The strategy where everyone plays P is not paretor
  optimal since everyone recieves a ulity of $-n-1$, while when everyone plays
  E everyone recieves $-3$, and if $n > 2$ we have $-n-1 < -3$, so the all E
  strategy is strictly better than the all P strategy.

  For any other strategy where $k < n$, for any E player switching to P
  strictly decreases the utility of all other players, while any P player
  switching to E decreases their own utility, so there is no strategy that is
  at least as good for all players and strictly better for a single player in
  the case when at least one player is playing E.

  The pure Nash equilibrium is if everyone plays the P strategy, since for a
  single player with $k$ other players are polluting the player has utility
  $-(k+1) - 1$ if they play P and utility $-k-3$ if they play E, and clearly $-k
  - 2 > -k -3$, so every rational player will choose to play P.
]

