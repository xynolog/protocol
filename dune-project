(lang dune 3.24)
(name xynolog-protocol)
(formatting (enabled_for ocaml))
(generate_opam_files true)
(source (github xynolog/protocol))
(license Apache-2.0)
(authors "Xynolog")
(maintainers "Xynolog maintainers")
(package
 (name xynolog-protocol)
 (synopsis "Protocol written as OCaml values, and the rules they are held to")
 (description "Protocol's model, written with Author and held to every rule a schema cannot state, and the printer that writes specs/src and the conformance corpus from it.")
 (depends
  (ocaml (= 5.5.2))
  (yojson (>= 3.0.0))
  (re (>= 1.14.0))
  (alcotest :with-test)
  (ocamlformat (and :with-test (= 0.29.0)))))

