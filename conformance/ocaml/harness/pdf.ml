(* PDFs written object by object with the byte offsets their cross-reference
   tables state, so every implementation is given the same bytes. *)

(* The PDF of [objects], numbered from 1, of which the first is its catalog. *)
let of_objects objects =
  let written = Buffer.create 1024 in
  Buffer.add_string written "%PDF-1.4\n";
  let offsets =
    List.mapi
      (fun at object_ ->
        let offset = Buffer.length written in
        Buffer.add_string written
          (Printf.sprintf "%d 0 obj\n%s\nendobj\n" (at + 1) object_);
        offset)
      objects
  in
  let table = Buffer.length written in
  let size = List.length objects + 1 in
  Buffer.add_string written
    (Printf.sprintf "xref\n0 %d\n0000000000 65535 f \n" size);
  List.iter
    (fun offset ->
      Buffer.add_string written (Printf.sprintf "%010d 00000 n \n" offset))
    offsets;
  Buffer.add_string written
    (Printf.sprintf
       "trailer\n<< /Size %d /Root 1 0 R >>\nstartxref\n%d\n%%%%EOF\n" size
       table);
  Buffer.contents written

let literal text =
  String.concat ""
    (List.map
       (function
         | ('\\' | '(' | ')') as mark -> Printf.sprintf "\\%c" mark
         | c -> String.make 1 c)
       (List.of_seq (String.to_seq text)))

(* A PDF with one page for each entry of [pages], each page drawing its lines
   of text from the top down. Its text is drawn in Helvetica, in ASCII
   alone. *)
let of_pages pages =
  let count = List.length pages in
  let page_numbers = List.init count (fun at -> 4 + (at * 2)) in
  of_objects
    ([
       "<< /Type /Catalog /Pages 2 0 R >>";
       Printf.sprintf "<< /Type /Pages /Kids [%s] /Count %d >>"
         (String.concat " " (List.map (Printf.sprintf "%d 0 R") page_numbers))
         count;
       "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding \
        /WinAnsiEncoding >>";
     ]
    @ List.concat
        (List.mapi
           (fun at lines ->
             let drawn =
               if lines = [] then ""
               else
                 String.concat "\n"
                   ([ "BT"; "/F1 12 Tf"; "16 TL"; "72 720 Td" ]
                   @ List.map
                       (fun line -> Printf.sprintf "(%s) Tj T*" (literal line))
                       lines
                   @ [ "ET" ])
             in
             [
               Printf.sprintf
                 "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] \
                  /Resources << /Font << /F1 3 0 R >> >> /Contents %d 0 R >>"
                 (5 + (at * 2));
               Printf.sprintf "<< /Length %d >>\nstream\n%s\nendstream"
                 (String.length drawn) drawn;
             ])
           pages))

(* A PDF of [pages] pages, each of which places an image of its own [times] times
   over. The first is [width] by [height] pixels, and each is a row taller than
   the one before it, so that no two are the same. They are black, and packed to a
   sixty-fourth of their size: an image has a bit for each pixel, and a row is
   whole bytes. *)
let placing ?(pages = 1) ~times ~width ~height () =
  let stream dictionary bytes =
    Printf.sprintf "<< %s /Length %d >>\nstream\n%s\nendstream" dictionary
      (String.length bytes) bytes
  in
  let page_at at = at + 4 in
  let image_at at = pages + at + 4 in
  let page at =
    Printf.sprintf
      "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << \
       /XObject << /I %d 0 R >> >> /Contents 3 0 R >>"
      (image_at at)
  in
  let image at =
    let height = height + at in
    let size = width * height / 8 in
    stream
      (Printf.sprintf
         "/Type /XObject /Subtype /Image /Width %d /Height %d \
          /BitsPerComponent 1 /ColorSpace /DeviceGray /Filter /RunLengthDecode"
         width height)
      (* Each two bytes are a run of 128, and a run of what is left; the last
         byte ends them. *)
      (String.concat "" (List.init (size / 128) (fun _ -> "\x81\x00"))
      ^ (match size mod 128 with
        | 0 -> ""
        | 1 -> "\x00\x00"
        | left -> Printf.sprintf "%c\x00" (Char.chr (257 - left)))
      ^ "\x80")
  in
  of_objects
    ([
       "<< /Type /Catalog /Pages 2 0 R >>";
       Printf.sprintf "<< /Type /Pages /Kids [%s] /Count %d >>"
         (String.concat " "
            (List.init pages (fun at -> Printf.sprintf "%d 0 R" (page_at at))))
         pages;
       stream ""
         (String.concat "\n"
            (List.init times (fun _ -> "q 612 0 0 459 0 0 cm /I Do Q")));
     ]
    @ List.init pages page @ List.init pages image)
