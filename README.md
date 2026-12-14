# functional-decision-trees

COS 326 final project: decision trees in OCaml, built from modules,
signatures and functors.

The library trains CART-style classification and regression trees. The
impurity metric is a functor argument, a dataset is a view (shared rows plus
an index array) so splitting never copies rows, and the evaluation code
(k-fold, bootstrap, ...) works with any model that maps a row to a
prediction.

## Setup

Needs OCaml 4.14 or later and dune. With opam:

```bash
opam init                       # first time only
opam switch create . 5.2.0      # or use an existing switch
eval $(opam env)
make deps
opam install utop ocaml-lsp-server ocamlformat   # optional
```

## Commands

| Command      | What it does                                                   |
|--------------|----------------------------------------------------------------|
| `make`       | Build everything (`dune build`)                                |
| `make test`  | Run `test/test_dtree.ml`; unimplemented functions show as TODO |
| `make run`   | Run the demo `bin/main.ml` on `data/toy.csv`                   |
| `make utop`  | Open utop with the library loaded                              |
| `make fmt`   | Format the code (needs ocamlformat)                            |
| `make clean` | Remove `_build/`                                               |

## Layout

```
src/                  the library (dtree); each module has an .mli and an .ml
  dataset             rows, labels, and cheap views of a dataset
  metric              impurity metrics: Gini, entropy, misclassification, variance
  question            the test at an inner node, e.g. "size <= 2.5"
  tree                the tree type and prediction
  learner             training, as a functor over the metric
  resample            train/test splits: holdout, k-fold, stratified, LOO, bootstrap
  eval                accuracy, MSE, cross-validation
bin/main.ml           demo: load a CSV, cross-validate, print the tree
test/test_dtree.ml    tests
data/toy.csv          small made-up fruit dataset
```

The `.mli` files document every function. Implementation order:
Metric -> Dataset -> Question -> Tree -> Learner -> Resample -> Eval.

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

module Gini = Metric.Of_classification (Metric.Gini) (String)
module Gini_learner = Learner.Make (Gini)

let data = Dataset.of_csv "data/toy.csv"
let fit d = Tree.predict (Gini_learner.train ~leaf:Learner.majority d)

let scores =
  Eval.cross_validate ~strategy:(Resample.kfold None 5) ~fit ~score:Eval.accuracy data
```

## Design

**Storing a tree vs. training one.** `Tree` is plain data plus `predict` and
knows nothing about training; `Learner.Make` builds trees. The leaf payload
type `'p` is a type parameter, so the same learner can produce class labels
(`~leaf:Learner.majority`), class probabilities (`~leaf:Learner.distribution`)
or regression values (`~leaf:Learner.mean`).

**Pluggable metrics.** A metric is any module matching `Metric.S`
(`type label`, `name`, `impurity`). Most classification metrics only depend
on class proportions, so they implement the smaller `CLASSIFICATION`
signature and `Metric.Of_classification` lifts them to a full `Metric.S`.
Adding a metric never touches the learner.

**Views.** `Dataset.t` is shared rows plus an array of row positions.
`filter`, `partition`, `subset` and `shuffle` only build new position
arrays, so the learner can partition at every node and `Resample` can make
many folds without copying data. A split strategy is any function
`'y Dataset.t -> 'y fold list`.

### Modules instead of classes

We used the module system rather than OCaml's object system. Roughly:

| OOP idea                             | OCaml                                          | Here                                             |
|--------------------------------------|------------------------------------------------|--------------------------------------------------|
| Interface / abstract class           | Module type (signature)                        | `Metric.S`, `Metric.CLASSIFICATION`, `Learner.S` |
| Class implementing an interface      | Module matching the signature                  | `Metric.Gini`, `Metric.Variance`                 |
| Private fields                       | Abstract type in the `.mli`                    | `Dataset.t`                                      |
| Generic class / dependency injection | Functor                                        | `Learner.Make (M : Metric.S)`                    |
| Subclass overriding one method       | Functor that fills in the rest                 | `Metric.Of_classification (C) (L)`               |
| Type parameter of a generic class    | `type label` + `with type label = ...`         | `S with type label = L.t`                        |
| Strategy pattern                     | A function value                               | `Resample.strategy`, `Eval.predictor`            |

## Possible extensions

- Random forests, built on `Resample.bootstrap`.
- Pruning, or a regression demo using `Metric.Variance` and `Learner.mean`.
