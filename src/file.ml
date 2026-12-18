(* Specs are in file.mli. *)

let write_lines (path : string) (lines : string list) : unit =
  let text = String.concat "" (List.map (fun line -> line ^ "\n") lines) in
  Out_channel.with_open_text path (fun oc -> Out_channel.output_string oc text)

let read_lines (path : string) : string list =
  let text = In_channel.with_open_text path In_channel.input_all in
  List.filter (fun line -> line <> "") (String.split_on_char '\n' text)
