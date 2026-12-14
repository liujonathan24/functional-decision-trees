(* Tests for the dtree library. Run with: make test

   Each test is a [unit -> bool]. A test that hits an unimplemented
   function (failwith "TODO: ...") is reported as TODO instead of FAIL, so
   the summary line also shows how much is left to implement. *)

open Dtree

(* ---------- Test runner ---------- *)

let passed = ref 0
let failed = ref 0
let todo = ref 0

let check name (f : unit -> bool) =
  match f () with
  | true -> incr passed; Printf.printf "  PASS  %s\n" name
  | false -> incr failed; Printf.printf "  FAIL  %s\n" name
  | exception Failure msg when String.starts_with ~prefix:"TODO" msg ->
      incr todo; Printf.printf "  TODO  %s  (%s)\n" name msg
  | exception e ->
      incr failed;
      Printf.printf "  FAIL  %s  (exception %s)\n" name (Printexc.to_string e)

let section name = Printf.printf "\n%s\n" name
let ( =~ ) a b = Float.abs (a -. b) < 1e-9

(* ---------- Test data ----------
   Thunks rather than values, so an exception while building the data is
   caught by [check] instead of stopping the whole file. *)

let ex size color label = { Dataset.features = [| Num size; Cat color |]; label }

(* size <= 2.5 separates "a" from "b" exactly. *)
let toy () =
  Dataset.of_list ~feature_names:[| "size"; "color" |]
    [ ex 1. "red" "a"; ex 2. "red" "a"; ex 3. "blue" "b"; ex 4. "blue" "b"; ex 5. "red" "b" ]

(* Ten rows; feature 0 is the row number, so rows are easy to tell apart. *)
let ten () =
  Dataset.of_list ~feature_names:[| "id"; "color" |]
    (List.init 10 (fun i -> ex (float_of_int i) "red" (if i < 5 then "a" else "b")))

let ids d = List.map (function Dataset.Num x -> int_of_float x | Cat _ -> -1) (Dataset.column d 0)
let sorted l = List.sort compare l

(* ---------- Metric ---------- *)

module Gini_str = Metric.Of_classification (Metric.Gini) (String)

let () =
  section "Metric";
  check "gini 50/50 = 0.5" (fun () -> Metric.Gini.of_proportions [ 0.5; 0.5 ] =~ 0.5);
  check "gini pure = 0" (fun () -> Metric.Gini.of_proportions [ 1.0 ] =~ 0.);
  check "entropy 50/50 = 1 bit" (fun () -> Metric.Entropy.of_proportions [ 0.5; 0.5 ] =~ 1.0);
  check "entropy pure = 0" (fun () -> Metric.Entropy.of_proportions [ 1.0 ] =~ 0.);
  check "misclassification 75/25 = 0.25" (fun () ->
      Metric.Misclassification.of_proportions [ 0.75; 0.25 ] =~ 0.25);
  check "Of_classification counts labels" (fun () ->
      Gini_str.impurity [ "a"; "b"; "a"; "b" ] =~ 0.5);
  check "impurity [] = 0" (fun () -> Gini_str.impurity [] =~ 0.);
  check "variance [1; 3] = 1" (fun () -> Metric.Variance.impurity [ 1.; 3. ] =~ 1.)

(* ---------- Dataset ---------- *)

