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
  #text(blue, size: 25pt)[*Homework 11*] \

  Toffalini Leonardo
]

#exercise[
  Determine for which $lambda in RR$ parameter values does a bifurcation appear
  in the following two dimensional problems. Draw the phase portrait for
  different parameter values.
]

#solution[
  #figure(
    image("11-4.jpeg", width: 80%),
    caption: [Solution.]
  )<fig:11-4>
]

#pagebreak()

#exercise[
  Decide that in the following systems which type of bifurcation appears
  $
    cases(
      dot(x) &= lambda + 10 x^2,
      dot(y) &= x - 5y
    )
  $

  $
    cases(
      dot(x) &= lambda x + y - x^3,
      dot(y) &= -x + lambda y - y^3
    )
  $
]

#solution[
  In the first problem let $u := -10 x$, then $dot(u) = -10 dot(x) = -10 lambda -
  100 x^2 = - 10 lambda - u^2$. \
  Also let $v := - 10y$, then $dot(v) = -10 dot(y) = -10 x + 50 y = u - 5 v$.
  Finally, let $mu := -10 lambda$.

  With the above two new variables we have transormed the original system into

  $
    cases(
      dot(u) &= mu - u^2,
      dot(v) &= u - 5v.
    )
  $

  In this new system we see already that this is a saddle-node (fold) type
  bifurcation, with the only difference is that in the $lambda, x$ plane the
  right facing parabola is now left facing because of the minus sign and it is
  squished by a factor of $10$.

  The dynamics of the $y$ component do not change the behaviour of the system
  regardless of the value of $lambda$.
]

#solution[
  In the second problem we will apply polar transformation. After a lengthy
  calculation with multiple applications of the double angle trigonometric
  formulas, we finally get
  $
    dot(r) &= lambda r - r^3 (sin^4 phi + cos^4 phi) \
    &= lambda r - r^3 (1 - 1/2 sin^2 (2 phi))
  $
  and 
  $
    dot(phi) = -1 + r^2 /4 sin (4 phi).
  $

  Clearly, $1/2 <= 1 - 1/2 sin^2 (2 phi) <= 1$, thus
  $
    lambda r - r^3 <= dot(r) <= lambda r - r^3/2.
  $

  For $lambda = 0$ only $r = 0$ is an equilibrium point. For $lambda < 0$ there
  are no equilibria, since $dot(r) <= lambda r - r^3/2 < 0$.

  For $lambda > 0$, we cannot give an exact $r$ and $phi$ which would be a periodic orbit, but we
  can us the (weak) Poincare–Bendixson theorem, because if $r = sqrt(lambda)$, then
  $
    0 = lambda r - r^3 <= dot(r)
  $
  and if $r = sqrt(2 lambda)$, then
  $
    dot(r) <= lambda r - r^3/2 = 0.
  $

  By the previous we see that when $lambda > 0$ there is an annulus $r in
  [sqrt(lambda), sqrt(2 lambda)]$ that is positively invariant, since when $r <
  sqrt(lambda)$, then $dot(r) > 0$ and when $r > sqrt(2 lambda)$, then $dot(r)
  < 0$. See @fig:11-6c.

  Now we only need to show that there are no equilibria inside the annulus. We
  can see that for points inside the annulus, i.e. $r in [sqrt(lambda), sqrt(2 lambda)]$
  $
    dot(phi) = -1 + r^2 / 4 sin(4 phi) <= -1 + r^2 /4 <= -1 + lambda/2.
  $
  So if $lambda < 2$ then $dot(phi) < 0$ for any point inside the annulus,
  therefore there are no equilibra inside.

  Finally, by the Poincare--Bendixson theorem we get that there must be a
  periodic orbit inside the annulus for $0 < lambda < 2$.

  In conclusion we have that for $lambda < 0$ the origin is a stable focus, for
  $0 < lambda < 2$ the origin becomes an unstable focus and a stable periodic
  orbit appears somewhere inside $r in [sqrt(lambda), sqrt(2 lambda)]$.

  This is a Andronov--Hopf type bifurcation (pelda 6.6).

  #figure(
    image("11-6.jpeg", width: 50%),
    caption: [Solution.]
  )<fig:11-6c>
]
