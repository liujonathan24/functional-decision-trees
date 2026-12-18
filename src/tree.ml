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

(* Saving and loading. A float is written with 17 digits, which is enough
   to read back the exact same float. *)

let question_to_line (q : Question.t) : string =
  match q with
  | Question.Less_eq { feature; threshold } ->
      Printf.sprintf "node %d <= %.17g" feature threshold
  | Question.Is { feature; category } ->
      Printf.sprintf "node %d = %s" feature category

(* [words] is a node line cut at each space. A category can contain
   spaces, so the category is all the words after "=". *)
let question_of_words (words : string list) : Question.t =
  match words with
  | [ "node"; j; "<="; x ] ->
      let feature = int_of_string j in
      let threshold = float_of_string x in
      Question.Less_eq { feature; threshold }
  | "node" :: j :: "=" :: category_words ->
      let feature = int_of_string j in
      let category = String.concat " " category_words in
      Question.Is { feature; category }
  | _ -> failwith ("Tree.of_lines: bad line: " ^ String.concat " " words)

let rec to_lines (show : 'p -> string) (t : 'p t) : string list =
  match t with
  | Leaf p -> [ "leaf " ^ show p ]
  | Node { question; yes; no } ->
      [ question_to_line question ] @ to_lines show yes @ to_lines show no

let rec of_lines (read : string -> 'p) (lines : string list) =
  match lines with
  | [] -> failwith "Tree.of_lines: the tree is missing lines"
  | line :: rest ->
      let words = String.split_on_char ' ' line in
      if List.hd words = "leaf" then
        let payload = String.concat " " (List.tl words) in
        (Leaf (read payload), rest)
      else
        let question = question_of_words words in
        let yes, after_yes = of_lines read rest in
        let no, after_no = of_lines read after_yes in
        (Node { question; yes; no }, after_no)

(* Read trees one after the other until no lines are left. *)
let rec list_of_lines (read : string -> 'p) (lines : string list) : 'p t list =
  match lines with
  | [] -> []
  | _ ->
      let tree, rest = of_lines read lines in
      tree :: list_of_lines read rest

let save (show : 'p -> string) (path : string) (t : 'p t) : unit =
  File.write_lines path (to_lines show t)

let load (read : string -> 'p) (path : string) : 'p t =
  let t, rest = of_lines read (File.read_lines path) in
  if rest <> [] then failwith ("Tree.load: extra lines in " ^ path);
  t
