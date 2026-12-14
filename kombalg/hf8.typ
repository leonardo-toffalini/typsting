#import "@preview/thmbox:0.3.0": *
#import "@preview/lilaq:0.5.0" as lq
#import "@preview/cetz:0.4.2"
#import "@preview/intextual:0.1.0": flushr, intertext-rule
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

#let div(x) = $"div"(#x)$

#align(center)[
  #text(blue, size: 25pt)[*Homework 8*] \

  Toffalini Leonardo
]

#exercise[
  Give an algorithm for the edit distance between two DNA sequences
  $overline(a_1 a_2 ... a_k)$ to $overline(b_1 b_2 ... b_m)$, given that
  inserting a character costs $alpha$, deleting a character costs $beta$,
  substituting $x$ with $y$ costs $c(x, y)$.
]

#solution[
  Let $d[i, j]$ denote the cost of editing $overline(a_1 a_2 ... a_j)$ to
  $overline(b_1 b_2 ... b_i)$. Clearly, $d[0, 0] = 0$, and $d[0, j] = j dot
  beta$, and $d[i, 0] = i dot alpha$. Since in the first case we do not have to
  do anything, in the second case we need to delete all characters of
  $overline(a_1 ... a_j)$, in the third case we need to add all characters of $overline(b_1 ... b_i)$.

  For $i, j >= 0$
  $
    d[i, j] = cases(
      d[i - 1, j - 1] quad "if" quad a_i = b_j,
      min {d[i-1, j] + beta, d[i, j-1] + alpha, d[i-1, j-1] + c(b_i, a_j)}.
    )
  $

  We can fill the DP table left to right, top to bottom, meaning in increasing
  lexicographic order of $(i, j)$.

  The time complexity of the algorithm is $O(k dot m)$.
]
