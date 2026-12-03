(** Datasets, and cheap views of datasets.

    A dataset is a table. Each row has some feature values and one label.

    A value of type ['y t] is a {e view}. It points to shared storage and
    keeps a list of row positions. The functions that make new views
    ([filter], [partition], [subset], [shuffle]) do not copy rows. This is
    why it is cheap to cut one dataset into many pieces, for example the
    train/test pairs of k-fold cross-validation (see {!Resample}).

    The label type ['y] is a type parameter, so the same code works for
    classification (['y = string], ['y = int], ...) and for regression
    (['y = float]). *)

(** One feature value. *)
type value =
  | Num of float  (** A numeric feature, for example [Num 3.5]. *)
  | Cat of string  (** A categorical feature, for example [Cat "red"]. *)

type row = value array
(** The feature values of one row. Position [i] holds feature [i]. *)

type 'y example = { features : row; label : 'y }
(** One labelled row. *)

type 'y t
(** A view of a dataset with labels of type ['y]. The type is abstract:
    code outside this module can only use the functions below. *)

(** {1 Making datasets} *)

val of_list : feature_names:string array -> 'y example list -> 'y t
(** [of_list ~feature_names examples] makes a dataset that holds
    [examples], in order.
    @raise Invalid_argument
      if a row does not have [Array.length feature_names] values. *)

val of_csv : ?label:string -> string -> string t
(** [of_csv ?label path] reads a CSV file. The first line is the header.
    [label] is the name of the label column (default: the last column).
    A cell that [float_of_string_opt] can read becomes [Num], all other
    cells become [Cat]. Labels stay strings; use {!map_labels} to change
    them. *)

val map_labels : ('a -> 'b) -> 'a t -> 'b t
(** [map_labels f d] is [d] with [f] applied to each label. *)

(** {1 Looking at a view} *)

val length : 'y t -> int
(** Number of rows in the view. *)

val is_empty : 'y t -> bool

val feature_names : 'y t -> string array

val num_features : 'y t -> int

val get : 'y t -> int -> 'y example
(** [get d i] is row [i] of the view, for [0 <= i < length d].
    @raise Invalid_argument if [i] is out of range. *)

val labels : 'y t -> 'y list
(** All labels of the view, in view order. *)

val column : 'y t -> int -> value list
(** [column d j] is the value of feature [j] for each row, in view order. *)

val to_list : 'y t -> 'y example list

val fold : ('acc -> 'y example -> 'acc) -> 'acc -> 'y t -> 'acc
(** [fold f init d] goes through the rows in view order, like
    [List.fold_left]. *)

(** {1 Making new views (no rows are copied)} *)

val filter : ('y example -> bool) -> 'y t -> 'y t
(** Keep the rows that satisfy the predicate. *)

val partition : ('y example -> bool) -> 'y t -> 'y t * 'y t
(** [partition p d] is [(yes, no)]: the rows that satisfy [p], and the rows
    that do not. Order is kept. *)

val subset : 'y t -> int list -> 'y t
(** [subset d positions] is the view of the rows at [positions] (relative
    to [d]), in that order. A position can occur more than once; this is
    how {!Resample.bootstrap} samples with replacement.
    @raise Invalid_argument if a position is out of range. *)

val shuffle : ?seed:int -> 'y t -> 'y t
(** Random order of the same rows. The same [seed] gives the same order. *)
