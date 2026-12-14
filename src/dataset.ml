(* See dataset.mli for what each function must do. *)

type value = Num of float | Cat of string
type row = value array
type 'y example = { features : row; label : 'y }

(* A view is shared storage plus the positions of the rows that the view
   can see. Making a new view only makes a new [idx] array; [store] is
   shared. *)
type 'y store = {
  names : string array;  (** feature names *)
  rows : row array;  (** all rows, never changed *)
  labels : 'y array;  (** [labels.(i)] is the label of [rows.(i)] *)
}

type 'y t = {
  store : 'y store;
  idx : int array;  (** positions in [store]; the view's row [i] is [idx.(i)] *)
}

(* Store position [i] as an example. *)
let example_at (s : 'y store) (i : int) : 'y example =
  { features = s.rows.(i); label = s.labels.(i) }

(* A view of the whole store: idx = [0; 1; ...; n - 1] *)
let whole (s : 'y store) : 'y t =
  { store = s; idx = Array.init (Array.length s.rows) Fun.id }

(* Making datasets *)

let of_list ~(feature_names : string array) (examples : 'y example list) : 'y t
    =
  let n = Array.length feature_names in
  List.iter
    (fun e ->
      if Array.length e.features <> n then
        invalid_arg
          (Printf.sprintf "Dataset.of_list: row has %d values, expected %d"
             (Array.length e.features) n))
    examples;
  let examples = Array.of_list examples in
  whole
    {
      names = Array.copy feature_names;
      rows = Array.map (fun e -> e.features) examples;
      labels = Array.map (fun e -> e.label) examples;
    }

(* Simple CSV: cells split on ',', no quoted cells. *)
let of_csv ?label (path : string) : string t =
  let lines =
    In_channel.with_open_text path In_channel.input_all
    |> String.split_on_char '\n'
    |> List.map String.trim (* also drops '\r' from Windows line endings *)
    |> List.filter (fun l -> l <> "")
  in
  let split l = Array.of_list (List.map String.trim (String.split_on_char ',' l)) in
  match lines with
  | [] -> invalid_arg ("Dataset.of_csv: empty file " ^ path)
  | header :: body ->
      let header = split header in
      let width = Array.length header in
      let label_col =
        match label with
        | None -> width - 1
        | Some name ->
            (* Array.find_index needs OCaml 5.1; we support 4.14 *)
            let rec find j =
              if j >= width then
                invalid_arg ("Dataset.of_csv: no column named " ^ name)
              else if header.(j) = name then j
              else find (j + 1)
            in
            find 0
      in
      (* every column except [label_col], in order *)
      let without_label a =
        Array.of_list
          (List.filteri (fun j _ -> j <> label_col) (Array.to_list a))
      in
      let cell s =
        match float_of_string_opt s with Some x -> Num x | None -> Cat s
      in
      let examples =
        List.mapi
          (fun i line ->
            let cells = split line in
            if Array.length cells <> width then
              invalid_arg
                (Printf.sprintf "Dataset.of_csv: line %d has %d cells, expected %d"
                   (i + 2) (Array.length cells) width);
            {
              features = Array.map cell (without_label cells);
              label = cells.(label_col);
            })
          body
      in
      of_list ~feature_names:(without_label header) examples

(* Only the rows in the view are kept, so [f] only sees their labels. *)
let map_labels (f : 'a -> 'b) (d : 'a t) : 'b t =
  whole
    {
      names = d.store.names;
      rows = Array.map (fun i -> d.store.rows.(i)) d.idx;
      labels = Array.map (fun i -> f d.store.labels.(i)) d.idx;
    }

(* Looking at a view *)

let length (d : 'y t) : int = Array.length d.idx
let is_empty (d : 'y t) : bool = length d = 0
let feature_names (d : 'y t) : string array = Array.copy d.store.names
let num_features (d : 'y t) : int = Array.length d.store.names

let get (d : 'y t) (i : int) : 'y example =
  if i < 0 || i >= length d then invalid_arg "Dataset.get: index out of range";
  example_at d.store d.idx.(i)

let labels (d : 'y t) : 'y list =
  Array.to_list (Array.map (fun i -> d.store.labels.(i)) d.idx)

let column (d : 'y t) (j : int) : value list =
  Array.to_list (Array.map (fun i -> d.store.rows.(i).(j)) d.idx)

let to_list (d : 'y t) : 'y example list =
  Array.to_list (Array.map (example_at d.store) d.idx)

let fold (f : 'acc -> 'y example -> 'acc) (init : 'acc) (d : 'y t) : 'acc =
  Array.fold_left (fun acc i -> f acc (example_at d.store i)) init d.idx

(* Making new views *)

let filter (p : 'y example -> bool) (d : 'y t) : 'y t =
  let keep = List.filter (fun i -> p (example_at d.store i)) (Array.to_list d.idx) in
  { d with idx = Array.of_list keep }

let partition (p : 'y example -> bool) (d : 'y t) : 'y t * 'y t =
  let yes, no =
    List.partition (fun i -> p (example_at d.store i)) (Array.to_list d.idx)
  in
  ({ d with idx = Array.of_list yes }, { d with idx = Array.of_list no })

(* Positions are relative to the view: view row [p] is store row [idx.(p)]. *)
let subset (d : 'y t) (positions : int list) : 'y t =
  let n = length d in
  let to_store p =
    if p < 0 || p >= n then invalid_arg "Dataset.subset: position out of range";
    d.idx.(p)
  in
  { d with idx = Array.of_list (List.map to_store positions) }

(* Fisher-Yates: for i = n-1 down to 1, swap idx.(i) with idx.(random 0..i) *)
let shuffle ?seed (d : 'y t) : 'y t =
  let rng =
    match seed with
    | Some s -> Random.State.make [| s |]
    | None -> Random.State.make_self_init ()
  in
  let idx = Array.copy d.idx in
  for i = Array.length idx - 1 downto 1 do
    let j = Random.State.int rng (i + 1) in
    let tmp = idx.(i) in
    idx.(i) <- idx.(j);
    idx.(j) <- tmp
  done;
  { d with idx }
