(* See eval.mli for what each function must do. *)

type 'y predictor = Dataset.row -> 'y

let accuracy (_ : 'y predictor) (_ : 'y Dataset.t) : float =
  failwith "TODO: Eval.accuracy"

let mean_squared_error (_ : float predictor) (_ : float Dataset.t) : float =
  failwith "TODO: Eval.mean_squared_error"

let cross_validate ~strategy:(_ : 'y Resample.strategy)
    ~fit:(_ : 'y Dataset.t -> 'y predictor)
    ~score:(_ : 'y predictor -> 'y Dataset.t -> float) (_ : 'y Dataset.t) :
    float list =
  failwith "TODO: Eval.cross_validate"

let mean_and_std (_ : float list) : float * float =
  failwith "TODO: Eval.mean_and_std"
