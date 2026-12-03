(* See question.mli for what each function must do. *)

type t =
  | Less_eq of { feature : int; threshold : float }
  | Is of { feature : int; category : string }

let ask (_ : t) (_ : Dataset.row) : bool = failwith "TODO: Question.ask"

let candidates (_ : 'y Dataset.t) : t list =
  failwith "TODO: Question.candidates"

let to_string ?feature_names:_ (_ : t) : string =
  failwith "TODO: Question.to_string"