let () =
  section "Dataset";
  check "length" (fun () -> Dataset.length (toy ()) = 5);
  check "num_features" (fun () -> Dataset.num_features (toy ()) = 2);
  check "labels keep order" (fun () -> Dataset.labels (toy ()) = [ "a"; "a"; "b"; "b"; "b" ]);
  check "get" (fun () -> (Dataset.get (toy ()) 2).label = "b");
  check "column" (fun () -> Dataset.column (toy ()) 1 = [ Cat "red"; Cat "red"; Cat "blue"; Cat "blue"; Cat "red" ]);
  check "filter" (fun () -> Dataset.length (Dataset.filter (fun e -> e.label = "b") (toy ())) = 3);
  check "partition" (fun () ->
      let yes, no = Dataset.partition (fun e -> e.label = "a") (toy ()) in
      Dataset.labels yes = [ "a"; "a" ] && Dataset.labels no = [ "b"; "b"; "b" ]);
  check "subset allows repeats" (fun () -> Dataset.labels (Dataset.subset (toy ()) [ 0; 0; 4 ]) = [ "a"; "a"; "b" ]);
  check "subset of a subset uses view positions" (fun () ->
      let d = Dataset.subset (toy ()) [ 4; 3 ] in
      ids (Dataset.subset d [ 1 ]) = [ 4 ]);
  check "shuffle keeps the same rows" (fun () -> sorted (ids (Dataset.shuffle ~seed:1 (ten ()))) = List.init 10 Fun.id);
  check "map_labels" (fun () ->
      Dataset.labels (Dataset.map_labels String.uppercase_ascii (toy ())) = [ "A"; "A"; "B"; "B"; "B" ]);
  check "of_list rejects a short row" (fun () ->
      match Dataset.of_list ~feature_names:[| "x"; "y" |] [ { features = [| Num 1. |]; label = () } ] with
      | _ -> false
      | exception Invalid_argument _ -> true)

(* ---------- Resample ---------- *)

let () =
  section "Resample";
  check "kfold: k folds" (fun () -> List.length (Resample.kfold (Some 0) 3 (ten ())) = 3);
  check "kfold: train + test = all rows, in each fold" (fun () ->
      List.for_all
        (fun { Resample.train; test } -> sorted (ids train @ ids test) = List.init 10 Fun.id)
        (Resample.kfold (Some 0) 3 (ten ())));
  check "kfold: each row is tested exactly once" (fun () ->
      let folds = Resample.kfold (Some 0) 3 (ten ()) in
      sorted (List.concat_map (fun f -> ids f.Resample.test) folds) = List.init 10 Fun.id);
  check "holdout: 30% test" (fun () ->
      match Resample.holdout (Some 0) 0.3 (ten ()) with
      | [ f ] -> Dataset.length f.test = 3 && Dataset.length f.train = 7
      | _ -> false);
  check "leave_one_out" (fun () ->
      let folds = Resample.leave_one_out (ten ()) in
      List.length folds = 10 && List.for_all (fun f -> Dataset.length f.Resample.test = 1) folds);
  check "stratified_kfold keeps proportions" (fun () ->
      List.for_all
        (fun f -> List.length (List.filter (( = ) "a") (Dataset.labels f.Resample.test)) = 1)
        (Resample.stratified_kfold (Some 0) 5 (ten ())));
  check "bootstrap: train has n rows, test is out of bag" (fun () ->
      List.for_all
        (fun { Resample.train; test } ->
          Dataset.length train = 10
          && List.for_all (fun i -> not (List.mem i (ids train))) (ids test))
        (Resample.bootstrap (Some 0) 3 (ten ())))

(* ---------- Question ---------- *)

let () =
  section "Question";
  let row = [| Dataset.Num 2.; Cat "red" |] in
  check "Less_eq true" (fun () -> Question.ask (Less_eq { feature = 0; threshold = 2.5 }) row);
  check "Less_eq false" (fun () -> not (Question.ask (Less_eq { feature = 0; threshold = 1.5 }) row));
  check "Is" (fun () -> Question.ask (Is { feature = 1; category = "red" }) row);
  check "wrong kind gives false" (fun () -> not (Question.ask (Is { feature = 0; category = "red" }) row));
  check "candidates: 4 midpoints + 2 categories" (fun () ->
      let cs = Question.candidates (toy ()) in
      List.length cs = 6
      && List.mem (Question.Less_eq { feature = 0; threshold = 2.5 }) cs
      && List.mem (Question.Is { feature = 1; category = "blue" }) cs);
  check "to_string" (fun () ->
      Question.to_string ~feature_names:[| "size"; "color" |] (Less_eq { feature = 0; threshold = 2.5 })
      = "size <= 2.5")

