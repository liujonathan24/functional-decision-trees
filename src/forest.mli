(** Random forest: many trees that vote.

    Two things make the trees different from each other:
    + Each tree is trained on a bootstrap sample of the data: as many rows
      as the data has, picked at random with repeats
      ({!Resample.bootstrap}).
    + At each node, a tree only tries questions about a few features,
      picked at random for that node.

    So each tree makes different mistakes. The forest predicts the label
    that most trees predict.

    Each tree is a classification tree: Gini as the metric, majority
    leaves, string labels. *)

type params = {
  num_trees : int;  (** How many trees to train. *)
  features_per_split : int option;
      (** How many features to try at each node. [None] means the square
          root of the number of features (at least 1), the usual choice. *)
  seed : int option;  (** [Some s] gives the same forest every time. *)
  tree : Learner.params;  (** The settings for each tree. *)
}

val default_params : params
(** 100 trees, [features_per_split = None], no seed, and
    {!Learner.default_params} for each tree. *)

type model = string Tree.t list
(** The trees of the forest. *)

val train : ?params:params -> string Dataset.t -> model
(** Train [num_trees] trees, each on its own bootstrap sample.
    @raise Invalid_argument if the dataset is empty. *)

val predict : model -> Dataset.row -> string
(** The label that most trees predict. On a tie, the smaller label.
    @raise Invalid_argument if the forest has no trees. *)

val save : string -> model -> unit
(** [save path model] writes the trees to the file [path], one after the
    other, in the format of {!Tree.save}. *)

val load : string -> model
(** [load path] reads a forest that {!save} wrote.
    @raise Failure if the file does not hold a list of trees. *)
