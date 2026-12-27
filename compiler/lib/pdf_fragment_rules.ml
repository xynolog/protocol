(* annotations/pdf-fragment-cases.json states the rectangle a PDF's
   FragmentSelector finds, and the selector written of one;
   annotations/pdf-locate-cases.json, the value written of each rectangle a
   span is on. Each is worked out here as the comment of the first says; what
   is written of a rectangle finds it; and what is refused is what
   PdfCoordinate does not allow. *)

module T = Tables.Annotations_pdf_fragment_cases
module Located = Tables.Annotations_pdf_locate_cases

let file = "annotations/pdf-fragment-cases.json"
let located_file = "annotations/pdf-locate-cases.json"
let pdf_coordinate = "client/types/PdfCoordinate.json"
let rfc_3778 = "http://tools.ietf.org/rfc/rfc3778"

(* The names and values of a fragment's parameters, in its order. *)
let parameters fragment =
  List.filter_map
    (fun piece ->
      Option.map
        (fun at ->
          ( String.sub piece 0 at,
            String.sub piece (at + 1) (String.length piece - at - 1) ))
        (String.index_opt piece '='))
    (String.split_on_char '&' fragment)

let page text =
  Option.bind (Media_fragment_rules.whole text) (fun page ->
      if page = 0 then None else Some page)

let is_number = Media_fragment_rules.pattern "-?[0-9]+(?:\\.[0-9]+)?"

let number text =
  if not (Re.execp is_number text) then None
  else
    let number = float_of_string text in
    if Float.is_finite number then Some number else None

let read fragment : T.pdf_coordinate option =
  let parameters = parameters fragment in
  let first name reading =
    Option.bind (List.assoc_opt name parameters) reading
  in
  let viewrect text =
    match List.map number (String.split_on_char ',' text) with
    | [ Some x; Some y; Some width; Some height ] -> Some (x, y, width, height)
    | _ -> None
  in
  match (first "page" page, first "viewrect" viewrect) with
  | Some page, Some (x, y, width, height) -> Some { page; x; y; width; height }
  | _ -> None

(* The rectangle a FragmentSelector finds. One with no value, which its schema
   refuses, finds none. *)
let found selector =
  match Decode.at_pointer "/value" selector with
  | Some (`String value) -> read value
  | _ -> None

let numbers x y width height =
  String.concat "," (List.map Decimal.plain [ x; y; width; height ])

let written page x y width height =
  Printf.sprintf "page=%d&viewrect=%s" page (numbers x y width height)

let selector ({ page; x; y; width; height } : T.pdf_coordinate) : Yojson.Safe.t
    =
  `Assoc
    [
      ("type", `String "FragmentSelector");
      ("conformsTo", `String rfc_3778);
      ("value", `String (written page x y width height));
    ]

let shown_rectangle : T.pdf_coordinate option -> string = function
  | None -> "nothing"
  | Some { page; x; y; width; height } ->
      Printf.sprintf "%s on page %d" (numbers x y width height) page

let refusals ~ids ~codes ~schema_at (table : T.t) (located : Located.t) =
  let differing file pointer shown worked_out stated by =
    if worked_out = stated then None
    else
      Some
        {
          Decode.file;
          pointer;
          message =
            Printf.sprintf "is %s by %s, where the case says %s"
              (shown worked_out) by (shown stated);
        }
  in
  let is_pdf_coordinate rectangle =
    match schema_at { Validate.file = pdf_coordinate; pointer = "" } with
    | None -> invalid_arg (pdf_coordinate ^ " is no schema of Protocol")
    | Some schema ->
        Validate.errors ids ~codes schema_at schema rectangle "" = []
  in
  let read_cases =
    List.mapi
      (fun i (case : T.read_item) ->
        differing file
          (Printf.sprintf "/read/%d" i)
          shown_rectangle (found case.selector) case.rectangle
          "the table's comment")
      table.read
  in
  let written_cases =
    List.concat
      (List.mapi
         (fun i (case : T.written_item) ->
           let pointer = Printf.sprintf "/written/%d" i in
           match case with
           | Written { rectangle; selector = stated; _ } ->
               [
                 differing file pointer Yojson.Safe.to_string
                   (Yojson.Safe.sort (selector rectangle))
                   (Yojson.Safe.sort stated) "the table's comment";
                 differing file (pointer ^ "/selector") shown_rectangle
                   (found stated) (Some rectangle) "the table's comment";
               ]
           | Refused { rectangle; _ } when is_pdf_coordinate rectangle ->
               [
                 Some
                   {
                     Decode.file;
                     pointer;
                     message =
                       "is refused, and PdfCoordinate allows its rectangle, by \
                        Protocol's validator";
                   };
               ]
           | Refused _ -> [])
         table.written)
  in
  let located_cases =
    List.mapi
      (fun i (case : Located.cases_item) ->
        differing located_file
          (Printf.sprintf "/cases/%d/fragments" i)
          (String.concat " ")
          (List.map
             (fun ({ page; x; y; width; height } : Located.pdf_coordinate) ->
               written page x y width height)
             case.rects)
          case.fragments (file ^ "'s comment"))
      located.cases
  in
  List.filter_map Fun.id (read_cases @ written_cases @ located_cases)
