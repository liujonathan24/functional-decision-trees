(** The question at an inner node of a tree, for example
    "is [size <= 2.5]?". The answer is [true] (go to the [yes] subtree) or
    [false] (go to the [no] subtree).

    To add a new kind of question, add a constructor here. The compiler
    then shows each [match] that must handle it. *)

type t =
  | Less_eq of { feature : int; threshold : float }
      (** Is the numeric feature [feature] [<= threshold]? *)
  | Is of { feature : int; category : string }
      (** Is the categorical feature [feature] equal to [category]? *)

val ask : t -> Dataset.row -> bool
(** [ask q row] is the answer to [q] for [row]. If the value has the wrong
    kind ([Cat] for [Less_eq], or [Num] for [Is]), the answer is [false]. *)

val candidates : 'y Dataset.t -> t list
(** All questions that the learner must try on this data:
    - For a numeric feature: one [Less_eq] for each midpoint between two
      consecutive distinct values (sorted). Values [1., 2., 4.] give the
      thresholds [1.5] and [3.].
    - For a categorical feature: one [Is] for each category that occurs.

    No duplicates. The order is not important. *)

val to_string : ?feature_names:string array -> t -> string
(** For example ["size <= 2.5"] or ["color = red"]. Without
    [feature_names], features print as ["x0"], ["x1"], ... *)
