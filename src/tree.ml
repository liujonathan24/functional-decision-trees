(* See tree.mli for what each function must do. *)

type 'p t =
  | Leaf of 'p
  | Node of { question : Question.t; yes : 'p t; no : 'p t }

let predict (_ : 'p t) (_ : Dataset.row) : 'p = failwith "TODO: Tree.predict"
let depth (_ : 'p t) : int = failwith "TODO: Tree.depth"
let size (_ : 'p t) : int = failwith "TODO: Tree.size"
let num_leaves (_ : 'p t) : int = failwith "TODO: Tree.num_leaves"
let map (_ : 'a -> 'b) (_ : 'a t) : 'b t = failwith "TODO: Tree.map"

let fold ~leaf:(_ : 'p -> 'acc) ~node:(_ : Question.t -> 'acc -> 'acc -> 'acc)
    (_ : 'p t) : 'acc =
  failwith "TODO: Tree.fold"

let to_string ?feature_names:_ (_ : 'p -> string) (_ : 'p t) : string =
  failwith "TODO: Tree.to_string"
