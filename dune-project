(lang dune 3.0)

(name functional-decision-trees)

(generate_opam_files true)

(source
 (github liujonathan24/functional-decision-trees))

(package
 (name functional-decision-trees)
 (synopsis "Decision trees in OCaml, built from modules and functors")
 (depends
  (ocaml
   (>= 4.14))
  dune))
