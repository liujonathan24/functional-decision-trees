(** Measure how good a model is, alone or with cross-validation.

    A trained model is just a function from a row to a prediction (a
    {!predictor}). So this module works with any model: one tree, a forest,
    or a constant baseline. *)

type 'y predictor = Dataset.row -> 'y
(** For a tree: [Tree.predict tree]. *)

val accuracy : 'y predictor -> 'y Dataset.t -> float
(** Fraction of rows where the prediction is equal to the label.
    @raise Invalid_argument if the dataset is empty. *)

val mean_squared_error : float predictor -> float Dataset.t -> float
(** Mean of [(prediction - label)^2], for regression.
    @raise Invalid_argument if the dataset is empty. *)

val cross_validate :
  strategy:'y Resample.strategy ->
  fit:('y Dataset.t -> 'y predictor) ->
  score:('y predictor -> 'y Dataset.t -> float) ->
  'y Dataset.t ->
  float list
(** [cross_validate ~strategy ~fit ~score d] cuts [d] into folds with
    [strategy]. For each fold, it trains a model on [train] with [fit], and
    scores it on [test] with [score]. The result has one score per fold, in
    fold order. *)

val mean_and_std : float list -> float * float
(** Mean and (population) standard deviation of the scores.
    @raise Invalid_argument on an empty list. *)
