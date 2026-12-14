(* Specs are in resample.mli. Folds are built with Dataset.subset from
   lists of positions, so no rows are copied. *)

type 'y fold = { train : 'y Dataset.t; test : 'y Dataset.t }
type 'y strategy = 'y Dataset.t -> 'y fold list

let rec range (a : int) (b : int) : int list =
  if a >= b then [] else a :: range (a + 1) b

let shuffled (seed : int option) (d : 'y Dataset.t) : 'y Dataset.t =
  match seed with
  | Some s -> Dataset.shuffle ~seed:s d
  | None -> Dataset.shuffle d

let start_random (seed : int option) : unit =
  match seed with
  | Some s -> Random.init s
  | None -> Random.self_init ()

let make_fold (d : 'y Dataset.t) (train : int list) (test : int list) : 'y fold =
  { train = Dataset.subset d train; test = Dataset.subset d test }

let rec split_part (k : int) (i : int) (index : int) (order : int list) :
    int list * int list =
  match order with
  | [] -> ([], [])
  | p :: rest ->
      let (test, train) = split_part k i (index + 1) rest in
      if index mod k = i then (p :: test, train) else (test, p :: train)

let rec folds_from (d : 'y Dataset.t) (k : int) (order : int list) (i : int) :
    'y fold list =
  if i >= k then []
  else
    let (test, train) = split_part k i 0 order in
    make_fold d train test :: folds_from d k order (i + 1)

let check_k (name : string) (k : int) (d : 'y Dataset.t) : unit =
  if k < 2 || k > Dataset.length d then
    invalid_arg ("Resample." ^ name ^ ": k must be between 2 and the number of rows")

let holdout (seed : int option) (test_fraction : float) (d : 'y Dataset.t) :
    'y fold list =
  if test_fraction < 0. || test_fraction > 1. then
    invalid_arg "Resample.holdout: test_fraction must be between 0 and 1"
  else
    let d = shuffled seed d in
    let n = Dataset.length d in
    let n_test = int_of_float (test_fraction *. float_of_int n) in
    [ make_fold d (range n_test n) (range 0 n_test) ]

let kfold (seed : int option) (k : int) (d : 'y Dataset.t) : 'y fold list =
  check_k "kfold" k d;
  let d = shuffled seed d in
  folds_from d k (range 0 (Dataset.length d)) 0

let rec with_positions (i : int) (labels : 'y list) : ('y * int) list =
  match labels with
  | [] -> []
  | y :: rest -> (y, i) :: with_positions (i + 1) rest

let rec positions (pairs : ('y * int) list) : int list =
  match pairs with
  | [] -> []
  | (_, p) :: rest -> p :: positions rest

let stratified_kfold (seed : int option) (k : int) (d : 'y Dataset.t) :
    'y fold list =
  check_k "stratified_kfold" k d;
  let d = shuffled seed d in
  let by_label = List.sort compare (with_positions 0 (Dataset.labels d)) in
  folds_from d k (positions by_label) 0

let leave_one_out (d : 'y Dataset.t) : 'y fold list =
  let n = Dataset.length d in
  folds_from d n (range 0 n) 0

let rec sample (n : int) (count : int) : int list =
  if count <= 0 then [] else
    let p = Random.int n in
    p :: sample n (count - 1)

let rec not_in (taken : int list) (ps : int list) : int list =
  match ps with
  | [] -> []
  | p :: rest ->
      if List.mem p taken then not_in taken rest else p :: not_in taken rest

let rec bootstrap_rounds (d : 'y Dataset.t) (rounds : int) : 'y fold list =
  if rounds <= 0 then []
  else
    let n = Dataset.length d in
    let train = sample n n in
    let test = not_in train (range 0 n) in
    let fold = make_fold d train test in
    fold :: bootstrap_rounds d (rounds - 1)

let bootstrap (seed : int option) (rounds : int) (d : 'y Dataset.t) :
    'y fold list =
  start_random seed;
  bootstrap_rounds d rounds
