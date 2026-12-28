(* The rectangle the worker-service suite reads where a citation of a PDF says
   which part of a page it quotes. It reads what every SDK reads and nothing
   more, so a worker whose citation nobody could place on its page fails. *)

open Expect
module Yield_pdf = Worker_service_suite.Yield_pdf

let small_number () =
  check "a width written out in full is read"
    (Yield_pdf.rectangle_of "page=1&viewrect=72,700,0.00005,12"
    = (1, { Yield_pdf.x = 72.; y = 700.; width = 5e-05; height = 12. }));
  fails "the same width with an exponent" "no fragment of a PDF's page"
    (fun () -> Yield_pdf.rectangle_of "page=1&viewrect=72,700,5e-05,12")

let tests =
  [
    Testo.create ~category:[ "a PDF's rectangle" ]
      "is read with a small number written out, and not with an exponent"
      small_number;
  ]
