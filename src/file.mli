(** Read and write a text file as a list of lines. {!Tree} and {!Boost}
    use this to save and load models. *)

val write_lines : string -> string list -> unit
(** [write_lines path lines] writes each string in [lines] as one line of
    the file [path]. If the file exists, it is replaced. *)

val read_lines : string -> string list
(** [read_lines path] is the lines of the file [path], without the
    newline characters. Empty lines are dropped. *)
