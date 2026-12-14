(* Specs are in metric.mli. The module types are repeated here because the
   .ml has to define everything the .mli declares. *)

module type S = sig
  type label

  val name : string
  val impurity : label list -> float
end

module type CLASSIFICATION = sig
  val name : string
  val of_proportions : float list -> float
end

let sum (xs : float list) : float = List.fold_left (fun acc x -> acc +. x) 0. xs

module Gini = struct
  let name = "gini"

  (* 1 - sum of p^2 *)
  let of_proportions (ps : float list) : float =
    1. -. sum (List.map (fun p -> p *. p) ps)
end

module Entropy = struct
  let name = "entropy"

  (* - sum of p * log2 p. Every p is > 0, so log2 p is defined. *)
  let of_proportions (ps : float list) : float =
    sum (List.map (fun p -> -.(p *. Float.log2 p)) ps)
end

module Misclassification = struct
  let name = "misclassification"

  (* 1 - the largest p *)
  let of_proportions (ps : float list) : float = 1. -. List.fold_left max 0. ps
end

module Of_classification (C : CLASSIFICATION) (L : Map.OrderedType) = struct
  type label = L.t

  let name = C.name

  (* Add one to the count of [y] in a list of (label, count) pairs. *)
  let rec add (y : label) (counts : (label * int) list) : (label * int) list =
    match counts with
    | [] -> [ (y, 1) ]
    | (z, n) :: rest ->
        if L.compare y z = 0 then (z, n + 1) :: rest else (z, n) :: add y rest

  let impurity (ys : label list) : float =
    match ys with
    | [] -> 0.
    | _ ->
        let counts = List.fold_left (fun acc y -> add y acc) [] ys in
        let total = float_of_int (List.length ys) in
        let ps = List.map (fun (_, n) -> float_of_int n /. total) counts in
        C.of_proportions ps
end

module Variance = struct
  type label = float

  let name = "variance"

  (* mean of (y - mean)^2, dividing by n *)
  let impurity (ys : label list) : float =
    match ys with
    | [] -> 0.
    | _ ->
        let n = float_of_int (List.length ys) in
        let mean = sum ys /. n in
        sum (List.map (fun y -> (y -. mean) *. (y -. mean)) ys) /. n
end
