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
  #text(blue, size: 25pt)[*Homework 10*] \

  Toffalini Leonardo
]

#exercise[
  For which parameters $a in RR$ does the $x_(n+1) = a x_n (1 - x_n)$ discrete
  dynamical system has a $2$-periodic orbit? Determine it's stability.
]

#solution[
  We need to solve the following system of equations:
  $
    cases(
      y &= a x (1 - x),
      x &= a y (1 - y).
    )
  $

  Substituting the first equation into the second we get $x = a^2 x (1 - x) (1
  - a x (1 - x))$. After simplifications the equation looks as follows:
  $
    0 = a^3 x^3 - 2 a^3 x^2 + (a^3 + a^2) x^2 - a^2.
  $

  Here we already divided by $x$, but we note that $x = 0$ is a trivial
  solution. One can then guess the other simple solution of the quartic
  equation to be $x = 1 - 1/a$. Dividing the cubic with the factor $x - (1 -
  a/a)$ we get
  $
    0 = a^2 x^2 - a(a+1) x + a + 1.
  $

  The discriminant is $D = (a+1)(a-3)$, meaning that for $x$ to be real we need
  $a <= -1$ or $a >= 3$.

  For the stability we need to determine $abs(f'(x) dot f'(y))$. Since $f'(x) =
  a - 2 a x$, we have
  $
    f'(x) dot f'(y) &= (a - 2 a x) (a - 2 a y) \
    &= a^2 (1 - 2 x) (1 - 2y) \
    &= a^2 (1 - 2 (x + y) + 4 x y).
  $

  Now we dont want to deal with the complicated formulas for $x$ and $y$, but
  we can use Viete's formulas to get the values of $x+y$ and $x dot y$. We know that
  $
    x + y &= (a + 1)/a, quad "and" quad x dot y &= (a+1)/a^2.
  $

  Substituting these expression into the previous equation we get
  $
    f'(x) dot f'(y) &= a^2 (1 - 2 (a+1)/a + 4 (a+1)/a^2) \
    &= -a^2 + 2 a + 4.
  $

  For the asymptotic stability we need 
  $
    abs(f'(x) dot f'(y)) &< 1 \
    <==> -1 < -a^2 + 2 a + 4 &< 1
  $

  After solving the quadratic for $a$ we get that this holds exactly when $3 < a < 1 + sqrt(6)$.
]
