(** Decision trees: how a trained model is stored, and how it predicts.

    A tree is plain data. Training ({!Learner}) makes a tree; this module
    only reads trees. The leaves hold a value of type ['p] ("payload"). The
    learner chooses it: a class label, a class distribution, a mean, ... *)

type 'p t =
  | Leaf of 'p
  | Node of { question : Question.t; yes : 'p t; no : 'p t }
      (** Ask [question]. If the answer is [true], go to [yes]; else go to
          [no]. *)

val predict : 'p t -> Dataset.row -> 'p
(** Start at the root. Follow the answers down to a leaf, and give its
    payload. Note: [predict tree] (partial application) is a function
    [Dataset.row -> 'p], which is what {!Eval} calls a predictor. *)

val depth : 'p t -> int
(** Number of questions on the longest path. [depth (Leaf _) = 0]. *)

val size : 'p t -> int
(** Number of nodes plus number of leaves. *)

val num_leaves : 'p t -> int

val map : ('a -> 'b) -> 'a t -> 'b t
(** Apply a function to each leaf payload. The questions do not change. *)

val fold : ('p -> 'acc) -> (Question.t -> 'acc -> 'acc -> 'acc) -> 'p t -> 'acc
(** [fold leaf node t] replaces each [Leaf p] with [leaf p] and each
    [Node] with [node question yes_result no_result]. You can write
    [depth], [size], [num_leaves] and [map] with [fold]. *)

val to_string : string array option -> ('p -> string) -> 'p t -> string
(** [to_string feature_names show t] is a multi-line drawing of the tree,
    one node per line, indented by depth. [show] prints a leaf payload.
    Pass [Some names] to print feature names, or [None] to print
    ["x0"], ["x1"], ... *)
