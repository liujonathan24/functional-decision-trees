(* See dataset.mli for what each function must do. *)

type value = Num of float | Cat of string
type row = value array
type 'y example = { features : row; label : 'y }

(* Suggested representation. A view is shared storage plus the positions
   of the rows that the view can see. Making a new view only makes a new
   [idx] array; [store] is shared. You can change this: no other module can
   see it, because ['y t] is abstract in the .mli. *)
type 'y store = {
  names : string array;  (** feature names *)
  rows : row array;  (** all rows, never changed *)
  labels : 'y array;  (** [labels.(i)] is the label of [rows.(i)] *)
}

type 'y t = {
  store : 'y store;
  idx : int array;  (** positions in [store]; the view's row [i] is [idx.(i)] *)
}
[@@warning "-69"] (* stubs do not read the fields yet; delete this line *)

(* Making datasets *)

let of_list ~feature_names:_ (_ : 'y example list) : 'y t =
  failwith "TODO: Dataset.of_list"

let of_csv ?label:_ (_ : string) : string t = failwith "TODO: Dataset.of_csv"
let map_labels (_ : 'a -> 'b) (_ : 'a t) : 'b t = failwith "TODO: Dataset.map_labels"

(* Looking at a view *)

let length (_ : 'y t) : int = failwith "TODO: Dataset.length"
let is_empty (_ : 'y t) : bool = failwith "TODO: Dataset.is_empty"
let feature_names (_ : 'y t) : string array = failwith "TODO: Dataset.feature_names"
let num_features (_ : 'y t) : int = failwith "TODO: Dataset.num_features"
let get (_ : 'y t) (_ : int) : 'y example = failwith "TODO: Dataset.get"
let labels (_ : 'y t) : 'y list = failwith "TODO: Dataset.labels"
let column (_ : 'y t) (_ : int) : value list = failwith "TODO: Dataset.column"
let to_list (_ : 'y t) : 'y example list = failwith "TODO: Dataset.to_list"

let fold (_ : 'acc -> 'y example -> 'acc) (_ : 'acc) (_ : 'y t) : 'acc =
  failwith "TODO: Dataset.fold"

(* Making new views *)

let filter (_ : 'y example -> bool) (_ : 'y t) : 'y t =
  failwith "TODO: Dataset.filter"

let partition (_ : 'y example -> bool) (_ : 'y t) : 'y t * 'y t =
  failwith "TODO: Dataset.partition"

let subset (_ : 'y t) (_ : int list) : 'y t = failwith "TODO: Dataset.subset"
let shuffle ?seed:_ (_ : 'y t) : 'y t = failwith "TODO: Dataset.shuffle"
