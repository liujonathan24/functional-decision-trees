(* Demo: load a CSV, cross-validate a Gini tree, print and save one tree
   trained on all the data, then cross-validate a random forest.

   Usage: dune exec bin/main.exe -- data/toy.csv
   It fails with "TODO: ..." until the stubs in src/ are done. *)

open Dtree

(* 1. Choose a metric: Gini impurity over string labels. *)
module Gini = Metric.Of_classification (Metric.Gini) (String)

(* 2. Make a learner that uses this metric. *)
module Gini_learner = Learner.Make (Gini)

let () =
  let path = if Array.length Sys.argv > 1 then Sys.argv.(1) else "data/toy.csv" in
  let data = Dataset.of_csv path in
  Printf.printf "Loaded %d rows, %d features from %s\n" (Dataset.length data)
    (Dataset.num_features data) path;

  (* 3. Training, as a function from data to a predictor. *)
  let params = { Learner.default_params with max_depth = Some 4 } in
  let fit d = Tree.predict (Gini_learner.train ~params ~leaf:Learner.majority d) in

  (* 4. Cross-validate. *)
  let scores =
    Eval.cross_validate ~strategy:(Resample.kfold (Some 326) 5) ~fit
      ~score:Eval.accuracy data
  in
  List.iteri (fun i s -> Printf.printf "fold %d: accuracy %.3f\n" i s) scores;
  let mean, std = Eval.mean_and_std scores in
  Printf.printf "%s, 5-fold: %.3f +/- %.3f\n\n" Gini.name mean std;

  (* 5. Train on all the data and show the tree. *)
  let tree = Gini_learner.train ~params ~leaf:Learner.majority data in
  print_endline
    (Tree.to_string (Some (Dataset.feature_names data)) Fun.id tree);

  (* 6. Save the tree to a file, then load it back. *)
  let file = Filename.temp_file "tree" ".txt" in
  Tree.save Fun.id file tree;
  Printf.printf "\nSaved the tree to %s:\n" file;
  List.iter print_endline (File.read_lines file);
  let loaded = Tree.load Fun.id file in
  Printf.printf "The loaded tree is the same: %b\n" (loaded = tree);

  (* 7. Cross-validate a random forest: 100 trees that vote. *)
  let forest_params = { Forest.default_params with seed = Some 326 } in
  let fit_forest d = Forest.predict (Forest.train ~params:forest_params d) in
  let forest_scores =
    Eval.cross_validate ~strategy:(Resample.kfold (Some 326) 5) ~fit:fit_forest
      ~score:Eval.accuracy data
  in
  let mean, std = Eval.mean_and_std forest_scores in
  Printf.printf "\nrandom forest, 5-fold: %.3f +/- %.3f\n" mean std
