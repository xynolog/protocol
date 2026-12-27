(* A double written as a decimal, which reads back as that double and has the
   fewest digits of those that do. *)

(* The digits of [number], finite and above 0, and how many of them come
   before its point: more than there are where zeros follow them, and none, or
   fewer than none, where zeros come first (ECMA-262's Number::toString, its s
   and its n). *)
let digits number =
  let rec of_length count =
    let spelled = Printf.sprintf "%.*e" (count - 1) number in
    let e = String.index spelled 'e' in
    let point =
      1
      + int_of_string
          (String.sub spelled (e + 1) (String.length spelled - e - 1))
    in
    let nearest =
      int_of_string
        (String.concat "" (String.split_on_char '.' (String.sub spelled 0 e)))
    in
    let reads_back digits =
      float_of_string (Printf.sprintf "%de%d" digits (point - count)) = number
    in
    (* Doubles lie twice as far apart above a power of two as below it, so of
       such a one the decimal nearest it may read back as the double below,
       and the next decimal as it. *)
    match List.find_opt reads_back [ nearest; nearest + 1 ] with
    | Some digits -> (string_of_int digits, point)
    | None -> of_length (count + 1)
  in
  of_length 1

(* [number], finite, with no exponent, however large or small it is: a whole
   number has no point, and negative zero is 0. *)
let plain number =
  if number = 0. then "0"
  else
    let digits, point = digits (Float.abs number) in
    let count = String.length digits in
    let zeros count = String.make count '0' in
    (if number < 0. then "-" else "")
    ^
    if point <= 0 then "0." ^ zeros (-point) ^ digits
    else if count <= point then digits ^ zeros (point - count)
    else
      String.sub digits 0 point ^ "." ^ String.sub digits point (count - point)
