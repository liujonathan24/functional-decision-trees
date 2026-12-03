(** Impurity metrics: a number that tells how "mixed" a set of labels is.

    The learner ({!Learner.Make}) takes any module that matches {!S}. So a
    new metric is a new module, and the learner code does not change.

    There are two interfaces:
    - {!S} is the full interface that the learner needs.
    - {!CLASSIFICATION} is a smaller interface. Most classification
      metrics (Gini, entropy, ...) only look at the class proportions. You
      write only that part, and the functor {!Of_classification} makes a
      full {!S} from it. (This is the OCaml version of "a subclass only
      overrides one method".) *)

(** The interface that every metric gives to the learner. *)
module type S = sig
  type label
  (** The type of labels that this metric can score. *)

  val name : string
  (** A short name, for printing. *)

  val impurity : label list -> float
  (** [impurity ys] is [0.] when all labels in [ys] are equal, and
      [impurity [] = 0.]. A larger number means more mixed labels. *)
end

(** The smaller interface for classification metrics. *)
module type CLASSIFICATION = sig
  val name : string

  val of_proportions : float list -> float
  (** [of_proportions ps] scores a class distribution. Each [p] in [ps] is
      the fraction of one class: [p > 0.] and the sum of [ps] is [1.]. *)
end

module Gini : CLASSIFICATION
(** Gini impurity: [1 - sum (p * p)]. *)

module Entropy : CLASSIFICATION
(** Entropy in bits: [- sum (p * log2 p)]. *)

module Misclassification : CLASSIFICATION
(** Misclassification error: [1 - max p]. *)

(** [Of_classification (C) (L)] is the metric [C] for labels of type
    [L.t]. It counts the labels by class (with [L.compare]), divides by the
    total, and gives the proportions to [C.of_proportions].

    Example: [module Gini_str = Metric.Of_classification (Metric.Gini) (String)] *)
module Of_classification (C : CLASSIFICATION) (L : Map.OrderedType) :
  S with type label = L.t

module Variance : S with type label = float
(** For regression: the variance of the labels (population variance,
    divide by [n]). *)
