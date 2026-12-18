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
  tree                the tree type, prediction, saving and loading
  learner             training, as a functor over the metric
  resample            train/test splits: holdout, k-fold, stratified, LOO, bootstrap
  eval                accuracy, MSE, cross-validation
  forest              random forest: trees on bootstrap samples and random features vote
  boost               gradient boosting (the idea behind XGBoost): many small trees
  file                read and write a file as a list of lines
bin/main.ml           demo: cross-validate, print and save a tree, then a forest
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

## Forests, boosting and saving

The learner has no state of its own. What you save is the model it makes:
a tree, or for a forest or boosting, a list of trees. Models are saved as plain text,
one line for each node, so you can open the file and read it.

```ocaml
(* Fun.id turns string labels into text, and back. *)
let tree = Gini_learner.train ~leaf:Learner.majority data
let () = Tree.save Fun.id "tree.txt" tree
let same_tree = Tree.load Fun.id "tree.txt"

(* A random forest: 100 trees that vote. *)
let forest = Forest.train data
let acc = Eval.accuracy (Forest.predict forest) data
let () = Forest.save "forest.txt" forest

(* Boosting predicts a number, so the labels must be floats. *)
let weights =
  Dataset.map_labels float_of_string (Dataset.of_csv ~label:"weight_g" "data/toy.csv")

let model = Boost.train weights
let mse = Eval.mean_squared_error (Boost.predict model) weights
let () = Boost.save "boost.txt" model
```

Each tree in a forest is trained on a bootstrap sample of the rows, and
at each node it only tries questions about a few random features. The
forest predicts the label that most trees predict.

A boosted model is `base + tree 1 + ... + tree n`. Each new tree is
trained on what the trees before it still get wrong. `Boost` does not
extend `Learner`; it calls the learner once per tree and keeps the trees in
a list.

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
| Object that holds other objects      | A record with a field of another module's type | `Boost.model` holds a `float Tree.t list`        |

## Possible extensions

- Pruning.
- The rest of XGBoost for `Boost`: penalties on leaf values and tree size,
  and other loss functions.