(* ---------- Tree ---------- *)

(* size <= 2.5 ? "a" : (color = red ? "c" : "b") *)
let hand_tree : string Tree.t =
  Node
    { question = Less_eq { feature = 0; threshold = 2.5 };
      yes = Leaf "a";
      no = Node { question = Is { feature = 1; category = "red" }; yes = Leaf "c"; no = Leaf "b" } }

let () =
  section "Tree";
  check "predict yes branch" (fun () -> Tree.predict hand_tree [| Num 1.; Cat "blue" |] = "a");
  check "predict no/yes" (fun () -> Tree.predict hand_tree [| Num 5.; Cat "red" |] = "c");
  check "predict no/no" (fun () -> Tree.predict hand_tree [| Num 5.; Cat "blue" |] = "b");
  check "depth" (fun () -> Tree.depth hand_tree = 2 && Tree.depth (Leaf ()) = 0);
  check "size" (fun () -> Tree.size hand_tree = 5);
  check "num_leaves" (fun () -> Tree.num_leaves hand_tree = 3);
  check "map" (fun () -> Tree.predict (Tree.map String.uppercase_ascii hand_tree) [| Num 1.; Cat "x" |] = "A");
  check "fold can count leaves" (fun () ->
      Tree.fold (fun _ -> 1) (fun _ l r -> l + r) hand_tree = 3)

(* ---------- Learner ---------- *)

module Gini_learner = Learner.Make (Gini_str)

let () =
  section "Learner";
  check "majority" (fun () -> Learner.majority [ "a"; "b"; "b" ] = "b");
  check "majority tie -> smallest" (fun () -> Learner.majority [ "b"; "a" ] = "a");
  check "mean" (fun () -> Learner.mean [ 1.; 2.; 3. ] =~ 2.);
  check "distribution" (fun () ->
      match Learner.distribution [ "b"; "a"; "b"; "b" ] with
      | [ ("a", pa); ("b", pb) ] -> pa =~ 0.25 && pb =~ 0.75
      | _ -> false);
  check "gain of a perfect split" (fun () ->
      Gini_learner.gain ~parent:[ "a"; "a"; "b"; "b" ] ~yes:[ "a"; "a" ] ~no:[ "b"; "b" ] =~ 0.5);
  check "best_question" (fun () ->
      match Gini_learner.best_question (toy ()) with
      | Some (Less_eq { feature = 0; threshold }, g) -> threshold =~ 2.5 && g =~ 0.48
      | _ -> false);
  check "train fits the toy data" (fun () ->
      let d = toy () in
      let tree = Gini_learner.train ~leaf:Learner.majority d in
      Eval.accuracy (Tree.predict tree) d =~ 1.0 && Tree.depth tree = 1);
  check "max_depth = 0 gives one leaf" (fun () ->
      let params = { Learner.default_params with max_depth = Some 0 } in
      Gini_learner.train ~params ~leaf:Learner.majority (toy ()) = Leaf "b");
  check "no questions to try gives one leaf" (fun () ->
      let no_questions _ = [] in
      Gini_learner.train ~questions:no_questions ~leaf:Learner.majority (toy ())
      = Leaf "b")

(* ---------- Eval ---------- *)

let () =
  section "Eval";
  check "accuracy of a constant" (fun () -> Eval.accuracy (fun _ -> "b") (toy ()) =~ 0.6);
  check "mean_squared_error" (fun () ->
      let d =
        Dataset.of_list ~feature_names:[| "x" |]
          [ { features = [| Num 0. |]; label = 1. }; { features = [| Num 0. |]; label = 3. } ]
      in
      Eval.mean_squared_error (fun _ -> 0.) d =~ 5.);
  check "cross_validate: one score per fold" (fun () ->
      Eval.cross_validate ~strategy:(Resample.kfold None 5) ~fit:(fun _ _ -> "a")
        ~score:Eval.accuracy (ten ())
      |> List.length = 5);
  check "mean_and_std" (fun () ->
      let m, s = Eval.mean_and_std [ 1.; 3. ] in
      m =~ 2. && s =~ 1.)

