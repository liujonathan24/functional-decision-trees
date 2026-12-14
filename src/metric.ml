(* See metric.mli for what each module must do.
   The module types are written again here: a .ml file must define
   everything that its .mli declares. *)

module type S = sig
  type label

  val name : string
  val impurity : label list -> float
end

module type CLASSIFICATION = sig
  val name : string
  val of_proportions : float list -> float
end

module Gini = struct
  let name = "gini"

  (* 1 - sum (p * p) *)
  let of_proportions (ps : float list) : float =
    1. -. List.fold_left (fun acc p -> acc +. (p *. p)) 0. ps
end

module Entropy = struct
  let name = "entropy"

  (* - sum (p * log2 p) *)
  let of_proportions (ps : float list) : float =
    let log2 x = log x /. log 2. in
    -.List.fold_left (fun acc p -> acc +. (p *. log2 p)) 0. ps
end

module Misclassification = struct
  let name = "misclassification"

  (* 1 - max p *)
  let of_proportions (ps : float list) : float =
    1. -. List.fold_left max 0. ps
end

module Of_classification (C : CLASSIFICATION) (L : Map.OrderedType) = struct
  type label = L.t

  let name = C.name

  module Counts = Map.Make (L)

  (* p_k = count_k / n, then C.of_proportions [p_1; ...; p_k] *)
  let impurity (ys : label list) : float =
    match ys with
    | [] -> 0.
    | _ ->
        let counts =
          List.fold_left
            (fun m y ->
              Counts.update y
                (function None -> Some 1 | Some c -> Some (c + 1))
                m)
            Counts.empty ys
        in
        let total = float_of_int (List.length ys) in
        let proportions =
          Counts.fold (fun _ c acc -> (float_of_int c /. total) :: acc) counts []
        in
        C.of_proportions proportions
end

module Variance = struct
  type label = float

  let name = "variance"

  (* sum ((y - mean)^2) / n *)
  let impurity (ys : label list) : float =
    match ys with
    | [] -> 0.
    | _ ->
        let n = float_of_int (List.length ys) in
        let mean = List.fold_left ( +. ) 0. ys /. n in
        List.fold_left (fun acc y -> acc +. ((y -. mean) ** 2.)) 0. ys /. n
end
