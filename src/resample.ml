(* Specs are in resample.mli. Folds are built with Dataset.subset from
   lists of positions, so no rows are copied. *)

type 'y fold = { train : 'y Dataset.t; test : 'y Dataset.t }
type 'y strategy = 'y Dataset.t -> 'y fold list

let holdout ?seed:_ ~test_fraction:_ : 'y strategy =
 fun _ -> failwith "TODO: Resample.holdout"

let kfold ?seed:_ ~k:_ : 'y strategy = fun _ -> failwith "TODO: Resample.kfold"

let stratified_kfold ?seed:_ ~k:_ : 'y strategy =
 fun _ -> failwith "TODO: Resample.stratified_kfold"

let leave_one_out : 'y strategy = fun _ -> failwith "TODO: Resample.leave_one_out"

let bootstrap ?seed:_ ~rounds:_ : 'y strategy =
 fun _ -> failwith "TODO: Resample.bootstrap"