(* ---------- Saving ---------- *)

let () =
  section "Saving";
  check "tree: save then load gives the same tree" (fun () ->
      let tree = Gini_learner.train ~leaf:Learner.majority (toy ()) in
      let path = Filename.temp_file "dtree" ".txt" in
      Tree.save Fun.id path tree;
      let loaded = Tree.load Fun.id path in
      Sys.remove path;
      loaded = tree);
  check "tree: exact floats and a category with a space" (fun () ->
      let question = Question.Less_eq { feature = 0; threshold = 0.1 +. 0.2 } in
      let inner = Question.Is { feature = 1; category = "dark red" } in
      let tree =
        Tree.Node
          { question; yes = Leaf (1. /. 3.); no = Node { question = inner; yes = Leaf 1.; no = Leaf 2. } }
      in
      let lines = Tree.to_lines (Printf.sprintf "%.17g") tree in
      Tree.of_lines float_of_string lines = (tree, []))

(* ---------- Boost ---------- *)

(* Twenty rows with label x * x, for regression. *)
let squares () =
  Dataset.of_list ~feature_names:[| "x" |]
    (List.init 20 (fun i ->
         let x = float_of_int i in
         { Dataset.features = [| Num x |]; label = x *. x }))

let () =
  section "Boost";
  check "0 rounds predicts the mean" (fun () ->
      let model = Boost.train ~params:{ Boost.default_params with rounds = 0 } (squares ()) in
      Boost.predict model [| Num 3. |] =~ Learner.mean (Dataset.labels (squares ())));
  check "fits much better than the mean" (fun () ->
      let d = squares () in
      let mean = Learner.mean (Dataset.labels d) in
      let model = Boost.train d in
      Eval.mean_squared_error (Boost.predict model) d
      < 0.01 *. Eval.mean_squared_error (fun _ -> mean) d);
  check "save then load gives the same model" (fun () ->
      let model = Boost.train (squares ()) in
      let path = Filename.temp_file "boost" ".txt" in
      Boost.save path model;
      let loaded = Boost.load path in
      Sys.remove path;
      loaded = model)

(* ---------- Forest ---------- *)

let () =
  section "Forest";
  let params = { Forest.default_params with num_trees = 25; seed = Some 326 } in
  check "train makes num_trees trees" (fun () ->
      List.length (Forest.train ~params (toy ())) = 25);
  check "fits the toy data" (fun () ->
      let d = toy () in
      let forest = Forest.train ~params d in
      Eval.accuracy (Forest.predict forest) d =~ 1.0);
  check "one feature per split: some trees ask about color first" (fun () ->
      (* With both features, size always wins at the root. *)
      let params = { params with features_per_split = Some 1 } in
      let starts_with_color (tree : string Tree.t) =
        match tree with
        | Tree.Node { question = Question.Is _; _ } -> true
        | _ -> false
      in
      List.exists starts_with_color (Forest.train ~params (toy ())));
  check "same seed gives the same forest" (fun () ->
      Forest.train ~params (toy ()) = Forest.train ~params (toy ()));
  check "save then load gives the same forest" (fun () ->
      let forest = Forest.train ~params (toy ()) in
      let path = Filename.temp_file "forest" ".txt" in
      Forest.save path forest;
      let loaded = Forest.load path in
      Sys.remove path;
      loaded = forest)

(* ---------- Summary ---------- *)

let () =
  Printf.printf "\n%d passed, %d failed, %d TODO\n" !passed !failed !todo;
  if !failed > 0 then exit 1
