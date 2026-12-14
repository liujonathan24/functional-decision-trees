(* Specs are in question.mli. *)

type t =
  | Less_eq of { feature : int; threshold : float }
  | Is of { feature : int; category : string }

let ask (q : t) (row : Dataset.row) : bool =
  match q with
  | Less_eq { feature; threshold } -> (
      match row.(feature) with
      | Dataset.Num x -> x <= threshold
      | Dataset.Cat _ -> false)
  | Is { feature; category } -> (
      match row.(feature) with
      | Dataset.Cat c -> c = category
      | Dataset.Num _ -> false)

(* The numbers in a list of values. *)
let rec numbers (vs : Dataset.value list) : float list =
  match vs with
  | [] -> []
  | Dataset.Num x :: rest -> x :: numbers rest
  | Dataset.Cat _ :: rest -> numbers rest

(* The categories in a list of values. *)
let rec categories (vs : Dataset.value list) : string list =
  match vs with
  | [] -> []
  | Dataset.Cat c :: rest -> c :: categories rest
  | Dataset.Num _ :: rest -> categories rest

(* Midpoints between neighbours: [1.; 2.; 4.] gives [1.5; 3.]. *)
let rec midpoints (xs : float list) : float list =
  match xs with
  | a :: b :: rest -> ((a +. b) /. 2.) :: midpoints (b :: rest)
  | _ -> []

(* All questions about feature [j]. *)
let candidates_for (d : 'y Dataset.t) (j : int) : t list =
  let values = Dataset.column d j in
  let thresholds = midpoints (List.sort_uniq compare (numbers values)) in
  let cats = List.sort_uniq compare (categories values) in
  List.map (fun x -> Less_eq { feature = j; threshold = x }) thresholds
  @ List.map (fun c -> Is { feature = j; category = c }) cats

let candidates (d : 'y Dataset.t) : t list =
  List.concat (List.init (Dataset.num_features d) (fun j -> candidates_for d j))

let to_string ?feature_names (q : t) : string =
  let name j =
    match feature_names with
    | Some names -> names.(j)
    | None -> "x" ^ string_of_int j
  in
  match q with
  | Less_eq { feature; threshold } ->
      Printf.sprintf "%s <= %g" (name feature) threshold
  | Is { feature; category } -> Printf.sprintf "%s = %s" (name feature) category
