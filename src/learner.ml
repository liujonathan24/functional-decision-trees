(* Specs are in learner.mli. *)

type params = {
  max_depth : int option;
  min_samples_split : int;
  min_gain : float;
}

let default_params = { max_depth = None; min_samples_split = 2; min_gain = 1e-12 }

(* Leaf makers *)

(* Add one to the count of [y] in a list of (label, count) pairs. *)
let rec add (y : 'y) (counts : ('y * int) list) : ('y * int) list =
  match counts with
  | [] -> [ (y, 1) ]
  | (z, n) :: rest ->
      if y = z then (z, n + 1) :: rest else (z, n) :: add y rest

(* Each label with the number of times it occurs, sorted by label. *)
let counts (ys : 'y list) : ('y * int) list =
  List.sort compare (List.fold_left (fun acc y -> add y acc) [] ys)

let majority (ys : 'y list) : 'y =
  match ys with
  | [] -> invalid_arg "Learner.majority: empty list"
  | _ ->
      let cs = counts ys in
      let top = List.fold_left (fun m (_, n) -> max m n) 0 cs in
      (* cs is sorted by label, so on a tie this finds the smallest label *)
      fst (List.find (fun (_, n) -> n = top) cs)

let mean (ys : float list) : float =
  match ys with
  | [] -> invalid_arg "Learner.mean: empty list"
  | _ ->
      let total = List.fold_left (fun acc y -> acc +. y) 0. ys in
      total /. float_of_int (List.length ys)

let distribution (ys : 'y list) : ('y * float) list =
  match ys with
  | [] -> invalid_arg "Learner.distribution: empty list"
  | _ ->
      let total = float_of_int (List.length ys) in
      List.map (fun (y, n) -> (y, float_of_int n /. total)) (counts ys)

(* The learner *)

module type S = sig
  type label

  val gain : parent:label list -> yes:label list -> no:label list -> float
  val best_question :
    ?questions:(label Dataset.t -> Question.t list) ->
    label Dataset.t ->
    (Question.t * float) option

  val train :
    ?params:params ->
    ?questions:(label Dataset.t -> Question.t list) ->
    leaf:(label list -> 'p) ->
    label Dataset.t ->
    'p Tree.t
end

module Make (M : Metric.S) = struct
  type label = M.label

  let gain ~parent ~yes ~no : float =
    match parent with
    | [] -> 0.
    | _ ->
        let n = float_of_int (List.length parent) in
        let n_yes = float_of_int (List.length yes) in
        let n_no = float_of_int (List.length no) in
        M.impurity parent
        -. (n_yes /. n *. M.impurity yes)
        -. (n_no /. n *. M.impurity no)

  (* Try each candidate question and keep the one with the largest gain.
     Skip a question if one side is empty. On a tie, keep the first one. *)
  let best_question ?(questions = Question.candidates) (d : label Dataset.t)
      : (Question.t * float) option =
    let parent = Dataset.labels d in
    let consider best q =
      let answers_yes (e : label Dataset.example) = Question.ask q e.features in
      let yes, no = Dataset.partition answers_yes d in
      if Dataset.is_empty yes || Dataset.is_empty no then best
      else
        let yes_labels = Dataset.labels yes in
        let no_labels = Dataset.labels no in
        let g = gain ~parent ~yes:yes_labels ~no:no_labels in
        match best with
        | None -> Some (q, g)
        | Some (_, best_g) ->
            if g > best_g then Some (q, g) else best
    in
    List.fold_left consider None (questions d)

  (* [depth] is the number of questions above the current node. The root
     has depth 0. *)
  let train ?(params = default_params) ?(questions = Question.candidates) ~leaf
      (d : label Dataset.t) =
    if Dataset.is_empty d then invalid_arg "Learner.train: empty dataset";
    let rec grow depth d =
      let labels = Dataset.labels d in
      let too_deep =
        match params.max_depth with
        | None -> false
        | Some m -> depth >= m
      in
      if too_deep || Dataset.length d < params.min_samples_split then
        Tree.Leaf (leaf labels)
      else
        match best_question ~questions d with
        | None -> Tree.Leaf (leaf labels)
        | Some (q, g) ->
            if g < params.min_gain then Tree.Leaf (leaf labels)
            else
              let answers_yes (e : label Dataset.example) =
                Question.ask q e.features
              in
              let yes, no = Dataset.partition answers_yes d in
              let yes_tree = grow (depth + 1) yes in
              let no_tree = grow (depth + 1) no in
              Tree.Node { question = q; yes = yes_tree; no = no_tree }
    in
    grow 0 d
end
