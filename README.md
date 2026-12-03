# functional-decision-trees

Decision trees in OCaml. The design uses modules, signatures and functors.

## Setup

You need OCaml (4.14 or later), dune and, if you want them, utop and an editor
plugin. The usual way is opam:

```bash
opam init                       # first time only
opam switch create . 5.2.0      # local switch in ./_opam (or use an existing switch)
eval $(opam env)
make deps                       # installs what the .opam file lists
opam install utop ocaml-lsp-server ocamlformat   # optional tools
```

## Commands

| Command     | What it does                                              |
|-------------|-----------------------------------------------------------|
| `make`      | Compile everything (`dune build`)                         |
| `make test` | Run `test/test_dtree.ml`. Unfinished stubs show as `TODO` |
| `make run`  | Run the demo `bin/main.ml` on `data/toy.csv`              |
| `make utop` | Open utop with the library loaded                         |
| `make fmt`  | Format the code (needs ocamlformat)                       |
| `make clean`| Remove `_build/`                                          |

## Layout

```
dune-project, dune        build configuration (dune generates the .opam file)
src/                      the library "dtree"; each module has a .mli (interface) and a .ml
  dataset.mli             (3) data: rows, labels, cheap views of a dataset
  resample.mli            (3) splits of the data: holdout, k-fold, stratified, bootstrap, ...
  metric.mli              (2) impurity metrics: Gini, entropy, variance, or your own
  question.mli            (1) the test at an inner node, e.g. "size <= 2.5"
  tree.mli                (1) the tree data type and prediction
  learner.mli             (1) training: a functor over the metric
  eval.mli                accuracy, MSE, cross-validation
bin/main.ml               demo: load CSV -> cross-validate -> print the tree
test/test_dtree.ml        tests; they are also the spec for the stubs
data/toy.csv              a small made-up dataset
```

Start with the `.mli` files. They say what each function must do. The `.ml`
files are stubs (`failwith "TODO: ..."`). Fill them in, and `make test`
shows the progress.

A good order: `Metric` -> `Dataset` -> `Question` -> `Tree` -> `Learner` ->
`Resample` -> `Eval`.

## How the pieces connect

```
                 Metric.S  (any impurity metric)
                     |
                     v
Dataset.t --> Learner.Make(M).train --> 'p Tree.t --> Tree.predict --> predictor
    |                                                                      |
    +--> Resample.kfold, ... --> folds --> Eval.cross_validate <-----------+
```

```ocaml
open Dtree

module Gini = Metric.Of_classification (Metric.Gini) (String)  (* 1. pick a metric *)
module Gini_learner = Learner.Make (Gini)                       (* 2. make a learner *)

let data = Dataset.of_csv "data/toy.csv"
let fit d = Tree.predict (Gini_learner.train ~leaf:Learner.majority d)

let scores =
  Eval.cross_validate ~strategy:(Resample.kfold ~k:5) ~fit ~score:Eval.accuracy data
```

## "Classes and inheritance" in OCaml

OCaml has classes, but idiomatic OCaml (and COS 326) uses the module system.
This table maps the OOP words to the OCaml words:

| OOP idea                              | OCaml version                                 | Where in this project                        |
|---------------------------------------|-----------------------------------------------|----------------------------------------------|
| Interface / abstract class            | Module type (signature), `module type S = sig ... end` | `Metric.S`, `Metric.CLASSIFICATION`, `Learner.S` |
| Class that implements an interface    | Module that matches the signature             | `Metric.Gini`, `Metric.Variance`             |
| Private fields                        | Abstract type in the `.mli` (`type 'y t`)     | `Dataset.t`: nobody outside sees the views   |
| Generic class / dependency injection  | Functor: a module that takes a module         | `Learner.Make (M : Metric.S)`                |
| Subclass that overrides one method    | Functor that fills in the rest                | `Metric.Of_classification (C) (L)`           |
| Inheritance of an interface           | `include S` in a signature                    | not needed yet (see below)                   |
| Type parameter of a generic class     | `type label` in a signature, `with type label = ...` to fix it | `S with type label = L.t`   |
| Strategy pattern                      | A plain function value                        | `Resample.strategy`, `Eval.predictor`        |

The three parts that you named:

1. **Store, predict, train.** `Tree` is only data plus `predict`; it knows
   nothing about training. `Learner.Make` does the training. The leaf payload
   type `'p` is free, so the same code can give class labels
   (`~leaf:Learner.majority`), class probabilities (`~leaf:Learner.distribution`)
   or regression values (`~leaf:Learner.mean`).
2. **Arbitrary metric.** A metric is any module that matches `Metric.S`
   (`type label`, `name`, `impurity`). For a classification metric you can
   write only `of_proportions : float list -> float` and lift it with
   `Metric.Of_classification`. The learner never changes.
3. **Views and splits.** `Dataset.t` is a view: shared rows plus an index
   array. `filter`, `partition`, `subset` and `shuffle` only make new index
   arrays, so the learner can partition at each node and `Resample` can make
   many folds without copies. A split strategy is any function
   `'y Dataset.t -> 'y fold list`.

Later, `include` is useful if you want, for example, a signature for "any
model" that a tree learner and a random forest both satisfy:

```ocaml
module type MODEL = sig
  type label
  type t
  val fit : label Dataset.t -> t
  val predict : t -> Dataset.row -> label
end

module type TREE_MODEL = sig
  include MODEL              (* "inherits" fit and predict *)
  val depth : t -> int       (* and adds more *)
end
```
