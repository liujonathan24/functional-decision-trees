(* Specs are in dataset.mli. *)

type value = Num of float | Cat of string
type row = value array
type 'y example = { features : row; label : 'y }

(* A view is shared storage plus the positions of the rows it can see.
   New views only allocate a new [idx]; [store] is never copied. ['y t] is
   abstract in the .mli, so nothing outside this file depends on this. *)
type 'y store = {
  names : string array;  (** feature names *)
  rows : row array;  (** all rows, never changed *)
  labels : 'y array;  (** [labels.(i)] is the label of [rows.(i)] *)
}

type 'y t = {
  store : 'y store;
  idx : int array;  (** positions in [store]; the view's row [i] is [idx.(i)] *)
}

(* The example at position [j] of the store (not of the view). *)
let example_at (store : 'y store) (j : int) : 'y example =
  { features = store.rows.(j); label = store.labels.(j) }

(* Making datasets *)

let of_list ~feature_names (examples : 'y example list) : 'y t =
  let n = Array.length feature_names in
  List.iter
    (fun e ->
      if Array.length e.features <> n then
        invalid_arg "Dataset.of_list: wrong number of features")
    examples;
  let rows = Array.of_list (List.map (fun e -> e.features) examples) in
  let labels = Array.of_list (List.map (fun e -> e.label) examples) in
  let idx = Array.init (Array.length rows) (fun i -> i) in
  { store = { names = feature_names; rows; labels }; idx }

let value_of_string (s : string) : value =
  match float_of_string_opt s with Some x -> Num x | None -> Cat s

(* Position of [x] in [xs], counting from [i]. *)
let rec index_of (x : string) (xs : string list) (i : int) : int =
  match xs with
  | [] -> invalid_arg ("Dataset.of_csv: no column named " ^ x)
  | y :: rest -> if y = x then i else index_of x rest (i + 1)

(* Simple CSV: cells are split on commas, quoted cells are not supported. *)
let of_csv ?label (path : string) : string t =
  let text = In_channel.with_open_text path In_channel.input_all in
  let lines = List.map String.trim (String.split_on_char '\n' text) in
  let lines = List.filter (fun line -> line <> "") lines in
  let split line = List.map String.trim (String.split_on_char ',' line) in
  match lines with
  | [] -> invalid_arg ("Dataset.of_csv: empty file " ^ path)
  | header :: body ->
      let names = split header in
      let label_col =
        match label with
        | None -> List.length names - 1
        | Some name -> index_of name names 0
      in
      let not_label cells = List.filteri (fun j _ -> j <> label_col) cells in
      let to_example line =
        let cells = split line in
        if List.length cells <> List.length names then
          invalid_arg ("Dataset.of_csv: wrong number of cells in: " ^ line);
        {
          features = Array.of_list (List.map value_of_string (not_label cells));
          label = List.nth cells label_col;
        }
      in
      of_list
        ~feature_names:(Array.of_list (not_label names))
        (List.map to_example body)

let map_labels (f : 'a -> 'b) (d : 'a t) : 'b t =
  let store =
    {
      names = d.store.names;
      rows = d.store.rows;
      labels = Array.map f d.store.labels;
    }
  in
  { store; idx = d.idx }

(* Looking at a view *)

let length (d : 'y t) : int = Array.length d.idx
let is_empty (d : 'y t) : bool = length d = 0
let feature_names (d : 'y t) : string array = d.store.names
let num_features (d : 'y t) : int = Array.length d.store.names

let get (d : 'y t) (i : int) : 'y example =
  if i < 0 || i >= length d then invalid_arg "Dataset.get: index out of range"
  else example_at d.store d.idx.(i)

let to_list (d : 'y t) : 'y example list =
  List.map (fun j -> example_at d.store j) (Array.to_list d.idx)

let labels (d : 'y t) : 'y list = List.map (fun e -> e.label) (to_list d)

let column (d : 'y t) (j : int) : value list =
  List.map (fun e -> e.features.(j)) (to_list d)

let fold (f : 'acc -> 'y example -> 'acc) (init : 'acc) (d : 'y t) : 'acc =
  List.fold_left f init (to_list d)

(* Making new views. These only build a new [idx]; the rows are shared. *)

let partition (p : 'y example -> bool) (d : 'y t) : 'y t * 'y t =
  let yes, no =
    List.partition (fun j -> p (example_at d.store j)) (Array.to_list d.idx)
  in
  ({ d with idx = Array.of_list yes }, { d with idx = Array.of_list no })

let filter (p : 'y example -> bool) (d : 'y t) : 'y t = fst (partition p d)

let subset (d : 'y t) (positions : int list) : 'y t =
  let to_store i =
    if i < 0 || i >= length d then
      invalid_arg "Dataset.subset: index out of range"
    else d.idx.(i)
  in
  { d with idx = Array.of_list (List.map to_store positions) }

(* Give each row a random number, then sort by those numbers. *)
let shuffle ?seed (d : 'y t) : 'y t =
  (match seed with Some s -> Random.init s | None -> Random.self_init ());
  let keyed = List.map (fun j -> (Random.bits (), j)) (Array.to_list d.idx) in
  let sorted = List.sort compare keyed in
  { d with idx = Array.of_list (List.map snd sorted) }
