(** Ways to cut one dataset into (train, test) pairs.

    Every function here only makes {e views} (see {!Dataset}), so no rows
    are copied. *)

type 'y fold = { train : 'y Dataset.t; test : 'y Dataset.t }
(** One train/test pair. *)

type 'y strategy = 'y Dataset.t -> 'y fold list
(** A strategy is any function from a dataset to a list of folds. To add a
    new strategy, write a new function of this type. No registration is
    necessary. *)

(** The [seed] argument of the random strategies: [Some s] gives the same
    folds every time, [None] gives different folds on each call. *)

val holdout : int option -> float -> 'y strategy
(** [holdout seed test_fraction] makes one fold. Shuffle, then put
    [test_fraction] of the rows (rounded down) in [test] and the rest in
    [train].
    @raise Invalid_argument if [test_fraction] is not in [\[0, 1\]]. *)

val kfold : int option -> int -> 'y strategy
(** [kfold seed k] makes [k] folds. Shuffle, then cut the rows into [k] parts of almost equal
    size. Fold [i] tests on part [i] and trains on all other parts. Each
    row is in exactly one test set.
    @raise Invalid_argument if [k < 2] or [k > length]. *)

val stratified_kfold : int option -> int -> 'y strategy
(** [stratified_kfold seed k] is like {!kfold}, but each test part has (almost) the same label
    proportions as the full dataset. Use it for classification with
    unbalanced classes. *)

val leave_one_out : 'y strategy
(** One fold per row. The test set of fold [i] is row [i] only. *)

val bootstrap : int option -> int -> 'y strategy
(** [bootstrap seed rounds] makes [rounds] folds. For each fold, [train] has [length d] rows sampled
    with replacement, and [test] has the rows that were never sampled
    ("out of bag"). This is the base of random forests. *)
