type 'p t =
  | Leaf of 'p
  | Node of { question : Question.t; yes : 'p t; no : 'p t }

let rec predict (t : 'p t) (row : Dataset.row) : 'p =
  match t with
  | Leaf p -> p
  | Node { question; yes; no } ->
      if Question.ask question row then predict yes row else predict no row

let rec depth (t : 'p t) : int =
  match t with
  | Leaf _ -> 0
  | Node { yes; no; _ } ->
      let d_yes = depth yes in
      let d_no = depth no in
      if d_yes > d_no then 1 + d_yes else 1 + d_no

let rec size (t : 'p t) : int =
  match t with
  | Leaf _ -> 1
  | Node { yes; no; _ } -> 1 + size yes + size no

let rec num_leaves (t : 'p t) : int =
  match t with
  | Leaf _ -> 1
  | Node { yes; no; _ } -> num_leaves yes + num_leaves no

let rec map (f : 'a -> 'b) (t : 'a t) : 'b t =
  match t with
  | Leaf p -> Leaf (f p)
  | Node { question; yes; no } ->
      Node { question = question; yes = map f yes; no = map f no }

let rec fold (leaf : 'p -> 'acc) (node : Question.t -> 'acc -> 'acc -> 'acc)
    (t : 'p t) : 'acc =
  match t with
  | Leaf p -> leaf p
  | Node { question; yes; no } ->
      let yes_result = fold leaf node yes in
      let no_result = fold leaf node no in
      node question yes_result no_result

let to_string (feature_names : string array option) (show : 'p -> string)
    (t : 'p t) : string =
  let rec draw (indent : string) (tag : string) (t : 'p t) : string =
    match t with
    | Leaf p -> indent ^ tag ^ show p
    | Node { question; yes; no } ->
        let q =
          match feature_names with
          | Some names -> Question.to_string ~feature_names:names question
          | None -> Question.to_string question
        in
        indent ^ tag ^ q ^ " ?\n"
        ^ draw (indent ^ "  ") "yes: " yes
        ^ "\n"
        ^ draw (indent ^ "  ") "no: " no
  in
  draw "" "" t
