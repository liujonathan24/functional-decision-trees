(* See resample.mli for what each function must do.
   Hint: build each fold with [Dataset.subset] and lists of positions. *)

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
