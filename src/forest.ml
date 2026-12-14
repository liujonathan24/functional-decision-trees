(* Specs are in forest.mli. *)

type params = {
  num_trees : int;
  features_per_split : int option;
  seed : int option;
  tree : Learner.params;
}

let default_params =
  {
    num_trees = 100;
    features_per_split = None;
    seed = None;
    tree = Learner.default_params;
  }

type model = string Tree.t list

(* Each tree is a classification tree: Gini as the metric, majority leaves. *)
module Gini = Metric.Of_classification (Metric.Gini) (String)
module Tree_learner = Learner.Make (Gini)

(* The feature that a question asks about. *)
let feature_of (q : Question.t) : int =
  match q with
  | Question.Less_eq { feature; _ } -> feature
  | Question.Is { feature; _ } -> feature

(* [k] different features out of 0, 1, ..., p - 1, picked at random:
   give each feature a random number, sort, and keep the first [k]. *)
let pick_features (k : int) (p : int) : int list =
  let tagged = List.init p (fun j -> (Random.bits (), j)) in
  let shuffled = List.map snd (List.sort compare tagged) in
  List.filteri (fun i _ -> i < k) shuffled

let train ?(params = default_params) (d : string Dataset.t) : model =
  if Dataset.is_empty d then invalid_arg "Forest.train: empty dataset";
  let p = Dataset.num_features d in
  let k =
    match params.features_per_split with
    | None -> max 1 (int_of_float (sqrt (float_of_int p)))
    | Some k -> k
  in
  (* At each node, only try the questions about [k] random features. *)
  let questions (node_data : string Dataset.t) : Question.t list =
    let chosen = pick_features k p in
    let about_chosen q = List.mem (feature_of q) chosen in
    List.filter about_chosen (Question.candidates node_data)
  in
  (* One bootstrap sample for each tree. This also seeds Random with
     params.seed, so the same seed picks the same features too. *)
  let samples = Resample.bootstrap params.seed params.num_trees d in
  let train_one (sample : string Resample.fold) =
    Tree_learner.train ~params:params.tree ~questions ~leaf:Learner.majority
      sample.train
  in
  List.map train_one samples

let predict (model : model) (row : Dataset.row) : string =
  let votes = List.map (fun tree -> Tree.predict tree row) model in
  Learner.majority votes

(* Saving and loading. The labels are strings, so Fun.id turns them into
   text and back. *)

let save (path : string) (model : model) : unit =
  File.write_lines path (List.concat_map (Tree.to_lines Fun.id) model)

let load (path : string) : model =
  Tree.list_of_lines Fun.id (File.read_lines path)
