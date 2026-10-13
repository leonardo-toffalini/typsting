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
  #text(blue, size: 25pt)[*Homework 4*] \

  Toffalini Leonardo
]




#exercise[
  Prove that in the k by k version of Tic-Tac-Toe the second player has a
  non-losing strategy if k is at least 4.
]

#solution[
  We can consider the TTT game as a Maker-Breaker game if our only aim for the
  second player is to not lose, since the second player's non-losing strategy
  is the same as a winning strategy for Breaker.

  Thus, we only need to show that Breaker has a winning strategy as the second
  player in the $n times n$ TTT game. It comes in handy that we just learned
  about the Erdős--Selfridge theorem, which says that Breaker has a winning
  strategy as the second player if
  $
    sum_(X in cal(E)) 2^(- abs(X)) < 1/2.
  $

  In our case $abs(X) = n$ for any $X in cal(E)$ and $abs(E) = 2 n + 2$, so the
  sum just becomes $2 (n + 1) dot 2^(-n)$. Clearly this expression is smaller
  than $1/2$ for any $n > 4$. For $n = 4$ the expression evaluates to $10/16 > 1/2$
  and for $n=5$ it is $12/36 < 1/2$.
]

#pagebreak()

#exercise[
  Show that the second player has a non-losing strategy in the game that has the
  same rules as Hex, but played on an n by n ($n >= 2$) square grid (where two
  squares are adjacent if they share a side)  
]

#solution[
  Let the second player's strategy be that wherever the first player puts it's
  token, the second player puts one of their tokens into the rightmost
  non-occupied square, or into a random row's rightmost square which row does
  not yet have a token of from the second player (thus from the first player
  neither).

  It is clear to see that if the first player's first token in a row is not the
  rightmost square, then that row will be blocked off and it cannot reach the
  right side from that row any longer. Thus we argue that the first player
  needs to connect to the right side of the board through a row which's first
  token was one from the first player placed at the right edge of the board. In
  this case the second player will put a token to the left of this token, since
  that is the non-occupied right most square.

  We can see that the first player is not any closer to winning by placing this
  token at the right edge of the board, since to win they would need to connect
  a path to this square, but that can only be done from up or down, because the
  left square was occupied in the next move. However, those empty neighbouring
  squares are on the edge aswell, meaning that to connect to this square on the
  edge, the first player would need to create a path to the right edge again,
  which is just as hard as the original problem. 

  In conclusion, if the second player follows this blocking strategy, they can
  force the first player to have two choices:
  1. Put a token in a row not to the right edge. In this case that row will be
     blocked by the second player.
  2. Put a token in a row to the right edge. In this case the left connection
     of this square will be blocked and the first player is not better off.

  Maybe it is important to note that this argument does apply directly to the
  hexagonal grid, because the hexagons have more neighbours, and blocking the
  left neighbour doesnt work because it has 2 left neighbours.
]

