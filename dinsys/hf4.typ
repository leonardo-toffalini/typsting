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
  Determine the stability of the origin in the following system. Is there a
  global homeomorphism between the non-linear and the corresponding linear
  system?
  $
    cases(
      dot(x)&= 1/2 x - y - 1/2 (x^3 + y^2 x),
      dot(y)&= x + 1/2 y - 1/2 (y^3 + x^2 y)
    )
  $
]

#solution[
  As hinted we will transform the system to use polar cooardinates, that is $x
  := r cos phi$ and $y := r sin y$. With this we can rewrite the system as
  $
    cases(
      r/2 cos phi - r sin phi - 1/2 r^3 cos phi &= dot(x) = dot(r) cos phi - r dot(phi) sin phi,
      r cos phi + r/2 sin phi - 1/2 r^3 sin phi &= dot(x) = dot(r) sin phi + r dot(phi) cos phi.
    )
  $

  Multiplying the two equations by $cos phi$ and $sin phi$, respectively, and summing them we get
  $
     dot(r) = r/2 - r^3 /2 = r/2 (1 - r^2).
  $

  Similarly, we can get that $dot(phi) = 1$. From this we can gather that for
  $r < 1$ we have an unstable focus at $(0, 0)$, for $r = 1$ we have a steady
  orbit, for $r > 1$ the radius spirals back to $r=1$, all the while we have a
  stable angular speed of $1$.

  We can verify our assumptions of the origin being an unstable focus with the
  Hartman--Grobman theorem, which says that if $f' (0, 0)$ is hyperbolic, then
  the original system is locally $C^0$-conjugate to the $z = f'(0, 0) z$ system.

  One can easily calculate that $f'(0, 0) = mat(1/2, -1; 1, 1/2) =: A$, for
  which $lambda_(1, 2) = 1/2 plus.minus i$, so $c(A) = 0, u(A) = 2$, which
  tells us that the linearized system is indeed an unstable focus, so indeed
  the original system's equilibrium point is an unstable focus.

  Clearly, there cannot exist a global homeomorphism between the original
  system and the linearized system, because the original system has a stable
  orbit at $r =2$, which is not true for the linearized system.
]

#pagebreak()

#exercise[
  Does the linearized equation determine the behaviour of the following
  equations in a neighbourhood of the equilibria? If yes, what is the type of
  the steady states?
]

#solution[
  #set enum(numbering: "a)")
  +
    $
      cases(dot(x) &= sin x, dot(y) &= cos y)
    $

    The equilibria points are where $sin x = 0$ and $cos y = 0$, this stands
    exactly when $x = k pi$ and $y = pi / 2 + l pi$.

    The Jacobian of the system is $mat(cos x, 0; 0, - sin y)$, this at the
    equilibria is $mat((-1)^k, 0; 0, (-1)^(l+1))$. The eigenvalues of this matrix
    are $lambda_1 = (-1)^k$ and $lambda_2 = (-1)^(l+1)$, which are both non-zero,
    so the matrix is non-hyperbolic and the Hartman--Grobman theorem does not
    apply. In other words, the linearized equation *does not* determine the
    behaviour of the system around the equilibria.

  +
    $
      cases(dot(x) &= y^2, dot(y) &= y)
    $
    
    The equilibria are $(x, 0)$ for any $x in RR$. At these points the Jacobian
    of the system is $mat(0, 0; 0, 1)$. The eigenvalues of the matrix are
    $lambda_1 = 0$, $lambda_2 = 1$, thus the matrix is non-hyperbolic, so the
    linearized system *does not* determine the behaviour of the system around the
    equilibria.

  +
    $
      cases(dot(x) &= -4 y + 2 x y - 8, dot(y) &= 4 y^2 - x^2)
    $

    The Jacobian of the system is
    $
      mat(
        2y, 2x - 4;
        -2x, 8y
      ).
    $

    In short we can calculate the equilibria as
    $
      4 y^2 - x^2 = 0 <==> (2y - x) (2y + x) = 0 <==> x = 2y "or" x = -2y
    $
    Case 1: $x = 2y$
    $
      -4y + 2 (2 y) y - 8 = 0 <==> 4y^2 - 4y -8 = 0 <==> y^2 - y + 2 = 0 <==> (y - 2) (y + 1) = 0
    $
    so the equilibria are $(x, y) = (4, 2)$ and $(-2, -1)$

    Case 2: $x = -2y$
    $
      -4 y - 4y^2 - 8 = 0 <==> y^2 + y + 2 = 0
    $
    There are no real solution for $y$ in this case.

    
    Now we just need to calculate the Jacobian at these two points and check
    their eigenvalues.

    Case 1: $(x, y) = (4, 2)$
    $
      J = mat(4, 8 - 4; -8, 16) \
      det(J - lambda I) = (4 - lambda)(16 - lambda) + 32 = 0
      <==> (lambda - 8) (lambda - 12) =0
    $

    Thus $lambda_1 = 8$, $lambda_2 = 12$, both are non-zero so the
    Hartman--Grobman theorem applies, and we can say that since both are positive
    this equilibrium point is an unstable node.

    Case 2: $(x, y) = (-2, -1)$
    $
      J = mat(-2, -4 -4; 4, -8) = mat(-2, -8; 4, -8) \
      det(J - lambda I) = (-2 -lambda) (-8 - lambda) + 32 = 0
    $

    $
      ==> lambda_(1, 2) = -5 plus.minus i sqrt(23)
    $

    Both eigenvalues are non-zero and their real parts are negative, thus
    Hartman--Grobman says that this equilibrium point is a stable focus.

  #set enum(numbering: "1.")
]

// #pagebreak()
//
// #exercise[
//   Determine the stability of the equilibria in the following system when $alpha
//   != 0$ and $alpha != -1$.
//   $
//     cases(dot(x) &= alpha x - y + x^2, dot(y) &= x + alpha y + x^2)
//   $
// ]
//
// #solution[
//
// ]
//
