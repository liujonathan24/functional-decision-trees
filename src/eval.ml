(* Specs are in eval.mli. *)

type 'y predictor = Dataset.row -> 'y

let accuracy (predict : 'y predictor) (d : 'y Dataset.t) : float =
  if Dataset.is_empty d then invalid_arg "Eval.accuracy: empty dataset";
  let count_correct n (e : 'y Dataset.example) =
    if predict e.features = e.label then n + 1 else n
  in
  let correct = Dataset.fold count_correct 0 d in
  float_of_int correct /. float_of_int (Dataset.length d)

let mean_squared_error (predict : float predictor) (d : float Dataset.t)
    : float =
  if Dataset.is_empty d then
    invalid_arg "Eval.mean_squared_error: empty dataset";
  let add_error total (e : float Dataset.example) =
    let err = predict e.features -. e.label in
    total +. (err *. err)
  in
  let total = Dataset.fold add_error 0. d in
  total /. float_of_int (Dataset.length d)

(* List.map keeps the folds in order, so the scores are in fold order. *)
let cross_validate ~strategy ~fit ~score (d : 'y Dataset.t) : float list =
  let score_fold (f : 'y Resample.fold) = score (fit f.train) f.test in
  List.map score_fold (strategy d)

let mean_and_std (xs : float list) : float * float =
  match xs with
  | [] -> invalid_arg "Eval.mean_and_std: empty list"
  | _ ->
      let n = float_of_int (List.length xs) in
      let sum l = List.fold_left (fun acc x -> acc +. x) 0. l in
      let mean = sum xs /. n in
      (* population variance: divide by n, not n - 1 *)
      let var = sum (List.map (fun x -> (x -. mean) *. (x -. mean)) xs) /. n in
      (mean, sqrt var)
