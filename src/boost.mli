(** Gradient boosting for regression: the main idea behind XGBoost.

    A boosted model is a start value plus many small regression trees:
    {v prediction = base + tree 1 + tree 2 + ... + tree n v}

    Training adds one tree in each round. The new tree is trained on the
    residuals of the model so far ([label - prediction] for each row), so
    it learns to fix the mistakes of the trees before it. Then its leaf
    values are multiplied by the learning rate, so that each tree only
    fixes a part of the mistakes.

    Each tree is an ordinary {!Tree.t} from
    [Learner.Make (Metric.Variance)] with [~leaf:Learner.mean]. Boosting
    uses the learner; it does not change it.

    Real XGBoost adds more: penalties on tree size and leaf values, loss
    functions other than squared error, and sampling of rows and features.
    This module keeps only the core idea. *)

type params = {
  rounds : int;  (** The number of trees. *)
  rate : float;  (** The learning rate, for example [0.1]. *)
  tree : Learner.params;  (** The settings for each tree. *)
}

val default_params : params
(** 100 rounds, rate [0.1], and trees with [max_depth = Some 3]. *)

type model = {
  base : float;  (** The start value: the mean label. *)
  trees : float Tree.t list;  (** The trees, in the order of training. *)
}

val train : ?params:params -> float Dataset.t -> model
(** @raise Invalid_argument if the dataset is empty. *)

val predict : model -> Dataset.row -> float
(** [predict model] is a predictor (see {!Eval}). *)

val save : string -> model -> unit
(** [save path model] writes [model] to the file [path]. The first line is
    [base <value>]. Then each tree follows, as in {!Tree.save}. *)

val load : string -> model
(** [load path] reads a model that {!save} wrote.
    @raise Failure if the file is not a saved model. *)
