(* See metric.mli for what each module must do.
   The module types are written again here: a .ml file must define
   everything that its .mli declares. *)

module type S = sig
  type label

  val name : string
  val impurity : label list -> float
end

module type CLASSIFICATION = sig
  val name : string
  val of_proportions : float list -> float
end

module Gini = struct
  let name = "gini"
  let of_proportions (_ : float list) : float = failwith "TODO: Metric.Gini"
end

module Entropy = struct
  let name = "entropy"
  let of_proportions (_ : float list) : float = failwith "TODO: Metric.Entropy"
end

module Misclassification = struct
  let name = "misclassification"

  let of_proportions (_ : float list) : float =
    failwith "TODO: Metric.Misclassification"
end

module Of_classification (C : CLASSIFICATION) (L : Map.OrderedType) = struct
  type label = L.t

  let name = C.name

  (* Hint: count the labels with [Map.Make (L)], then call
     [C.of_proportions]. *)
  let impurity (_ : label list) : float =
    failwith "TODO: Metric.Of_classification.impurity"
end

module Variance = struct
  type label = float

  let name = "variance"
  let impurity (_ : label list) : float = failwith "TODO: Metric.Variance"
end
