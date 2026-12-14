(* Specs are in learner.mli. *)

type params = {
  max_depth : int option;
  min_samples_split : int;
  min_gain : float;
}

let default_params = { max_depth = None; min_samples_split = 2; min_gain = 1e-12 }

(* Leaf makers *)

let majority (_ : 'y list) : 'y = failwith "TODO: Learner.majority"
let mean (_ : float list) : float = failwith "TODO: Learner.mean"

let distribution (_ : 'y list) : ('y * float) list =
  failwith "TODO: Learner.distribution"

(* The learner *)

module type S = sig
  type label

  val gain : parent:label list -> yes:label list -> no:label list -> float
  val best_question : label Dataset.t -> (Question.t * float) option

  val train :
    ?params:params -> leaf:(label list -> 'p) -> label Dataset.t -> 'p Tree.t
end

module Make (M : Metric.S) = struct
  type label = M.label

  let gain ~parent:(_ : label list) ~yes:(_ : label list) ~no:(_ : label list)
      : float =
    failwith "TODO: Learner.Make.gain"

  (* try every Question.candidates split, keep the one with max gain *)
  let best_question (_ : label Dataset.t) : (Question.t * float) option =
    failwith "TODO: Learner.Make.best_question"

  (* recursive helper that carries the current depth, for max_depth *)
  let train ?(params = default_params) ~leaf:(_ : label list -> 'p)
      (_ : label Dataset.t) : 'p Tree.t =
    ignore params;
    failwith "TODO: Learner.Make.train"
end
