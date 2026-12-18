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

(** {1 Saving and loading}

    A tree is saved as text, with one line for each node. A node's line
    comes first, then the lines of its [yes] subtree, then the lines of its
    [no] subtree. This is a tree with one question:
    {v
node 0 <= 2.5
leaf a
leaf b
    v}
    [show] turns a leaf payload into text, and [read] turns it back. For
    string labels, both are [Fun.id]. *)

val to_lines : ('p -> string) -> 'p t -> string list
(** [to_lines show t] is the lines that describe [t]. *)

val of_lines : (string -> 'p) -> string list -> 'p t * string list
(** [of_lines read lines] reads one tree from the start of [lines]. The
    result is the tree and the lines after it, so you can read several
    trees from one list (see {!list_of_lines}).
    @raise Failure if the lines do not describe a tree. *)

val list_of_lines : (string -> 'p) -> string list -> 'p t list
(** [list_of_lines read lines] reads trees one after the other until no
    lines are left. {!Boost} and {!Forest} use it to load many trees from
    one file.
    @raise Failure if the lines do not describe a list of trees. *)

val save : ('p -> string) -> string -> 'p t -> unit
(** [save show path t] writes [t] to the file [path]. *)

val load : (string -> 'p) -> string -> 'p t
(** [load read path] reads a tree that {!save} wrote.
    @raise Failure if the file does not hold exactly one tree. *)
