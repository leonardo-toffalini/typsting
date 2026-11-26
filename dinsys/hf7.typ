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

#align(center)[
  #text(blue, size: 25pt)[*Homework 4*] \

  Toffalini Leonardo
]

#exercise[
  Determine the local phase portrait at the origin of the following system by
  using center manifold reduction.
  $
    cases(
      dot(x)&= - x y,
      dot(y)&= -y + x^2 - 2 y^2
    )
  $
]

#solution[
  We can quickly verify that $f'(0, 0) = mat(0, 0; 0, -1)$, and that $E_s =
  "span"{(0, 1)}$, and $E_c = "span"{(1, 0)}$.

  Let us search for $psi$ in the form of $psi(x) = a_2 x^2 + a_3 x^3 + dots$,
  since $a_1$ and $a_0$ must be zero because $psi(0) = 0$ and $psi'(0) = 0$. Be
  the invariance of the central manifold we can set $y = psi(x)$, and with this
  we get the following equation for $psi$:
  $
    &dot(y) = psi'(x) dot dot(x) = - psi'(x) dot x dot psi(x) \
    - psi(x) + x^2 - 2 psi(x)^2 = &dot(y)
  $

  Expanding $psi(x)$ into the power series and focusing only on the
  coefficients of $x^2$ in the equation we get that 
  $
    -a_2 + 1 = 0.
  $

  Thus $a_2 = 1$, with which $psi(x) = x^2 + O(x^3)$. Substituting this
  approximation of $psi$ back into the differential equation for $x$ we get
  $
    dot(x) = -x y = -x psi(x) = -x (x^2 + O(x^3)) = -x^3 + O(x^4).
  $

  Since the $O(x^4)$ components of the power series of $psi$ do not change the
  local phase portrait of the system around the origin, we can say that the
  original system is locally topologically equivalent to the following system,
  which has an asymptotically stable equilibrium point at the origin
  $
    cases(
      dot(x) &= -x^3,
      dot(y) &= -y
    )
  $
]
