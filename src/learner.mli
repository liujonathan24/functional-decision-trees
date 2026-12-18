(** Training: make a {!Tree.t} from a {!Dataset.t}.

    The learner is a functor. You give it a metric (any module that
    matches {!Metric.S}), and you get a learner that uses that metric:

    {[
      module Gini = Metric.Of_classification (Metric.Gini) (String)
      module Gini_learner = Learner.Make (Gini)

      let tree = Gini_learner.train ~leaf:Learner.majority data
    ]}

    The algorithm (CART-style, greedy, top-down):
    + If a stop rule applies (see {!params}), make a [Leaf (leaf labels)].
    + Else try each question from {!Question.candidates} (or from the
      [questions] argument of {!S.train}), and keep the one with the
      largest {!S.gain}.
    + If no question has [gain >= min_gain], make a leaf.
    + Else partition the rows with the question, train the two subtrees,
      and make a [Node]. *)

(** {1 Settings} *)

type params = {
  max_depth : int option;  (** [None] means no limit. [Some 0] gives one leaf. *)
  min_samples_split : int;  (** Do not split a node with fewer rows than this. *)
  min_gain : float;  (** Do not split if the best gain is less than this. *)
}

val default_params : params
(** [{ max_depth = None; min_samples_split = 2; min_gain = 1e-12 }].
    Note: with [min_gain = 0.], a question that does not help can still
    split a node. *)

(** {1 Leaf makers}

    The [~leaf] argument of {!S.train} turns the labels that arrive at a
    leaf into the leaf payload. These are the usual ones. Each one raises
    [Invalid_argument] on an empty list. *)

val majority : 'y list -> 'y
(** The most frequent label. If two labels tie, the smaller one (by
    [compare]). *)

val mean : float list -> float
(** The mean, for regression. *)

val distribution : 'y list -> ('y * float) list
(** The fraction of each label, sorted by label (by [compare]). Use it to
    predict class probabilities. *)

(** {1 The learner} *)

(** What a learner gives you. *)
module type S = sig
  type label

  val gain : parent:label list -> yes:label list -> no:label list -> float
  (** Impurity of [parent], minus the impurity of [yes] and [no] weighted
      by their sizes:
      [I(parent) - (|yes| / |parent|) I(yes) - (|no| / |parent|) I(no)]. *)

  val best_question :
    ?questions:(label Dataset.t -> Question.t list) ->
    label Dataset.t ->
    (Question.t * float) option
  (** The question with the largest gain, and that gain. [None] if no
      question cuts the data into two non-empty parts.
      [questions d] lists the questions to try. The default is
      {!Question.candidates}. *)

  val train :
    ?params:params ->
    ?questions:(label Dataset.t -> Question.t list) ->
    leaf:(label list -> 'p) ->
    label Dataset.t ->
    'p Tree.t
  (** Train a tree with the algorithm above. [questions] is called at each
      node to list the questions to try there (default:
      {!Question.candidates}). {!Forest} uses it to try only some features.
      @raise Invalid_argument if the dataset is empty. *)
end

module Make (M : Metric.S) : S with type label = M.label
