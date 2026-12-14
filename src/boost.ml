(* Specs are in boost.mli. *)

type params = { rounds : int; rate : float; tree : Learner.params }

let default_params =
  {
    rounds = 100;
    rate = 0.1;
    tree = { Learner.default_params with max_depth = Some 3 };
  }

type model = { base : float; trees : float Tree.t list }

(* Each tree is a regression tree: Variance as the metric, mean leaves. *)
module Tree_learner = Learner.Make (Metric.Variance)

let predict (model : model) (row : Dataset.row) : float =
  let add total tree = total +. Tree.predict tree row in
  List.fold_left add model.base model.trees

(* The rows of [d], with each label replaced by what [model] still gets
   wrong on that row: label - prediction. *)
let residuals (model : model) (d : float Dataset.t) : float Dataset.t =
  let residual (e : float Dataset.example) : float Dataset.example =
    { features = e.features; label = e.label -. predict model e.features }
  in
  let rows = List.map residual (Dataset.to_list d) in
  Dataset.of_list ~feature_names:(Dataset.feature_names d) rows

let train ?(params = default_params) (d : float Dataset.t) : model =
  if Dataset.is_empty d then invalid_arg "Boost.train: empty dataset";
  (* Add [n] more trees to [model]. *)
  let rec add_trees (n : int) (model : model) : model =
    if n = 0 then model
    else
      let r = residuals model d in
      let tree = Tree_learner.train ~params:params.tree ~leaf:Learner.mean r in
      let small_tree = Tree.map (fun v -> params.rate *. v) tree in
      let trees = model.trees @ [ small_tree ] in
      add_trees (n - 1) { base = model.base; trees = trees }
  in
  let start = { base = Learner.mean (Dataset.labels d); trees = [] } in
  add_trees params.rounds start

(* Saving and loading. 17 digits give back the exact same float. *)

let show_float (x : float) : string = Printf.sprintf "%.17g" x

let save (path : string) (model : model) : unit =
  let first_line = "base " ^ show_float model.base in
  let tree_lines = List.concat_map (Tree.to_lines show_float) model.trees in
  File.write_lines path (first_line :: tree_lines)

(* The first line of a saved model is "base <value>". *)
let base_of_line (line : string) : float =
  match String.split_on_char ' ' line with
  | [ "base"; x ] -> float_of_string x
  | _ -> failwith ("Boost.load: bad first line: " ^ line)

let load (path : string) : model =
  match File.read_lines path with
  | [] -> failwith ("Boost.load: empty file " ^ path)
  | first :: rest ->
      let base = base_of_line first in
      let trees = Tree.list_of_lines float_of_string rest in
      { base = base; trees = trees }
